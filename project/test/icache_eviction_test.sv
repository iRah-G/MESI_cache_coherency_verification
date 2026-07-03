//=====================================================================
// Project: 4 core MESI cache design
// File Name: icache_eviction_test.sv
// Description: Directed test to verify I-cache read miss when no free
//              block is available (eviction required). Fills all 4 ways
//              of an I-cache set, then reads a 5th address at the same
//              index to force eviction. The design must request the bus,
//              fetch from L2, update cache, and return data to the CPU.
//
// Scenario (all to same I-cache index 0, different tags):
//   1. CPU0 reads addr A -> fill way 3 (first fill)
//   2. CPU0 reads addr B -> fill way 2
//   3. CPU0 reads addr C -> fill way 1
//   4. CPU0 reads addr D -> fill way 0 (set full)
//   5. CPU0 reads addr E -> eviction required, must fetch from L2
//      Bug: no bus request, no L2 fetch, CPU hangs
//=====================================================================

class icache_eviction_seq extends base_vseq;
    `uvm_object_utils(icache_eviction_seq)

    cpu_transaction_c trans;

    bit [`ADDR_WID_LV1-1:0] addr_a = 32'h0000_0000;
    bit [`ADDR_WID_LV1-1:0] addr_b = 32'h0001_0000;
    bit [`ADDR_WID_LV1-1:0] addr_c = 32'h0002_0000;
    bit [`ADDR_WID_LV1-1:0] addr_d = 32'h0003_0000;
    bit [`ADDR_WID_LV1-1:0] addr_e = 32'h0004_0000;

    function new (string name = "icache_eviction_seq");
        super.new(name);
    endfunction : new

    virtual task body();
        `uvm_info(get_type_name(), "Step 1: CPU0 read A (I-cache) -> fill way 3", UVM_LOW)
        do_on_cpu(CORE0, READ_REQ, addr_a, FIX_WAIT, 10);

        `uvm_info(get_type_name(), "Step 2: CPU0 read B (I-cache) -> fill way 2", UVM_LOW)
        do_on_cpu(CORE0, READ_REQ, addr_b, FIX_WAIT, 10);

        `uvm_info(get_type_name(), "Step 3: CPU0 read C (I-cache) -> fill way 1", UVM_LOW)
        do_on_cpu(CORE0, READ_REQ, addr_c, FIX_WAIT, 10);

        `uvm_info(get_type_name(), "Step 4: CPU0 read D (I-cache) -> fill way 0 (set full)", UVM_LOW)
        do_on_cpu(CORE0, READ_REQ, addr_d, FIX_WAIT, 10);

        `uvm_info(get_type_name(), "Step 5: CPU0 read E (I-cache) -> eviction required", UVM_LOW)
        do_on_cpu(CORE0, READ_REQ, addr_e, FIX_WAIT, 10);
    endtask

endclass : icache_eviction_seq


class icache_eviction_test extends base_test;
    `uvm_component_utils(icache_eviction_test)

    function new(string name, uvm_component parent);
        super.new(name, parent);
    endfunction : new

    function void build_phase(uvm_phase phase);
        uvm_config_wrapper::set(this, "tb.vsequencer.run_phase", "default_sequence", icache_eviction_seq::type_id::get());
        super.build_phase(phase);
    endfunction : build_phase

    task run_phase(uvm_phase phase);
        `uvm_info(get_type_name(), "Executing icache_eviction_test", UVM_LOW)
    endtask : run_phase

endclass : icache_eviction_test