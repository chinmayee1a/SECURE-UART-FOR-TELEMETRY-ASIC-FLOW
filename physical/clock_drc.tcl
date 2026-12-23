set_thread_count 3
read_liberty NangateOpenCellLibrary_typical.lib
read_db physical/routed.odb
set_routing_layers -signal metal2-metal10 -clock metal4-metal10
if {![design_is_routed -verbose]} {error "A signal net lacks a route"}
drt::check_drc -output_file physical/route_drc.rpt
puts "FINAL ROUTE DRC COMPLETE"
