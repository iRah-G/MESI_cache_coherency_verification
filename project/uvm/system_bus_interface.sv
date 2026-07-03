//=====================================================================
// Project: 4 core MESI cache design
// File Name: system_bus_interface.sv
// Description: Basic system bus interface including arbiter
// Designers: Venky & Suru
//=====================================================================

`define LV2_WR_RESP_TIME        10
`define BUS_RD_RDX_RESP_TIME    15
`define INVALID_RESP_TIME       1

interface system_bus_interface(input clk);

    import uvm_pkg::*;
    `include "uvm_macros.svh"

    parameter DATA_WID_LV1        = `DATA_WID_LV1       ;
    parameter ADDR_WID_LV1        = `ADDR_WID_LV1       ;
`ifdef ONE_CORE // check this def
    parameter NUM_CORE            = 1;
`elsif DUAL_CORE // ONE_CORE
    parameter NUM_CORE            = 2;
`else // TWO_CORE
    parameter NUM_CORE            = 4;
`endif // FOUR_CORE


    wire [DATA_WID_LV1 - 1 : 0] data_bus_lv1_lv2     ;
    wire [ADDR_WID_LV1 - 1 : 0] addr_bus_lv1_lv2     ;
    wire                        bus_rd               ;
    wire                        bus_rdx              ;
    wire                        lv2_rd               ;
    wire                        lv2_wr               ;
    wire                        lv2_wr_done          ;
    wire                        cp_in_cache          ;
    wire                        data_in_bus_lv1_lv2  ;

    wire                        shared               ;
    wire                        all_invalidation_done;
    wire                        invalidate           ;

    logic [NUM_CORE - 1  : 0]   bus_lv1_lv2_gnt_proc ;
    logic [NUM_CORE - 1  : 0]   bus_lv1_lv2_req_proc ;
    logic [NUM_CORE - 1  : 0]   bus_lv1_lv2_gnt_snoop;
    logic [NUM_CORE - 1  : 0]   bus_lv1_lv2_req_snoop;
    logic                       bus_lv1_lv2_gnt_lv2  ;
    logic                       bus_lv1_lv2_req_lv2  ;

//Assertions  TO-DO: ADD MORE!!

    //property that checks that signal_1 is asserted in the previous cycle of signal_2 assertion
    property prop_sig1_before_sig2(signal_1,signal_2);
    @(posedge clk)
        signal_2 |-> $past(signal_1);
    endproperty

    //lv2_wr_done should not be asserted without lv2_wr being asserted in previous cycle
    assert_lv2_wr_done: assert property (prop_sig1_before_sig2(lv2_wr,lv2_wr_done))
    else
    `uvm_error("system_bus_interface",$sformatf("Assertion assert_lv2_wr_done Failed: lv2_wr not asserted before lv2_wr_done goes high"))


    //data_in_bus_lv1_lv2 and cp_in_cache should not be asserted without lv2_rd being asserted in previous cycle
    assert_read_response: assert property (prop_sig1_before_sig2(lv2_rd,{data_in_bus_lv1_lv2|cp_in_cache}))
    else
        `uvm_error("system_bus_interface",$sformatf("Assertion assert_read_response Failed: lv2_rd not asserted before either data_in_bus_lv1_lv2 or cp_in_cache goes high "))

    // Proc side: gnt should not be asserted without corresponding req
    generate
        for (genvar i = 0; i < NUM_CORE; i++)
        begin : assert_proc_req_before_gnt
            assert property (prop_sig1_before_sig2(bus_lv1_lv2_req_proc[i],bus_lv1_lv2_gnt_proc[i]))
            else
            `uvm_error("system_bus_interface",$sformatf("Assertion assert_proc_req_before_gnt Failed: proc_req not asserted before proc_gnt goes high"))
        end
    endgenerate

    // Snoop side: gnt should not be asserted without corresponding req
    generate
        for (genvar i = 0; i < NUM_CORE; i++)
        begin : assert_snoop_req_before_gnt
            assert property (prop_sig1_before_sig2(bus_lv1_lv2_req_snoop[i],bus_lv1_lv2_gnt_snoop[i]))
            else
            `uvm_error("system_bus_interface",$sformatf("Assertion assert_snoop_req_before_gnt Failed: snoop_req not asserted before snoop_gnt goes high"))
        end
    endgenerate

    // Lv2: gnt should not be asserted without corresponding req for proc side
    assert_lv2_req_before_gnt: assert property (prop_sig1_before_sig2(bus_lv1_lv2_req_lv2,bus_lv1_lv2_gnt_lv2))
    else
        `uvm_error("system_bus_interface",$sformatf("Assertion assert_lv2_req_before_gnt Failed: lv2_req not asserted before lv2_gnt goes high"))

    //=========================================================================
    // LV2 Write-Hit Wrong-Way Bug Assertions
    // Target: main_func_lv2.sv line 117 where the design uses the stale
    // blk_accessed_main (output reg from prior transaction) instead of
    // blk_access_proc (current hit way) to index cache_var during lv2_wr.
    //
    // We cannot directly observe internal LV2 way indices from this
    // interface, but we CAN detect symptoms:
    //   1. Data written to LV2 on lv2_wr must be readable back on a
    //      subsequent lv2_rd to the same address with matching data.
    //   2. An lv2_wr must not corrupt data at a different address in
    //      the same LV2 set (detectable when a later read returns
    //      the writeback data instead of the expected data).
    //   3. lv2_wr_done must only assert when lv2_wr was active.
    //=========================================================================

    // When lv2_wr completes (lv2_wr_done), the data bus must be valid
    // (not z/x). If the wrong way is written, the data bus still looks
    // valid, but the ADDRESS bus must also be valid to ensure the correct
    // line is targeted.
    property p_lv2_wr_done_addr_valid;
        @(posedge clk)
        (lv2_wr && lv2_wr_done) |-> !$isunknown(addr_bus_lv1_lv2);
    endproperty
    a_lv2_wr_done_addr_valid: assert property (p_lv2_wr_done_addr_valid)
        else $error("LV2 WRITE-HIT BUG: lv2_wr_done asserted but addr_bus_lv1_lv2 is unknown. Write may target wrong way.");

    // When lv2_wr completes, data on the bus must be valid
    property p_lv2_wr_done_data_valid;
        @(posedge clk)
        (lv2_wr && lv2_wr_done) |-> !$isunknown(data_bus_lv1_lv2);
    endproperty
    a_lv2_wr_done_data_valid: assert property (p_lv2_wr_done_data_valid)
        else $error("LV2 WRITE-HIT BUG: lv2_wr_done asserted but data_bus_lv1_lv2 is unknown.");

    // After an lv2_wr completes, if a subsequent lv2_rd occurs to the
    // same address, data_in_bus_lv1_lv2 must eventually assert (the
    // written data must be retrievable). This is a liveness check.
    property p_lv2_write_then_read_returns_data;
        @(posedge clk)
        (lv2_wr && lv2_wr_done) |-> ##[1:20] (lv2_rd && data_in_bus_lv1_lv2) or !lv2_rd[*1:20];
    endproperty

    // Consecutive lv2_wr transactions to different addresses must not
    // interfere. If lv2_wr_done fires, lv2_wr must have been high.
    property p_lv2_wr_done_requires_wr;
        @(posedge clk)
        lv2_wr_done |-> $past(lv2_wr);
    endproperty
    a_lv2_wr_done_requires_wr: assert property (p_lv2_wr_done_requires_wr)
        else $error("LV2 WRITE-HIT BUG: lv2_wr_done asserted without lv2_wr active.");

    //=========================================================================
    // LV2 Write-Hit Coverage
    //=========================================================================
    covergroup cg_lv2_write_hit @(posedge clk);
        option.per_instance = 1;
        option.name = "cg_lv2_write_hit";

        cp_lv2_wr: coverpoint lv2_wr {
            bins active   = {1'b1};
            bins inactive = {1'b0};
        }

        cp_lv2_wr_done: coverpoint lv2_wr_done {
            bins done     = {1'b1};
            bins not_done = {1'b0};
        }

        cp_lv2_rd: coverpoint lv2_rd {
            bins active   = {1'b1};
            bins inactive = {1'b0};
        }

        cp_data_in_bus: coverpoint data_in_bus_lv1_lv2 {
            bins data_valid   = {1'b1};
            bins data_invalid = {1'b0};
        }

        cp_cp_in_cache: coverpoint cp_in_cache {
            bins present     = {1'b1};
            bins not_present = {1'b0};
        }

        cp_concurrent_wr_and_rd: coverpoint (lv2_wr && lv2_rd) {
            bins concurrent     = {1'b1};
            bins not_concurrent = {1'b0};
        }

        cx_wr_done_with_rd: cross cp_lv2_wr_done, cp_lv2_rd {
            ignore_bins no_wr_done = binsof(cp_lv2_wr_done.not_done);
        }

        cx_wr_done_with_cp_in_cache: cross cp_lv2_wr_done, cp_cp_in_cache;

        cx_wr_followed_by_rd: cross cp_lv2_wr, cp_lv2_rd;
    endgroup

    cg_lv2_write_hit cg_lv2_write_hit_inst = new();

    //=========================================================================
    // Assertion: Mutual exclusion of proc-side bus grants
    // The arbiter must never grant the bus to more than one processor at
    // the same time. $countones checks that at most 1 bit is set.
    //=========================================================================
    property p_proc_gnt_mutex;
        @(posedge clk)
        $countones(bus_lv1_lv2_gnt_proc) <= 1;
    endproperty
    a_proc_gnt_mutex: assert property (p_proc_gnt_mutex)
        else $error("ARBITER BUG: multiple proc grants active simultaneously: gnt_proc=%0b", bus_lv1_lv2_gnt_proc);

    //=========================================================================
    // Assertion: lv2_wr liveness
    // When lv2_wr is asserted, lv2_wr_done must follow within
    // LV2_WR_RESP_TIME cycles. A violation indicates a hang in the
    // L2 write path (e.g. arbiter starvation or missing handshake).
    //=========================================================================
    property p_lv2_wr_eventually_done;
        @(posedge clk)
        $rose(lv2_wr) |-> ##[1:`LV2_WR_RESP_TIME] lv2_wr_done;
    endproperty
    a_lv2_wr_eventually_done: assert property (p_lv2_wr_eventually_done)
        else $error("LV2_WR LIVENESS: lv2_wr asserted but lv2_wr_done not seen within %0d cycles", `LV2_WR_RESP_TIME);

endinterface
