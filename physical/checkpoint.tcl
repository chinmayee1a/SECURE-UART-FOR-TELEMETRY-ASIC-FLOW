set_thread_count 2
read_liberty NangateOpenCellLibrary_typical.lib
read_db physical/global.odb
read_sdc telemetry_opensta.sdc
source pdk/setRC.tcl
set_propagated_clock [all_clocks]
file mkdir checkpoint
write_def checkpoint/global.def
write_verilog checkpoint/global.v
check_placement -verbose
check_power_grid -net VDD
check_power_grid -net VSS
report_clock_skew -setup -digits 4 > checkpoint/clock_setup.rpt
report_clock_skew -hold -digits 4 > checkpoint/clock_hold.rpt
check_setup -verbose > checkpoint/check_setup.rpt
puts "GLOBAL CHECKPOINT OK"
