//=====================================================================
// Project: 4 core MESI cache design
// File Name: test_lib.svh
// Description: Base test class and list of tests
// Designers: Venky & Suru
//=====================================================================
//add your testcase files in here

`include "base_test.sv"
`include "five_trans_test.sv"
`include "read_miss_icache.sv"
`include "mesi_shared_snoop_test.sv"
`include "lru_way3_eviction_test.sv"
`include "icache_eviction_test.sv"
`include "snoop_invalidate_mesi_test.sv"
`include "icache_eviction_mesi_test.sv"
`include "lv2_writehit_wrong_way_test.sv"
`include "multicore_writeback_contention_test.sv"
`include "exclusive_busrdx_to_invalid_test.sv"
`include "write_miss_invalid_to_modified_test.sv"
`include "write_miss_modified_victim_test.sv"
