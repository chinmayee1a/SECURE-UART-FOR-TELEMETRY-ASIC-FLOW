read_liberty NangateOpenCellLibrary_typical.lib
read_verilog telemetry_mapped.v
link_design secure_uart_telemetry_tx
read_sdc telemetry_opensta.sdc

puts "=== Constraint coverage ==="
check_setup -verbose

report_checks -path_delay max -group_count 5 -digits 4 -format full_clock_expanded > setup.rpt
report_checks -path_delay min -group_count 5 -digits 4 -format full_clock_expanded > hold.rpt
