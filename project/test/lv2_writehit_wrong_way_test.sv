//=====================================================================
// Project: 4 core MESI cache design
// File Name: lv2_writehit_wrong_way_test.sv
// Description: Directed test to expose the LV2 write-hit bug in
//              main_func_lv2.sv line 117. On a write-hit, the design
//              uses blk_accessed_main (stale, from prior transaction)
//              instead of blk_access_proc (current hit way) to index
//              cache_var. This causes data to be written to the WRONG
//              LV2 way, corrupting an unrelated cache line.
//
// Scenario:
//   1. CPU0 writes addr_A -> allocates in L1 (MODIFIED) and L2
//   2. CPU1 reads  addr_B (same L2 index, different tag) -> fills L2
//      way for addr_B, updates blk_accessed_main to B's way
//   3. CPU0 reads  addr_C (different index) -> triggers L1 eviction
//      of addr_A (MODIFIED), writeback to L2. L2 has a hit on addr_A
//      but uses stale blk_accessed_main (B's way), corrupting B's data
//   4. CPU1 reads  addr_B -> gets corrupted data (addr_A's data in
//      addr_B's way). Scoreboard detects data mismatch.
//=====================================================================

class lv2_writehit_wrong_way_seq extends base_vseq;
    `uvm_object_utils(lv2_writehit_wrong_way_seq)

    cpu_transaction_c trans;

    // L2: index=addr[19:2] (18-bit), tag=addr[31:20] (12-bit)
    // L1: index=addr[15:2] (14-bit), tag=addr[31:16] (16-bit)
    // addr_A and addr_B must share same L2 index (addr[19:2])
    // but differ in L2 tag (addr[31:20]) to hit different L2 ways.
    // addr_A: L2 index=0, L2 tag=0x800; L1 index=0, L1 tag=0x8000
    // addr_B: L2 index=0, L2 tag=0x900; L1 index=0, L1 tag=0x9000
    bit [`ADDR_WID_LV1-1:0] addr_A = 32'h8000_0000;
    bit [`ADDR_WID_LV1-1:0] addr_B = 32'h9000_0000;
    // Addresses to fill CPU0's remaining L1 ways (same L1 index=0, diff L1 tags)
    bit [`ADDR_WID_LV1-1:0] addr_C = 32'hA000_0000;
    bit [`ADDR_WID_LV1-1:0] addr_D = 32'hB000_0000;
    bit [`ADDR_WID_LV1-1:0] addr_E = 32'hC000_0000;
    // addr_F: different L1 index to trigger eviction of addr_A from L1
    bit [`ADDR_WID_LV1-1:0] addr_F = 32'hD000_0000;

    function new (string name = "lv2_writehit_wrong_way_seq");
        super.new(name);
    endfunction : new

    virtual task body();
        `uvm_info(get_type_name(), "Step 1: CPU0 write addr_A -> L1 MODIFIED, allocates in L2", UVM_LOW)
        do_on_cpu(CORE0, READ_REQ, addr_A, FIX_WAIT, 10);
        do_on_cpu(CORE0, WRITE_REQ, addr_A, FIX_WAIT, 10);

        `uvm_info(get_type_name(), "Step 2: CPU1 read addr_B (same L2 index, diff tag) -> fills different L2 way, updates blk_accessed_main", UVM_LOW)
        do_on_cpu(CORE1, READ_REQ, addr_B, FIX_WAIT, 10);

        `uvm_info(get_type_name(), "Step 3: CPU0 fill remaining L1 ways to force eviction of addr_A", UVM_LOW)
        do_on_cpu(CORE0, READ_REQ, addr_C, FIX_WAIT, 10);
        do_on_cpu(CORE0, READ_REQ, addr_D, FIX_WAIT, 10);
        do_on_cpu(CORE0, READ_REQ, addr_E, FIX_WAIT, 10);

        `uvm_info(get_type_name(), "Step 4: CPU0 read addr_F -> evicts MODIFIED addr_A from L1, writeback to L2 hits addr_A's way but bug writes to addr_B's way", UVM_LOW)
        do_on_cpu(CORE0, READ_REQ, addr_F, FIX_WAIT, 10);

        `uvm_info(get_type_name(), "Step 5: CPU1 read addr_B -> should get original addr_B data, NOT addr_A's data", UVM_LOW)
        do_on_cpu(CORE1, READ_REQ, addr_B, FIX_WAIT, 10);

        `uvm_info(get_type_name(), "Step 6: CPU2 read addr_A -> should get modified data written in step 1", UVM_LOW)
        do_on_cpu(CORE2, READ_REQ, addr_A, FIX_WAIT, 10);
    endtask

endclass : lv2_writehit_wrong_way_seq


class lv2_writehit_wrong_way_test extends base_test;
    `uvm_component_utils(lv2_writehit_wrong_way_test)

    function new(string name, uvm_component parent);
        super.new(name, parent);
    endfunction : new

    function void build_phase(uvm_phase phase);
        uvm_config_wrapper::set(this, "tb.vsequencer.run_phase", "default_sequence", lv2_writehit_wrong_way_seq::type_id::get());
        super.build_phase(phase);
    endfunction : build_phase

    task run_phase(uvm_phase phase);
        `uvm_info(get_type_name(), "Executing lv2_writehit_wrong_way_test", UVM_LOW)
    endtask : run_phase

endclass : lv2_writehit_wrong_way_test