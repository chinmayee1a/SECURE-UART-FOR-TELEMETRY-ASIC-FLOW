# Independent reload of the filled database. Use the extracted SPEF only.
set_thread_count 2
read_liberty NangateOpenCellLibrary_typical.lib
read_db physical/filled.odb
read_sdc telemetry_opensta.sdc
set_propagated_clock [all_clocks]
read_spef physical/routed.spef
report_parasitic_annotation -report_unannotated > physical/annotation.rpt
report_clock_skew -setup -digits 4 > physical/skew_setup.rpt
report_clock_skew -hold -digits 4 > physical/skew_hold.rpt
report_worst_slack -max -digits 4
report_worst_slack -min -digits 4
report_tns -max -digits 4
report_tns -min -digits 4
report_checks -path_delay max -group_path_count 5 -digits 4 -format full_clock_expanded > physical/reload_setup.rpt
report_checks -path_delay min -group_path_count 5 -digits 4 -format full_clock_expanded > physical/reload_hold.rpt
# Distinguish the critical internal path from the I/O timing budget.
set regs [all_registers -clock [get_clocks core_clk]]
puts "Clocked registers [llength $regs]"
foreach delay {max min} {
  report_checks -from [all_registers -output_pins] -to [all_registers -data_pins] -path_delay $delay -group_path_count 3 -digits 4 -format full_clock_expanded > physical/register_${delay}.rpt
}
check_setup -verbose
check_placement -verbose
check_power_grid -net VDD
check_power_grid -net VSS
puts "AUDIT COMPLETE"
