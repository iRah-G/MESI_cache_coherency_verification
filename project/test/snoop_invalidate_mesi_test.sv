//=====================================================================
// Project: 4 core MESI cache design
// File Name: snoop_invalidate_mesi_test.sv
// Description: Directed test to verify snoop-side invalidation MESI
//              transitions with concurrent processor-side activity.
//
// Scenario:
//   1. CPU0 reads addr_A (D-cache) -> EXCLUSIVE
//   2. CPU1 reads addr_A (D-cache) -> both CPU0,CPU1 go SHARED
//   3. CPU0 reads addr_B (different D-cache addr) with minimal wait,
//      then CPU1 writes addr_A (generates invalidate). CPU0's snoop
//      path processes the invalidate while cpu_rd is active.
//   4. CPU0 reads addr_A -> should miss (state must be INVALID)
//=====================================================================

class snoop_invalidate_mesi_seq extends base_vseq;
    `uvm_object_utils(snoop_invalidate_mesi_seq)

    cpu_transaction_c trans;

    bit [`ADDR_WID_LV1-1:0] addr_A = 32'hC000_0000;
    bit [`ADDR_WID_LV1-1:0] addr_B = 32'hD000_0000;
    bit [`ADDR_WID_LV1-1:0] addr_C = 32'hE000_0000;

    function new (string name = "snoop_invalidate_mesi_seq");
        super.new(name);
    endfunction : new

    virtual task body();
        `uvm_info(get_type_name(), "Step 1: CPU0 read addr_A -> EXCLUSIVE", UVM_LOW)
        do_on_cpu(CORE0, READ_REQ, addr_A, FIX_WAIT, 10);

        `uvm_info(get_type_name(), "Step 2: CPU1 read addr_A -> both SHARED", UVM_LOW)
        do_on_cpu(CORE1, READ_REQ, addr_A, FIX_WAIT, 10);

        `uvm_info(get_type_name(), "Step 3a: CPU0 read addr_B (keep cpu_rd active)", UVM_LOW)
        do_on_cpu(CORE0, READ_REQ, addr_B, FIX_WAIT, 1);

        `uvm_info(get_type_name(), "Step 3b: CPU1 write addr_A -> invalidate (CPU0 cpu_rd active)", UVM_LOW)
        do_on_cpu(CORE1, WRITE_REQ, addr_A, FIX_WAIT, 1);

        `uvm_info(get_type_name(), "Step 4: CPU0 read addr_A -> should miss (INVALID)", UVM_LOW)
        do_on_cpu(CORE0, READ_REQ, addr_A, FIX_WAIT, 10);

        `uvm_info(get_type_name(), "Step 5: CPU2 read addr_C -> EXCLUSIVE", UVM_LOW)
        do_on_cpu(CORE2, READ_REQ, addr_C, FIX_WAIT, 10);

        `uvm_info(get_type_name(), "Step 6: CPU3 read addr_C -> both SHARED", UVM_LOW)
        do_on_cpu(CORE3, READ_REQ, addr_C, FIX_WAIT, 10);

        `uvm_info(get_type_name(), "Step 7: CPU2 read addr_B (keep cpu_rd active)", UVM_LOW)
        do_on_cpu(CORE2, READ_REQ, addr_B, FIX_WAIT, 1);

        `uvm_info(get_type_name(), "Step 8: CPU3 write addr_C -> invalidate (CPU2 cpu_rd active)", UVM_LOW)
        do_on_cpu(CORE3, WRITE_REQ, addr_C, FIX_WAIT, 1);

        `uvm_info(get_type_name(), "Step 9: CPU2 read addr_C -> should miss (INVALID)", UVM_LOW)
        do_on_cpu(CORE2, READ_REQ, addr_C, FIX_WAIT, 10);
    endtask

endclass : snoop_invalidate_mesi_seq


class snoop_invalidate_mesi_test extends base_test;
    `uvm_component_utils(snoop_invalidate_mesi_test)

    function new(string name, uvm_component parent);
        super.new(name, parent);
    endfunction : new

    function void build_phase(uvm_phase phase);
        uvm_config_wrapper::set(this, "tb.vsequencer.run_phase", "default_sequence", snoop_invalidate_mesi_seq::type_id::get());
        super.build_phase(phase);
    endfunction : build_phase

    task run_phase(uvm_phase phase);
        `uvm_info(get_type_name(), "Executing snoop_invalidate_mesi_test", UVM_LOW)
    endtask : run_phase

endclass : snoop_invalidate_mesi_test