//=====================================================================
// Project: 4 core MESI cache design
// File Name: lru_way3_eviction_test.sv
// Description: Directed test to verify pseudo-LRU update when way 3 is
//              accessed. After accessing way 3, bit[2] of the LRU state
//              must point away from the right subtree (bit[2]=0). If
//              bit[2] is incorrectly set to 1, way 3 becomes the eviction
//              candidate despite being the most recently used.
//
// Scenario (all to same D-cache index, different tags):
//   1. CPU0 reads addr A -> fills way 3 (first fill)
//   2. CPU0 reads addr B -> fills way 2
//   3. CPU0 reads addr C -> fills way 1
//   4. CPU0 reads addr D -> fills way 0 (set full)
//   5. CPU0 reads addr A -> hits way 3, LRU updated for blk 3
//   6. CPU0 reads addr E -> eviction required
//      Correct: way 3 protected (MRU), evict from left subtree
//      Bug:     way 3 evicted (bit[2]=1 points to right subtree)
//   7. CPU0 reads addr A -> if bug, addr A was evicted so this is a
//      miss; scoreboard expects a hit.
//=====================================================================

class lru_way3_eviction_seq extends base_vseq;
    `uvm_object_utils(lru_way3_eviction_seq)

    cpu_transaction_c trans;

    bit [`ADDR_WID_LV1-1:0] addr_a = 32'h8000_0000;
    bit [`ADDR_WID_LV1-1:0] addr_b = 32'h8001_0000;
    bit [`ADDR_WID_LV1-1:0] addr_c = 32'h8002_0000;
    bit [`ADDR_WID_LV1-1:0] addr_d = 32'h8003_0000;
    bit [`ADDR_WID_LV1-1:0] addr_e = 32'h8004_0000;

    function new (string name = "lru_way3_eviction_seq");
        super.new(name);
    endfunction : new

    virtual task body();
        `uvm_info(get_type_name(), "Step 1: CPU0 read A -> fill way 3", UVM_LOW)
        do_on_cpu(CORE0, READ_REQ, addr_a, FIX_WAIT, 10);

        `uvm_info(get_type_name(), "Step 2: CPU0 read B -> fill way 2", UVM_LOW)
        do_on_cpu(CORE0, READ_REQ, addr_b, FIX_WAIT, 10);

        `uvm_info(get_type_name(), "Step 3: CPU0 read C -> fill way 1", UVM_LOW)
        do_on_cpu(CORE0, READ_REQ, addr_c, FIX_WAIT, 10);

        `uvm_info(get_type_name(), "Step 4: CPU0 read D -> fill way 0 (set full)", UVM_LOW)
        do_on_cpu(CORE0, READ_REQ, addr_d, FIX_WAIT, 10);

        `uvm_info(get_type_name(), "Step 5: CPU0 read A -> hit way 3, LRU update for blk 3", UVM_LOW)
        do_on_cpu(CORE0, READ_REQ, addr_a, FIX_WAIT, 10);

        `uvm_info(get_type_name(), "Step 6: CPU0 read D -> hit way 0, LRU update for blk 0", UVM_LOW)
        do_on_cpu(CORE0, READ_REQ, addr_d, FIX_WAIT, 10);

        `uvm_info(get_type_name(), "Step 7: CPU0 read E -> eviction needed", UVM_LOW)
        do_on_cpu(CORE0, READ_REQ, addr_e, FIX_WAIT, 10);

        `uvm_info(get_type_name(), "Step 8: CPU0 read A -> must hit if way 3 was protected", UVM_LOW)
        do_on_cpu(CORE0, READ_REQ, addr_a, FIX_WAIT, 10);
    endtask

endclass : lru_way3_eviction_seq


class lru_way3_eviction_test extends base_test;
    `uvm_component_utils(lru_way3_eviction_test)

    function new(string name, uvm_component parent);
        super.new(name, parent);
    endfunction : new

    function void build_phase(uvm_phase phase);
        uvm_config_wrapper::set(this, "tb.vsequencer.run_phase", "default_sequence", lru_way3_eviction_seq::type_id::get());
        super.build_phase(phase);
    endfunction : build_phase

    task run_phase(uvm_phase phase);
        `uvm_info(get_type_name(), "Executing lru_way3_eviction_test", UVM_LOW)
    endtask : run_phase

endclass : lru_way3_eviction_test