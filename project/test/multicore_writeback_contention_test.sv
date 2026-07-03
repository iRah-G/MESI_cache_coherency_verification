//=====================================================================
// Project: 4 core MESI cache design
// File Name: multicore_writeback_contention_test.sv
// Description: Directed test to stress the arbiter mutual exclusion
//              and lv2_wr liveness assertions. All 4 cores write to
//              addresses that map to the SAME L1 index, filling their
//              4 L1 ways with MODIFIED lines. Then each core reads a
//              new address at that index, forcing simultaneous L1
//              evictions of MODIFIED lines -> L2 writebacks. This
//              creates heavy contention on the system bus arbiter.
//
// Targets:
//   - a_proc_gnt_mutex  (system_bus_interface.sv)
//   - a_lv2_wr_eventually_done (system_bus_interface.sv)
//   - a_cpu_wr_eventually_done (cpu_lv1_interface.sv)
//=====================================================================

class multicore_writeback_contention_seq extends base_vseq;
    `uvm_object_utils(multicore_writeback_contention_seq)

    cpu_transaction_c trans;

    // All addresses share L1 index=0 (addr[15:2]=0) but differ in L1 tag (addr[31:16]).
    // Each core gets 4 addresses to fill its 4 L1 ways, plus 1 eviction trigger.
    // CPU0 tags: 0x8000-0x8003, evict trigger: 0x8004
    // CPU1 tags: 0x8010-0x8013, evict trigger: 0x8014
    // CPU2 tags: 0x8020-0x8023, evict trigger: 0x8024
    // CPU3 tags: 0x8030-0x8033, evict trigger: 0x8034
    bit [`ADDR_WID_LV1-1:0] cpu0_addr [5] = '{32'h8000_0000, 32'h8001_0000, 32'h8002_0000, 32'h8003_0000, 32'h8004_0000};
    bit [`ADDR_WID_LV1-1:0] cpu1_addr [5] = '{32'h8010_0000, 32'h8011_0000, 32'h8012_0000, 32'h8013_0000, 32'h8014_0000};
    bit [`ADDR_WID_LV1-1:0] cpu2_addr [5] = '{32'h8020_0000, 32'h8021_0000, 32'h8022_0000, 32'h8023_0000, 32'h8024_0000};
    bit [`ADDR_WID_LV1-1:0] cpu3_addr [5] = '{32'h8030_0000, 32'h8031_0000, 32'h8032_0000, 32'h8033_0000, 32'h8034_0000};

    function new (string name = "multicore_writeback_contention_seq");
        super.new(name);
    endfunction : new

    virtual task body();
        // Phase 1: Each core reads 4 addresses to fill L1 ways, then writes to make MODIFIED
        `uvm_info(get_type_name(), "Phase 1: CPU0 fill 4 ways with MODIFIED lines", UVM_LOW)
        for (int i = 0; i < 4; i++) begin
            do_on_cpu(CORE0, READ_REQ, cpu0_addr[i], FIX_WAIT, 10);
            do_on_cpu(CORE0, WRITE_REQ, cpu0_addr[i], FIX_WAIT, 10);
        end

        `uvm_info(get_type_name(), "Phase 1: CPU1 fill 4 ways with MODIFIED lines", UVM_LOW)
        for (int i = 0; i < 4; i++) begin
            do_on_cpu(CORE1, READ_REQ, cpu1_addr[i], FIX_WAIT, 10);
            do_on_cpu(CORE1, WRITE_REQ, cpu1_addr[i], FIX_WAIT, 10);
        end

        `uvm_info(get_type_name(), "Phase 1: CPU2 fill 4 ways with MODIFIED lines", UVM_LOW)
        for (int i = 0; i < 4; i++) begin
            do_on_cpu(CORE2, READ_REQ, cpu2_addr[i], FIX_WAIT, 10);
            do_on_cpu(CORE2, WRITE_REQ, cpu2_addr[i], FIX_WAIT, 10);
        end

        `uvm_info(get_type_name(), "Phase 1: CPU3 fill 4 ways with MODIFIED lines", UVM_LOW)
        for (int i = 0; i < 4; i++) begin
            do_on_cpu(CORE3, READ_REQ, cpu3_addr[i], FIX_WAIT, 10);
            do_on_cpu(CORE3, WRITE_REQ, cpu3_addr[i], FIX_WAIT, 10);
        end

        // Phase 2: Each core reads a 5th address at the same index, forcing
        // eviction of LRU MODIFIED line -> lv2_wr writeback to L2.
        // All 4 cores do this back-to-back to maximize bus contention.
        `uvm_info(get_type_name(), "Phase 2: All cores trigger MODIFIED evictions (bus contention)", UVM_LOW)
        do_on_cpu(CORE0, READ_REQ, cpu0_addr[4], FIX_WAIT, 5);
        do_on_cpu(CORE1, READ_REQ, cpu1_addr[4], FIX_WAIT, 5);
        do_on_cpu(CORE2, READ_REQ, cpu2_addr[4], FIX_WAIT, 5);
        do_on_cpu(CORE3, READ_REQ, cpu3_addr[4], FIX_WAIT, 5);

        // Phase 3: Verify written-back data is intact by reading evicted
        // addresses from a different core (forces L2 read).
        `uvm_info(get_type_name(), "Phase 3: Cross-core reads to verify L2 writeback integrity", UVM_LOW)
        do_on_cpu(CORE1, READ_REQ, cpu0_addr[0], FIX_WAIT, 10);
        do_on_cpu(CORE2, READ_REQ, cpu1_addr[0], FIX_WAIT, 10);
        do_on_cpu(CORE3, READ_REQ, cpu2_addr[0], FIX_WAIT, 10);
        do_on_cpu(CORE0, READ_REQ, cpu3_addr[0], FIX_WAIT, 10);
    endtask

endclass : multicore_writeback_contention_seq


class multicore_writeback_contention_test extends base_test;
    `uvm_component_utils(multicore_writeback_contention_test)

    function new(string name, uvm_component parent);
        super.new(name, parent);
    endfunction : new

    function void build_phase(uvm_phase phase);
        uvm_config_wrapper::set(this, "tb.vsequencer.run_phase", "default_sequence", multicore_writeback_contention_seq::type_id::get());
        super.build_phase(phase);
    endfunction : build_phase

    task run_phase(uvm_phase phase);
        `uvm_info(get_type_name(), "Executing multicore_writeback_contention_test", UVM_LOW)
    endtask : run_phase

endclass : multicore_writeback_contention_test