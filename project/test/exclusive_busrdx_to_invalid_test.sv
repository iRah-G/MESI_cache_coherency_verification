//=====================================================================
// Project: 4 core MESI cache design
// File Name: exclusive_busrdx_to_invalid_test.sv
// Description: Directed test for EXCLUSIVE + BusRdX -> INVALID snoop
//              transition (Gap #4). CPU0 reads addr_A to get EXCLUSIVE,
//              then CPU1 does a write miss to addr_A (BusRdX), which
//              must transition CPU0's EXCLUSIVE directly to INVALID
//              without passing through SHARED first.
//
// Addresses: 0xF200_0000 - 0xF200_0010 (unique to this test)
//=====================================================================

class exclusive_busrdx_to_invalid_seq extends base_vseq;
    `uvm_object_utils(exclusive_busrdx_to_invalid_seq)

    cpu_transaction_c trans;

    bit [`ADDR_WID_LV1-1:0] addr_A = 32'hF200_0000;
    bit [`ADDR_WID_LV1-1:0] addr_B = 32'hF200_0004;

    function new (string name = "exclusive_busrdx_to_invalid_seq");
        super.new(name);
    endfunction : new

    virtual task body();
        `uvm_info(get_type_name(), "Step 1: CPU0 read addr_A -> EXCLUSIVE", UVM_LOW)
        do_on_cpu(CORE0, READ_REQ, addr_A, FIX_WAIT, 10);

        `uvm_info(get_type_name(), "Step 2: CPU1 write addr_A (write miss) -> BusRdX, CPU0 E->I", UVM_LOW)
        do_on_cpu(CORE1, WRITE_REQ, addr_A, FIX_WAIT, 10);

        `uvm_info(get_type_name(), "Step 3: CPU0 read addr_A -> must be a miss (INVALID)", UVM_LOW)
        do_on_cpu(CORE0, READ_REQ, addr_A, FIX_WAIT, 10);

        `uvm_info(get_type_name(), "Step 4: CPU2 read addr_B -> EXCLUSIVE", UVM_LOW)
        do_on_cpu(CORE2, READ_REQ, addr_B, FIX_WAIT, 10);

        `uvm_info(get_type_name(), "Step 5: CPU3 write addr_B (write miss) -> BusRdX, CPU2 E->I", UVM_LOW)
        do_on_cpu(CORE3, WRITE_REQ, addr_B, FIX_WAIT, 10);

        `uvm_info(get_type_name(), "Step 6: CPU2 read addr_B -> must be a miss (INVALID)", UVM_LOW)
        do_on_cpu(CORE2, READ_REQ, addr_B, FIX_WAIT, 10);
    endtask

endclass : exclusive_busrdx_to_invalid_seq


class exclusive_busrdx_to_invalid_test extends base_test;
    `uvm_component_utils(exclusive_busrdx_to_invalid_test)

    function new(string name, uvm_component parent);
        super.new(name, parent);
    endfunction : new

    function void build_phase(uvm_phase phase);
        uvm_config_wrapper::set(this, "tb.vsequencer.run_phase", "default_sequence", exclusive_busrdx_to_invalid_seq::type_id::get());
        super.build_phase(phase);
    endfunction : build_phase

    task run_phase(uvm_phase phase);
        `uvm_info(get_type_name(), "Executing exclusive_busrdx_to_invalid_test", UVM_LOW)
    endtask : run_phase

endclass : exclusive_busrdx_to_invalid_test
