#!/bin/bash
#add passing test cases here
declare -a arr=(
        "base_test"
        "five_trans_test"
        "read_miss_icache"
        "mesi_shared_snoop_test"
        "lru_way3_eviction_test"
        "icache_eviction_test"
        "snoop_invalidate_mesi_test"
        "icache_eviction_mesi_test"
        "lv2_writehit_wrong_way_test"
        "multicore_writeback_contention_test"
        "write_miss_invalid_to_modified_test"
        "exclusive_busrdx_to_invalid_test"
        "write_miss_modified_victim_test"
        )
#number of times to run each test case
if [[ $# -eq 0 ]]; then
    LIMIT=10
else
    LIMIT=$1
fi


if [ ! -d logs ]; then
    mkdir logs
fi
#source ../../setup.bash
./CLEAR_LOGS
./CLEAR
xrun -f cmd_line_comp_elab.f

for i in "${arr[@]}"
do
    for ((j=1; j<= LIMIT; j++))
    do
        xrun -f sim_cmd_line.f +UVM_TESTNAME=$i -covtest "$i"_"$j" -svseed random
        mv xrun.log logs/"$i"_"$j".log
    done
done
./CLEAR
