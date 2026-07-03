//=====================================================================
// Project: 4 core MESI cache design
// File Name: cpu_lv1_interface.sv
// Description: Basic CPU-LV1 interface with assertions
// Designers: Venky & Suru
//=====================================================================

`define CPU_RD_RESP_TIME    100
`define CPU_WR_RESP_TIME    100

interface cpu_lv1_interface(input clk);

    import uvm_pkg::*;
    `include "uvm_macros.svh"

    parameter DATA_WID_LV1           = `DATA_WID_LV1       ;
    parameter ADDR_WID_LV1           = `ADDR_WID_LV1       ;

    reg   [DATA_WID_LV1 - 1   : 0] data_bus_cpu_lv1_reg = 32'hz ;

    wire  [DATA_WID_LV1 - 1   : 0] data_bus_cpu_lv1        ;
    logic [ADDR_WID_LV1 - 1   : 0] addr_bus_cpu_lv1        ;
    logic                          cpu_rd                  ;
    logic                          cpu_wr                  ;
    logic                          cpu_rden                ;
    logic                          cpu_wren                ;
    logic                          cpu_wr_done             ;
    logic                          data_in_bus_cpu_lv1     ;

    assign data_bus_cpu_lv1 = data_bus_cpu_lv1_reg ;

    // initialization
    initial begin
      cpu_rd   = 1'b0;
      cpu_wr   = 1'b0;
      cpu_rden = 1'b0;
      cpu_wren = 1'b0;
    end

    //Assertions  TO-DO:  ADD MORE!!

    // cpu_wr and cpu_rd should not be asserted at the same clock cycle
    property prop_simult_cpu_wr_rd;
        @(posedge clk)
          not(cpu_rd && cpu_wr);
    endproperty

    assert_simult_cpu_wr_rd: assert property (prop_simult_cpu_wr_rd)
    else
        `uvm_error("cpu_lv1_interface",$sformatf("Assertion assert_simult_cpu_wr_rd Failed: cpu_wr and cpu_rd asserted simultaneously"))

    // property that checks that signal_1 is asserted in the previous cycle of signal_2 assertion
    property prop_sig1_before_sig2(signal_1,signal_2);
    @(posedge clk)
        signal_2 |-> $past(signal_1);
    endproperty

    // cpu_wr_done should not be asserted without cpu_wr being asserted in previous cycle
    assert_cpu_wr_done: assert property (prop_sig1_before_sig2(cpu_wr,cpu_wr_done))
    else
        `uvm_error("cpu_lv1_interface",$sformatf("Assertion assert_cpu_wr_done Failed: cpu_wr_done asserted without cpu_wr_done"))

    // data_in_bus_cpu_lv1 should not be asserted without cpu_rd being asserted in previous cycle
    assert_data_in_bus_cpu_rd: assert property (prop_sig1_before_sig2(cpu_rd,data_in_bus_cpu_lv1))
    else
        `uvm_error("cpu_lv1_interface",$sformatf("Assertion assert_data_in_bus_cpu_rd Failed: data_in_bus_cpu_lv1 asserted without cpu_rd"))

    // property that checks that signal_2 needs to be legal(should not have x's or z's) when signal_1 is asserted
    property prop_legal(signal_1,signal_2);
    @(posedge clk)
        signal_1  |-> not($isunknown(signal_2));
    endproperty

    assert_data_bus_legal: assert property (prop_legal({cpu_wr | data_in_bus_cpu_lv1},data_bus_cpu_lv1))
    else
        `uvm_error("cpu_lv1_interface",$sformatf("Assertion assert_data_bus_legal Failed: data_bus_cpu_lv1 not legal when either cpu_wr or data_in_bus_cpu_lv1 are high"))

    assert_addr_bus_legal: assert property (prop_legal({cpu_rd | cpu_wr},addr_bus_cpu_lv1))
    else
        `uvm_error("cpu_lv1_interface",$sformatf("Assertion assert_addr_bus_legal Failed: addr_bus_cpu_lv1 is not legal value when either cpu_rd or cpu_wr is high"))

    //=========================================================================
    // Liveness assertion: every cpu_rd must eventually be followed by
    // data_in_bus_cpu_lv1 (read data returned) within CPU_RD_RESP_TIME cycles.
    // Bug in I-cache eviction path: cpu_rd with no free block never gets
    // data_in_bus_cpu_lv1, causing a hang.
    //=========================================================================
    property p_cpu_rd_eventually_data;
        @(posedge clk)
        $rose(cpu_rd) |-> ##[1:`CPU_RD_RESP_TIME] data_in_bus_cpu_lv1;
    endproperty
    a_cpu_rd_eventually_data: assert property (p_cpu_rd_eventually_data)
        else $error("CPU_RD LIVENESS: cpu_rd asserted but data_in_bus_cpu_lv1 not seen within %0d cycles", `CPU_RD_RESP_TIME);

    //=========================================================================
    // Covergroup: I-cache and D-cache read/write scenarios
    //=========================================================================
    covergroup cg_cpu_lv1_ops @(posedge clk);
        option.per_instance = 1;
        option.name = "cg_cpu_lv1_ops";

        cp_cpu_rd: coverpoint cpu_rd {
            bins active   = {1'b1};
            bins inactive = {1'b0};
        }

        cp_cpu_wr: coverpoint cpu_wr {
            bins active   = {1'b1};
            bins inactive = {1'b0};
        }

        cp_data_returned: coverpoint data_in_bus_cpu_lv1 {
            bins returned     = {1'b1};
            bins not_returned = {1'b0};
        }

        cp_wr_done: coverpoint cpu_wr_done {
            bins done     = {1'b1};
            bins not_done = {1'b0};
        }

        cp_addr_range: coverpoint addr_bus_cpu_lv1[31:30] iff (cpu_rd || cpu_wr) {
            bins icache_range = {2'b00};
            bins dcache_range = {[2'b01:2'b11]};
        }

        cx_rd_addr: cross cp_cpu_rd, cp_addr_range {
            ignore_bins inactive = binsof(cp_cpu_rd.inactive);
        }
    endgroup

    cg_cpu_lv1_ops cg_cpu_lv1_ops_inst = new();

    //=========================================================================
    // Assertion: cpu_wr liveness
    // Every cpu_wr must eventually be followed by cpu_wr_done within
    // CPU_WR_RESP_TIME cycles. A violation indicates a hang in the
    // write path (e.g. arbiter starvation, missing invalidation_done,
    // or broken MESI transition).
    //=========================================================================
    property p_cpu_wr_eventually_done;
        @(posedge clk)
        $rose(cpu_wr) |-> ##[1:`CPU_WR_RESP_TIME] cpu_wr_done;
    endproperty
    a_cpu_wr_eventually_done: assert property (p_cpu_wr_eventually_done)
        else $error("CPU_WR LIVENESS: cpu_wr asserted but cpu_wr_done not seen within %0d cycles", `CPU_WR_RESP_TIME);

endinterface
