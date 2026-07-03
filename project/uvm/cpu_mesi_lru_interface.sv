//=====================================================================
// Project: 4 core MESI cache design
// File Name: cpu_mesi_lru_interface.sv
// Description: Basic interface for CPU MESI state and LRU replacement
//              signals of both I/D-cache
// Designers: Venky & Suru
//=====================================================================

interface cpu_mesi_lru_interface(input clk);

    import uvm_pkg::*;
    `include "uvm_macros.svh"

    parameter MESI_WID_LV1  = `MESI_WID_LV1;
    parameter ASSOC_WID_LV1 = `ASSOC_WID_LV1;

    // Proc and Snoop side MESI state for the cache set accessed
    wire [MESI_WID_LV1 - 1 : 0] current_mesi_proc;
    wire [MESI_WID_LV1 - 1 : 0] current_mesi_snoop;
    wire [MESI_WID_LV1 - 1 : 0] updated_mesi_proc;
    wire [MESI_WID_LV1 - 1 : 0] updated_mesi_snoop;

    wire cpu_rd;
    wire cpu_wr;
    wire bus_rd;
    wire bus_rdx;
    wire invalidate;

    wire cpu_rd_il;
    wire blk_hit_proc_il;
    wire blk_free_il;
    wire [MESI_WID_LV1*4 - 1 : 0] cache_proc_mesi_il;

    wire                          invalidation_done_dl;
    wire                          shared_local_dl;

    wire [ASSOC_WID_LV1 - 1 : 0] lru_replacement_proc_dl;
    wire [ASSOC_WID_LV1 - 1 : 0] lru_replacement_proc_il;

    wire [ASSOC_WID_LV1 - 1 : 0] blk_accessed_main_dl;
    wire [ASSOC_WID_LV1 - 1 : 0] blk_accessed_main_il;

    wire lru_update_dl;
    wire lru_update_il;

    parameter INVALID   = 2'b00;
    parameter SHARED    = 2'b01;
    parameter EXCLUSIVE = 2'b10;
    parameter MODIFIED  = 2'b11;
    
    //=========================================================================
    // LRU Assertions
    // PLRU invariant: after accessing a way in one subtree, the replacement
    // must point to the OTHER subtree.
    //   Ways 0,1 = left subtree   |   Ways 2,3 = right subtree
    // After accessing left  (way 0 or 1) -> replacement in right {2,3}
    // After accessing right (way 2 or 3) -> replacement in left  {0,1}
    //=========================================================================

    // D-cache LRU assertions
    property p_lru_left_access_right_replace_dl;
        @(posedge clk)
        (lru_update_dl && blk_accessed_main_dl inside {2'b00, 2'b01})
        |-> (lru_replacement_proc_dl inside {2'b10, 2'b11});
    endproperty
    a_lru_left_access_right_replace_dl: assert property (p_lru_left_access_right_replace_dl)
        else $error("LRU BUG (DL): accessed left subtree (way %0d) but replacement %0d is not in right subtree",
                     blk_accessed_main_dl, lru_replacement_proc_dl);

    property p_lru_right_access_left_replace_dl;
        @(posedge clk)
        (lru_update_dl && blk_accessed_main_dl inside {2'b10, 2'b11})
        |-> (lru_replacement_proc_dl inside {2'b00, 2'b01});
    endproperty
    a_lru_right_access_left_replace_dl: assert property (p_lru_right_access_left_replace_dl)
        else $error("LRU BUG (DL): accessed right subtree (way %0d) but replacement %0d is not in left subtree",
                     blk_accessed_main_dl, lru_replacement_proc_dl);

    // I-cache LRU assertions
    property p_lru_left_access_right_replace_il;
        @(posedge clk)
        (lru_update_il && blk_accessed_main_il inside {2'b00, 2'b01})
        |-> (lru_replacement_proc_il inside {2'b10, 2'b11});
    endproperty
    a_lru_left_access_right_replace_il: assert property (p_lru_left_access_right_replace_il)
        else $error("LRU BUG (IL): accessed left subtree (way %0d) but replacement %0d is not in right subtree",
                     blk_accessed_main_il, lru_replacement_proc_il);

    property p_lru_right_access_left_replace_il;
        @(posedge clk)
        (lru_update_il && blk_accessed_main_il inside {2'b10, 2'b11})
        |-> (lru_replacement_proc_il inside {2'b00, 2'b01});
    endproperty
    a_lru_right_access_left_replace_il: assert property (p_lru_right_access_left_replace_il)
        else $error("LRU BUG (IL): accessed right subtree (way %0d) but replacement %0d is not in left subtree",
                     blk_accessed_main_il, lru_replacement_proc_il);

    //=========================================================================
    // LRU Covergroup
    //=========================================================================
    covergroup cg_lru_dl @(posedge clk);
        option.per_instance = 1;
        option.name = "cg_lru_dl";

        cp_blk_accessed: coverpoint blk_accessed_main_dl iff (lru_update_dl) {
            bins way0 = {2'b00};
            bins way1 = {2'b01};
            bins way2 = {2'b10};
            bins way3 = {2'b11};
        }

        cp_replacement: coverpoint lru_replacement_proc_dl iff (lru_update_dl) {
            bins way0 = {2'b00};
            bins way1 = {2'b01};
            bins way2 = {2'b10};
            bins way3 = {2'b11};
        }

        cx_access_vs_replace: cross cp_blk_accessed, cp_replacement {
            illegal_bins self_replace_0 = binsof(cp_blk_accessed.way0) && binsof(cp_replacement.way0);
            illegal_bins self_replace_1 = binsof(cp_blk_accessed.way1) && binsof(cp_replacement.way1);
            illegal_bins self_replace_2 = binsof(cp_blk_accessed.way2) && binsof(cp_replacement.way2);
            illegal_bins self_replace_3 = binsof(cp_blk_accessed.way3) && binsof(cp_replacement.way3);
            illegal_bins left_left_0_1  = binsof(cp_blk_accessed.way0) && binsof(cp_replacement.way1);
            illegal_bins left_left_1_0  = binsof(cp_blk_accessed.way1) && binsof(cp_replacement.way0);
            illegal_bins right_right_2_3 = binsof(cp_blk_accessed.way2) && binsof(cp_replacement.way3);
            illegal_bins right_right_3_2 = binsof(cp_blk_accessed.way3) && binsof(cp_replacement.way2);
        }

        cp_lru_update: coverpoint lru_update_dl {
            bins active   = {1'b1};
            bins inactive = {1'b0};
        }
    endgroup

    covergroup cg_lru_il @(posedge clk);
        option.per_instance = 1;
        option.name = "cg_lru_il";

        cp_blk_accessed: coverpoint blk_accessed_main_il iff (lru_update_il) {
            bins way0 = {2'b00};
            bins way1 = {2'b01};
            bins way2 = {2'b10};
            bins way3 = {2'b11};
        }

        cp_replacement: coverpoint lru_replacement_proc_il iff (lru_update_il) {
            bins way0 = {2'b00};
            bins way1 = {2'b01};
            bins way2 = {2'b10};
            bins way3 = {2'b11};
        }

        cx_access_vs_replace: cross cp_blk_accessed, cp_replacement {
            illegal_bins self_replace_0 = binsof(cp_blk_accessed.way0) && binsof(cp_replacement.way0);
            illegal_bins self_replace_1 = binsof(cp_blk_accessed.way1) && binsof(cp_replacement.way1);
            illegal_bins self_replace_2 = binsof(cp_blk_accessed.way2) && binsof(cp_replacement.way2);
            illegal_bins self_replace_3 = binsof(cp_blk_accessed.way3) && binsof(cp_replacement.way3);
            illegal_bins left_left_0_1  = binsof(cp_blk_accessed.way0) && binsof(cp_replacement.way1);
            illegal_bins left_left_1_0  = binsof(cp_blk_accessed.way1) && binsof(cp_replacement.way0);
            illegal_bins right_right_2_3 = binsof(cp_blk_accessed.way2) && binsof(cp_replacement.way3);
            illegal_bins right_right_3_2 = binsof(cp_blk_accessed.way3) && binsof(cp_replacement.way2);
        }
    endgroup

    cg_lru_dl cg_lru_dl_inst = new();
    cg_lru_il cg_lru_il_inst = new();

    // SVA: SHARED snoop-side transitions
    // When current snoop state is SHARED and bus_rdx or invalidate is asserted,
    // the updated snoop state MUST be INVALID (not SHARED).
    property p_shared_snoop_to_invalid;
        @(posedge clk)
        (current_mesi_snoop == SHARED && (bus_rdx || invalidate))
        |-> (updated_mesi_snoop == INVALID);
    endproperty
    a_shared_snoop_to_invalid: assert property (p_shared_snoop_to_invalid)
        else $error("MESI BUG: Snoop SHARED + (bus_rdx|invalidate) must go INVALID, got %b", updated_mesi_snoop);

    // When current snoop state is SHARED and neither bus_rdx nor invalidate,
    // the line must remain SHARED.
    property p_shared_snoop_stays_shared;
        @(posedge clk)
        (current_mesi_snoop == SHARED && !bus_rdx && !invalidate)
        |-> (updated_mesi_snoop == SHARED);
    endproperty
    a_shared_snoop_stays_shared: assert property (p_shared_snoop_stays_shared)
        else $error("MESI BUG: Snoop SHARED with no bus_rdx/invalidate must stay SHARED, got %b", updated_mesi_snoop);

    //=========================================================================
    // Snoop Invalidation MESI Assertions
    // When invalidate is asserted and current_mesi_snoop is not INVALID,
    // the design must use updated_mesi_snoop (not updated_mesi_proc) to
    // update the cache line. We check that updated_mesi_snoop == INVALID
    // under invalidate for any valid snoop state, and that updated_mesi_proc
    // matching updated_mesi_snoop is not violated (catches the wrong-signal
    // issue when proc-side activity makes them diverge).
    //=========================================================================

    // When invalidate is active and snoop state is SHARED, updated_mesi_snoop
    // must be INVALID. If the design incorrectly uses updated_mesi_proc, and
    // cpu_rd is concurrently active, updated_mesi_proc will be SHARED (not INVALID).
    property p_snoop_invalidate_uses_snoop_fsm;
        @(posedge clk)
        (invalidate && current_mesi_snoop != INVALID && (cpu_rd || cpu_wr))
        |-> (updated_mesi_proc != updated_mesi_snoop);
    endproperty
    a_snoop_invalidate_wrong_signal: assert property (p_snoop_invalidate_uses_snoop_fsm)
        else $error("SNOOP INVALIDATE FAIL: invalidate active with concurrent proc activity, updated_mesi_proc(%b)==updated_mesi_snoop(%b). Mismatch expected but not observed.",
                     updated_mesi_proc, updated_mesi_snoop);

    // Functional check: after a snoop invalidate on a SHARED line, the next
    // cycle's current_mesi_snoop for that set must be INVALID.
    property p_snoop_shared_invalidate_to_invalid;
        @(posedge clk)
        (invalidate && current_mesi_snoop == SHARED)
        |-> (updated_mesi_snoop == INVALID);
    endproperty
    a_snoop_shared_invalidate_to_invalid: assert property (p_snoop_shared_invalidate_to_invalid)
        else $error("SNOOP INVALIDATE FAIL: SHARED line with invalidate but updated_mesi_snoop=%b (expected INVALID=00).",
                     updated_mesi_snoop);

    //=========================================================================
    // Snoop Invalidation Coverage
    //=========================================================================
    covergroup cg_snoop_invalidate @(posedge clk);
        option.per_instance = 1;
        option.name = "cg_snoop_invalidate";

        cp_current_mesi_snoop: coverpoint current_mesi_snoop iff (invalidate) {
            bins invalid   = {INVALID};
            bins shared    = {SHARED};
            bins exclusive = {EXCLUSIVE};
            bins modified  = {MODIFIED};
        }

        cp_updated_mesi_snoop: coverpoint updated_mesi_snoop iff (invalidate) {
            bins invalid   = {INVALID};
            bins shared    = {SHARED};
            bins exclusive = {EXCLUSIVE};
            bins modified  = {MODIFIED};
        }

        cp_updated_mesi_proc: coverpoint updated_mesi_proc iff (invalidate) {
            bins invalid   = {INVALID};
            bins shared    = {SHARED};
            bins exclusive = {EXCLUSIVE};
            bins modified  = {MODIFIED};
        }

        cp_concurrent_cpu_rd: coverpoint cpu_rd iff (invalidate) {
            bins active   = {1'b1};
            bins inactive = {1'b0};
        }

        cp_concurrent_cpu_wr: coverpoint cpu_wr iff (invalidate) {
            bins active   = {1'b1};
            bins inactive = {1'b0};
        }

        cp_proc_snoop_mismatch: coverpoint (updated_mesi_proc != updated_mesi_snoop) iff (invalidate) {
            bins mismatch = {1'b1};
            bins match    = {1'b0};
        }

        cx_snoop_state_vs_concurrent_rd: cross cp_current_mesi_snoop, cp_concurrent_cpu_rd {
            ignore_bins invalid_no_rd = binsof(cp_current_mesi_snoop.invalid);
        }

        cx_snoop_state_vs_concurrent_wr: cross cp_current_mesi_snoop, cp_concurrent_cpu_wr {
            ignore_bins invalid_no_wr = binsof(cp_current_mesi_snoop.invalid);
        }

        cx_mismatch_vs_snoop_state: cross cp_current_mesi_snoop, cp_proc_snoop_mismatch {
            ignore_bins invalid_state = binsof(cp_current_mesi_snoop.invalid);
        }

        cx_mismatch_vs_cpu_rd: cross cp_proc_snoop_mismatch, cp_concurrent_cpu_rd;
    endgroup

    cg_snoop_invalidate cg_snoop_invalidate_inst = new();

    //=========================================================================
    // I-cache Eviction MESI Assertions
    // When cpu_rd_il is active, there is no hit and no free block, the design
    // must set the LRU victim's MESI state to INVALID on the same cycle.
    // All 4 ways having non-INVALID MESI means no free block exists.
    //=========================================================================

    wire il_all_ways_valid = (cache_proc_mesi_il[1:0] != INVALID) &&
                             (cache_proc_mesi_il[3:2] != INVALID) &&
                             (cache_proc_mesi_il[5:4] != INVALID) &&
                             (cache_proc_mesi_il[7:6] != INVALID);

    wire il_no_hit_no_free = cpu_rd_il && !blk_hit_proc_il && !blk_free_il;

    //=========================================================================
    // I-cache Eviction Coverage
    //=========================================================================
    covergroup cg_icache_eviction @(posedge clk);
        option.per_instance = 1;
        option.name = "cg_icache_eviction";

        cp_cpu_rd_il: coverpoint cpu_rd_il {
            bins active   = {1'b1};
            bins inactive = {1'b0};
        }

        cp_blk_hit_il: coverpoint blk_hit_proc_il iff (cpu_rd_il) {
            bins hit  = {1'b1};
            bins miss = {1'b0};
        }

        cp_blk_free_il: coverpoint blk_free_il iff (cpu_rd_il && !blk_hit_proc_il) {
            bins free     = {1'b1};
            bins not_free = {1'b0};
        }

        cp_all_ways_valid: coverpoint il_all_ways_valid iff (cpu_rd_il) {
            bins all_valid     = {1'b1};
            bins not_all_valid = {1'b0};
        }

        cp_lru_replacement_il: coverpoint lru_replacement_proc_il iff (cpu_rd_il && !blk_hit_proc_il && !blk_free_il) {
            bins way0 = {2'b00};
            bins way1 = {2'b01};
            bins way2 = {2'b10};
            bins way3 = {2'b11};
        }

        cx_miss_no_free: cross cp_blk_hit_il, cp_blk_free_il {
            ignore_bins hit = binsof(cp_blk_hit_il.hit);
        }
    endgroup

    cg_icache_eviction cg_icache_eviction_inst = new();

    //=========================================================================
    // DL Snoop Invalidation Bug Detection Assertions
    // Target: main_func_lv1_dl.sv line 301 where the design uses
    // updated_mesi_proc instead of updated_mesi_snoop during snoop
    // invalidation. When concurrent proc activity (cpu_rd/cpu_wr) is
    // present, updated_mesi_proc diverges from updated_mesi_snoop,
    // causing the snooped line to NOT be invalidated.
    //=========================================================================

    // When invalidation_done rises, the snooped line's MESI must be INVALID
    // on the next cycle. If the bug is present and cpu_rd was active,
    // updated_mesi_proc = SHARED, so the line stays SHARED instead of INVALID.
    property p_dl_invalidation_done_implies_invalid;
        @(posedge clk)
        $rose(invalidation_done_dl) |=> (current_mesi_snoop == INVALID);
    endproperty
    a_dl_invalidation_done_implies_invalid: assert property (p_dl_invalidation_done_implies_invalid)
        else $error("DL SNOOP INVALIDATION BUG: invalidation_done asserted but snooped line MESI=%b is not INVALID. Design likely used updated_mesi_proc (value=%b) instead of updated_mesi_snoop (value=%b).",
                     current_mesi_snoop, updated_mesi_proc, updated_mesi_snoop);

    // When invalidation_done rises with concurrent cpu_rd, the snoop MESI
    // must still become INVALID. This directly targets the bug scenario.
    property p_dl_invalidation_concurrent_cpu_rd;
        @(posedge clk)
        ($rose(invalidation_done_dl) && cpu_rd) |=> (current_mesi_snoop == INVALID);
    endproperty
    a_dl_invalidation_concurrent_cpu_rd: assert property (p_dl_invalidation_concurrent_cpu_rd)
        else $error("DL SNOOP INVALIDATION BUG (cpu_rd concurrent): invalidation_done with cpu_rd active but snooped MESI=%b not INVALID. updated_mesi_proc=%b, updated_mesi_snoop=%b.",
                     current_mesi_snoop, updated_mesi_proc, updated_mesi_snoop);

    // When invalidation_done rises with concurrent cpu_wr, the snoop MESI
    // must still become INVALID.
    property p_dl_invalidation_concurrent_cpu_wr;
        @(posedge clk)
        ($rose(invalidation_done_dl) && cpu_wr) |=> (current_mesi_snoop == INVALID);
    endproperty
    a_dl_invalidation_concurrent_cpu_wr: assert property (p_dl_invalidation_concurrent_cpu_wr)
        else $error("DL SNOOP INVALIDATION BUG (cpu_wr concurrent): invalidation_done with cpu_wr active but snooped MESI=%b not INVALID. updated_mesi_proc=%b, updated_mesi_snoop=%b.",
                     current_mesi_snoop, updated_mesi_proc, updated_mesi_snoop);

    // shared_local must NOT be asserted during snoop invalidation.
    // The bug also sets shared_local <= 1'b1 which is incorrect for invalidation.
    property p_dl_invalidation_shared_local_must_be_low;
        @(posedge clk)
        (invalidate && invalidation_done_dl) |-> (shared_local_dl == 1'b0);
    endproperty
    a_dl_invalidation_shared_local_low: assert property (p_dl_invalidation_shared_local_must_be_low)
        else $error("DL SNOOP INVALIDATION BUG: shared_local=%b asserted during invalidation. Invalidated lines must not signal shared.",
                     shared_local_dl);

    //=========================================================================
    // DL Snoop Invalidation Bug Coverage
    //=========================================================================
    covergroup cg_dl_snoop_invalidation_bug @(posedge clk);
        option.per_instance = 1;
        option.name = "cg_dl_snoop_invalidation_bug";

        cp_invalidation_done: coverpoint invalidation_done_dl {
            bins done     = {1'b1};
            bins not_done = {1'b0};
        }

        cp_concurrent_cpu_rd: coverpoint cpu_rd iff (invalidation_done_dl) {
            illegal_bins active = {1'b1};
            bins inactive       = {1'b0};
        }

        cp_concurrent_cpu_wr: coverpoint cpu_wr iff (invalidation_done_dl) {
            illegal_bins active = {1'b1};
            bins inactive       = {1'b0};
        }

        cp_snoop_state_at_invalidation: coverpoint current_mesi_snoop iff (invalidate) {
            bins shared    = {SHARED};
            bins exclusive = {EXCLUSIVE};
            bins modified  = {MODIFIED};
            bins invalid   = {INVALID};
        }

        cp_updated_mesi_proc_at_invalidation: coverpoint updated_mesi_proc iff (invalidation_done_dl) {
            bins invalid        = {INVALID};
            illegal_bins shared    = {SHARED};
            illegal_bins exclusive = {EXCLUSIVE};
            illegal_bins modified  = {MODIFIED};
        }

        cp_updated_mesi_snoop_at_invalidation: coverpoint updated_mesi_snoop iff (invalidation_done_dl) {
            bins invalid        = {INVALID};
            illegal_bins shared    = {SHARED};
            illegal_bins exclusive = {EXCLUSIVE};
            illegal_bins modified  = {MODIFIED};
        }

        cp_proc_snoop_mismatch_at_done: coverpoint (updated_mesi_proc != updated_mesi_snoop) iff (invalidation_done_dl) {
            illegal_bins mismatch = {1'b1};
            bins match            = {1'b0};
        }

        cp_shared_local_at_invalidation: coverpoint shared_local_dl iff (invalidation_done_dl) {
            illegal_bins asserted = {1'b1};
            bins not_asserted     = {1'b0};
        }

        cx_invalidation_with_cpu_rd: cross cp_snoop_state_at_invalidation, cp_concurrent_cpu_rd {
            ignore_bins invalid_state = binsof(cp_snoop_state_at_invalidation.invalid);
            illegal_bins rd_active = binsof(cp_concurrent_cpu_rd.active);
        }

        cx_invalidation_with_cpu_wr: cross cp_snoop_state_at_invalidation, cp_concurrent_cpu_wr {
            ignore_bins invalid_state = binsof(cp_snoop_state_at_invalidation.invalid);
            illegal_bins wr_active = binsof(cp_concurrent_cpu_wr.active);
        }

        cx_mismatch_with_cpu_rd: cross cp_proc_snoop_mismatch_at_done, cp_concurrent_cpu_rd {
            illegal_bins rd_active = binsof(cp_concurrent_cpu_rd.active);
            illegal_bins mismatch_bin = binsof(cp_proc_snoop_mismatch_at_done.mismatch);
        }

        cx_mismatch_with_cpu_wr: cross cp_proc_snoop_mismatch_at_done, cp_concurrent_cpu_wr {
            illegal_bins wr_active = binsof(cp_concurrent_cpu_wr.active);
            illegal_bins mismatch_bin = binsof(cp_proc_snoop_mismatch_at_done.mismatch);
        }

        cx_proc_value_vs_snoop_state: cross cp_updated_mesi_proc_at_invalidation, cp_snoop_state_at_invalidation {
            ignore_bins invalid_state = binsof(cp_snoop_state_at_invalidation.invalid);
            illegal_bins non_invalid_proc = binsof(cp_updated_mesi_proc_at_invalidation.shared) ||
                                            binsof(cp_updated_mesi_proc_at_invalidation.exclusive) ||
                                            binsof(cp_updated_mesi_proc_at_invalidation.modified);
        }
    endgroup

    cg_dl_snoop_invalidation_bug cg_dl_snoop_invalidation_bug_inst = new();

endinterface
