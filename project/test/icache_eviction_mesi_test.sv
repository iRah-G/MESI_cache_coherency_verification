//=====================================================================
// Project: 4 core MESI cache design
// File Name: icache_eviction_mesi_test.sv
// Description: Directed test to verify that the I-cache eviction path
//              correctly invalidates the LRU victim's MESI state when
//              all 4 ways of a set are occupied.
//
// Scenario 1 (single index, single core):
//   CPU0 reads 5 unique-tag addresses at the same I-cache index.
//   After the 4th read all ways are full. The 5th read must:
//     - Set the LRU victim MESI to INVALID (freeing a block)
//     - Issue a bus request and fetch from L2
//     - Return correct data to the CPU
//
// Scenario 2 (second index, exercises different LRU victim way):
//   CPU0 fills a second cache set with 4 reads, then forces eviction
//   with a 5th read. Access order differs to target a different LRU
//   replacement way than Scenario 1.
//
// Scenario 3 (back-to-back evictions on original index):
//   Two more unique-tag reads on the first index to confirm repeated
//   evictions work correctly.
//=====================================================================

class icache_eviction_mesi_seq extends base_vseq;
    `uvm_object_utils(icache_eviction_mesi_seq)

    function new (string name = "icache_eviction_mesi_seq");
        super.new(name);
    endfunction : new

    virtual task body();
        //=================================================================
        // Scenario 1: fill index 0, then evict
        //=================================================================
        `uvm_info(get_type_name(), "S1.1: CPU0 read A (index 0, tag 0) -> fill way 3", UVM_LOW)
        do_on_cpu(CORE0, READ_REQ, 32'h0000_0000, FIX_WAIT, 10);

        `uvm_info(get_type_name(), "S1.2: CPU0 read B (index 0, tag 1) -> fill way 2", UVM_LOW)
        do_on_cpu(CORE0, READ_REQ, 32'h0001_0000, FIX_WAIT, 10);

        `uvm_info(get_type_name(), "S1.3: CPU0 read C (index 0, tag 2) -> fill way 1", UVM_LOW)
        do_on_cpu(CORE0, READ_REQ, 32'h0002_0000, FIX_WAIT, 10);

        `uvm_info(get_type_name(), "S1.4: CPU0 read D (index 0, tag 3) -> fill way 0 (set full)", UVM_LOW)
        do_on_cpu(CORE0, READ_REQ, 32'h0003_0000, FIX_WAIT, 10);

        `uvm_info(get_type_name(), "S1.5: CPU0 read E (index 0, tag 4) -> eviction required", UVM_LOW)
        do_on_cpu(CORE0, READ_REQ, 32'h0004_0000, FIX_WAIT, 10);

        //=================================================================
        // Scenario 2: fill index 1, different access order for LRU variety
        //=================================================================
        `uvm_info(get_type_name(), "S2.1: CPU0 read F (index 1, tag 0) -> fill way 3", UVM_LOW)
        do_on_cpu(CORE0, READ_REQ, 32'h0000_0004, FIX_WAIT, 10);

        `uvm_info(get_type_name(), "S2.2: CPU0 read G (index 1, tag 1) -> fill way 2", UVM_LOW)
        do_on_cpu(CORE0, READ_REQ, 32'h0001_0004, FIX_WAIT, 10);

        `uvm_info(get_type_name(), "S2.3: CPU0 read H (index 1, tag 2) -> fill way 1", UVM_LOW)
        do_on_cpu(CORE0, READ_REQ, 32'h0002_0004, FIX_WAIT, 10);

        `uvm_info(get_type_name(), "S2.4: re-read F to change LRU order", UVM_LOW)
        do_on_cpu(CORE0, READ_REQ, 32'h0000_0004, FIX_WAIT, 10);

        `uvm_info(get_type_name(), "S2.5: CPU0 read I (index 1, tag 3) -> fill way 0 (set full)", UVM_LOW)
        do_on_cpu(CORE0, READ_REQ, 32'h0003_0004, FIX_WAIT, 10);

        `uvm_info(get_type_name(), "S2.6: CPU0 read J (index 1, tag 4) -> eviction, different LRU victim", UVM_LOW)
        do_on_cpu(CORE0, READ_REQ, 32'h0004_0004, FIX_WAIT, 10);

        //=================================================================
        // Scenario 3: back-to-back evictions on index 0
        //=================================================================
        `uvm_info(get_type_name(), "S3.1: CPU0 read K (index 0, tag 5) -> second eviction on index 0", UVM_LOW)
        do_on_cpu(CORE0, READ_REQ, 32'h0005_0000, FIX_WAIT, 10);

        `uvm_info(get_type_name(), "S3.2: CPU0 read L (index 0, tag 6) -> third eviction on index 0", UVM_LOW)
        do_on_cpu(CORE0, READ_REQ, 32'h0006_0000, FIX_WAIT, 10);
    endtask

endclass : icache_eviction_mesi_seq


class icache_eviction_mesi_test extends base_test;
    `uvm_component_utils(icache_eviction_mesi_test)

    function new(string name, uvm_component parent);
        super.new(name, parent);
    endfunction : new

    function void build_phase(uvm_phase phase);
        uvm_config_wrapper::set(this, "tb.vsequencer.run_phase", "default_sequence", icache_eviction_mesi_seq::type_id::get());
        super.build_phase(phase);
    endfunction : build_phase

    task run_phase(uvm_phase phase);
        `uvm_info(get_type_name(), "Executing icache_eviction_mesi_test", UVM_LOW)
    endtask : run_phase

endclass : icache_eviction_mesi_test