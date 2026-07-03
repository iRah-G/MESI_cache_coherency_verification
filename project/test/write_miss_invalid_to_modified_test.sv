//=====================================================================
// Project: 4 core MESI cache design
// File Name: write_miss_invalid_to_modified_test.sv
// Description: Directed test for INVALID -> MODIFIED via D-cache write
//              miss (Gap #1). CPU0 writes to an address never read,
//              forcing a BusRdX fetch then immediate transition to
//              MODIFIED without an intermediate EXCLUSIVE state.
//              CPU1 then reads the same address to verify data and
//              trigger MODIFIED -> SHARED snoop-side transition.
//
// Addresses: 0xF100_0000 - 0xF100_0010 (unique to this test)
//=====================================================================

class write_miss_invalid_to_modified_seq extends base_vseq;
    `uvm_object_utils(write_miss_invalid_to_modified_seq)

    cpu_transaction_c trans;

    bit [`ADDR_WID_LV1-1:0] addr_A = 32'hF100_0000;
    bit [`ADDR_WID_LV1-1:0] addr_B = 32'hF100_0004;
    bit [`ADDR_WID_LV1-1:0] addr_C = 32'hF100_0008;

    function new (string name = "write_miss_invalid_to_modified_seq");
        super.new(name);
    endfunction : new

    virtual task body();
        `uvm_info(get_type_name(), "Step 1: CPU0 write addr_A (never read) -> I->M via BusRdX", UVM_LOW)
        do_on_cpu(CORE0, WRITE_REQ, addr_A, FIX_WAIT, 10);

        `uvm_info(get_type_name(), "Step 2: CPU0 read addr_A -> M hit, verify data", UVM_LOW)
        do_on_cpu(CORE0, READ_REQ, addr_A, FIX_WAIT, 10);

        `uvm_info(get_type_name(), "Step 3: CPU1 read addr_A -> snoop M->S on CPU0, CPU1 gets S", UVM_LOW)
        do_on_cpu(CORE1, READ_REQ, addr_A, FIX_WAIT, 10);

        `uvm_info(get_type_name(), "Step 4: CPU2 write addr_B (never read) -> I->M via BusRdX", UVM_LOW)
        do_on_cpu(CORE2, WRITE_REQ, addr_B, FIX_WAIT, 10);

        `uvm_info(get_type_name(), "Step 5: CPU3 write addr_C (never read) -> I->M via BusRdX", UVM_LOW)
        do_on_cpu(CORE3, WRITE_REQ, addr_C, FIX_WAIT, 10);

        `uvm_info(get_type_name(), "Step 6: CPU0 read addr_B -> verify CPU2's write data", UVM_LOW)
        do_on_cpu(CORE0, READ_REQ, addr_B, FIX_WAIT, 10);
    endtask

endclass : write_miss_invalid_to_modified_seq


class write_miss_invalid_to_modified_test extends base_test;
    `uvm_component_utils(write_miss_invalid_to_modified_test)

    function new(string name, uvm_component parent);
        super.new(name, parent);
    endfunction : new

    function void build_phase(uvm_phase phase);
        uvm_config_wrapper::set(this, "tb.vsequencer.run_phase", "default_sequence", write_miss_invalid_to_modified_seq::type_id::get());
        super.build_phase(phase);
    endfunction : build_phase

    task run_phase(uvm_phase phase);
        `uvm_info(get_type_name(), "Executing write_miss_invalid_to_modified_test", UVM_LOW)
    endtask : run_phase

endclass : write_miss_invalid_to_modified_test
