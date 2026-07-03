//=====================================================================
// Project: 4 core MESI cache design
// File Name: write_miss_modified_victim_test.sv
// Description: Directed test for write-miss with replacement of a
//              MODIFIED victim (Gap #6). CPU0 fills all 4 D-cache ways
//              with MODIFIED lines (read+write each), then does a write
//              miss to a 5th address at the same index. The LRU victim
//              is MODIFIED, requiring writeback to L2 BEFORE the BusRdX
//              fetch for the new line. This exercises the full
//              M->I (writeback) then I->M (BusRdX) replacement path.
//
// Addresses: 0xF300_xxxx (unique to this test, L1 index=0)
//=====================================================================

class write_miss_modified_victim_seq extends base_vseq;
    `uvm_object_utils(write_miss_modified_victim_seq)

    cpu_transaction_c trans;

    bit [`ADDR_WID_LV1-1:0] addr [5] = '{32'hF300_0000, 32'hF301_0000,
                                           32'hF302_0000, 32'hF303_0000,
                                           32'hF304_0000};

    function new (string name = "write_miss_modified_victim_seq");
        super.new(name);
    endfunction : new

    virtual task body();
        `uvm_info(get_type_name(), "Phase 1: Fill 4 L1 ways with MODIFIED lines on CPU0", UVM_LOW)
        for (int i = 0; i < 4; i++) begin
            do_on_cpu(CORE0, READ_REQ, addr[i], FIX_WAIT, 10);
            do_on_cpu(CORE0, WRITE_REQ, addr[i], FIX_WAIT, 10);
        end

        `uvm_info(get_type_name(), "Phase 2: CPU0 write miss addr[4] -> evict MODIFIED victim, writeback then BusRdX", UVM_LOW)
        do_on_cpu(CORE0, WRITE_REQ, addr[4], FIX_WAIT, 10);

        `uvm_info(get_type_name(), "Phase 3: CPU1 read evicted addr[0] -> verify writeback data in L2", UVM_LOW)
        do_on_cpu(CORE1, READ_REQ, addr[0], FIX_WAIT, 10);

        `uvm_info(get_type_name(), "Phase 4: CPU1 read addr[4] -> verify CPU0's write-miss data", UVM_LOW)
        do_on_cpu(CORE1, READ_REQ, addr[4], FIX_WAIT, 10);
    endtask

endclass : write_miss_modified_victim_seq


class write_miss_modified_victim_test extends base_test;
    `uvm_component_utils(write_miss_modified_victim_test)

    function new(string name, uvm_component parent);
        super.new(name, parent);
    endfunction : new

    function void build_phase(uvm_phase phase);
        uvm_config_wrapper::set(this, "tb.vsequencer.run_phase", "default_sequence", write_miss_modified_victim_seq::type_id::get());
        super.build_phase(phase);
    endfunction : build_phase

    task run_phase(uvm_phase phase);
        `uvm_info(get_type_name(), "Executing write_miss_modified_victim_test", UVM_LOW)
    endtask : run_phase

endclass : write_miss_modified_victim_test
