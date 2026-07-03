//=====================================================================
// Project: 4 core MESI cache design
// File Name: mesi_shared_snoop_test.sv
// Description: Directed test to verify SHARED snoop-side MESI transitions.
//              Exercises the path where a SHARED line receives bus_rdx or
//              invalidate and must transition to INVALID.
//
// Scenario:
//   1. CPU0 reads address A (D-cache miss) -> gets EXCLUSIVE
//   2. CPU1 reads address A (D-cache miss) -> both CPU0 & CPU1 go SHARED
//   3. CPU1 writes address A -> generates BusRdX/Invalidate on the bus
//      CPU0's SHARED line should transition to INVALID.
//   4. CPU0 reads address A again -> should be a miss (state is INVALID)
//=====================================================================

class mesi_shared_snoop_seq extends base_vseq;
    `uvm_object_utils(mesi_shared_snoop_seq)

    cpu_transaction_c trans;
    bit [`ADDR_WID_LV1-1:0] test_addr = 32'hC000_0000;

    function new (string name = "mesi_shared_snoop_seq");
        super.new(name);
    endfunction : new

    virtual task body();
        `uvm_info(get_type_name(), "Step 1: CPU0 read -> EXCLUSIVE", UVM_LOW)
        do_on_cpu(CORE0, READ_REQ, test_addr, FIX_WAIT, 10);

        `uvm_info(get_type_name(), "Step 2: CPU1 read -> both SHARED", UVM_LOW)
        do_on_cpu(CORE1, READ_REQ, test_addr, FIX_WAIT, 10);

        `uvm_info(get_type_name(), "Step 3: CPU1 write -> CPU0 SHARED must become INVALID", UVM_LOW)
        do_on_cpu(CORE1, WRITE_REQ, test_addr, FIX_WAIT, 10);

        `uvm_info(get_type_name(), "Step 4: CPU0 read again -> should miss (INVALID)", UVM_LOW)
        do_on_cpu(CORE0, READ_REQ, test_addr, FIX_WAIT, 10);
    endtask

endclass : mesi_shared_snoop_seq


class mesi_shared_snoop_test extends base_test;
    `uvm_component_utils(mesi_shared_snoop_test)

    function new(string name, uvm_component parent);
        super.new(name, parent);
    endfunction : new

    function void build_phase(uvm_phase phase);
        uvm_config_wrapper::set(this, "tb.vsequencer.run_phase", "default_sequence", mesi_shared_snoop_seq::type_id::get());
        super.build_phase(phase);
    endfunction : build_phase

    task run_phase(uvm_phase phase);
        `uvm_info(get_type_name(), "Executing mesi_shared_snoop_test", UVM_LOW)
    endtask : run_phase

endclass : mesi_shared_snoop_test