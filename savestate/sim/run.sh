#!/bin/sh
# Savestate regression, run by the CI before a release: the generated netlist is saved and
# loaded in Mega Drive and in Master System mode, through the scan chain alone (test) and
# through ss_ctrl and ss_ddr (ctrl). After a load the outputs must match, clock by clock, a
# run that was never stopped. Needs yosys, verilator, z80asm and binutils-m68k-linux-gnu.
set -e
cd "$(dirname "$0")"
sh ../gen_netlist.sh
sh build_rom.sh
sh build_sim.sh lib > build.log 2>&1 || { tail -30 build.log; exit 1; }
R=../../rtl
verilator -Wno-fatal -Wno-lint -Wno-style -Wno-MULTIDRIVEN -Wno-UNOPTFLAT -Wno-COMBDLY -Wno-BLKANDNBLK \
	--x-assign 0 --x-initial 0 -O3 --cc --exe --build -j 2 --top-module tb -CFLAGS -O2 -DSMS \
	-DMD_CORE=md_core_pl -Mdir obj_sms_ss -o sim tb.sv sim_main.cpp $R/ss_ctrl.sv $R/ss_ddr.sv -I$R \
	obj_lib/md_core_pl.sv $PWD/obj_lib/libmd_core_pl.a > build.log 2>&1 || { tail -30 build.log; exit 1; }
for s in ss sms_ss; do
	for t in test ctrl; do
		echo "== $s $t"
		./obj_$s/sim $t 1
	done
done
