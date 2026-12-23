set_thread_count 3
read_liberty NangateOpenCellLibrary_typical.lib
read_lef pdk/NangateOpenCellLibrary.tech.lef
read_lef pdk/NangateOpenCellLibrary.macro.mod.lef
read_def physical/patched.def
set blk [ord::get_db_block]
set ck [$blk findNet clk]
if {[llength [$ck getBTerms]]!=1 || [llength [$ck getITerms]]!=1 || [$ck getWire] eq "NULL"} {error "Clock connection changed"}
add_global_connection -net VDD -inst_pattern {.*} -pin_pattern {^VDD$} -power
add_global_connection -net VSS -inst_pattern {.*} -pin_pattern {^VSS$} -ground
global_connect
if {![design_is_routed -verbose]} {error "A signal net lacks a route"}
report_wire_length -net [get_nets clk] -detailed_route -verbose
write_def physical/eco.def
write_db physical/routed.odb
write_verilog physical/eco.v
puts "CLOCK ECO COMPLETE"
