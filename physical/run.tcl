# Run from a working directory containing pdk/, the Liberty, the mapped netlist
# before the illustrative hold repair, and telemetry_opensta.sdc.
set top secure_uart_telemetry_tx
set site FreePDK45_38x28_10R_NP_162NW_34O
set pd physical
file mkdir $pd
set_thread_count 8
read_liberty NangateOpenCellLibrary_typical.lib
proc timing_snapshot {stage} {
  puts "=== TIMING $stage ==="
  report_worst_slack -max -digits 4
  report_worst_slack -min -digits 4
  report_tns -max -digits 4
  report_tns -min -digits 4
  report_design_area
  report_checks -path_delay max -group_path_count 5 -digits 4 -format full_clock_expanded > physical/${stage}_setup.rpt
  report_checks -path_delay min -group_path_count 5 -digits 4 -format full_clock_expanded > physical/${stage}_hold.rpt
}
proc connect_power {} {
  add_global_connection -net VDD -inst_pattern {.*} -pin_pattern {^VDD$} -power
  add_global_connection -net VSS -inst_pattern {.*} -pin_pattern {^VSS$} -ground
  global_connect
}
set restart fresh
if {[info exists ::env(FROM_STAGE)]} {set restart $::env(FROM_STAGE)}
if {$restart eq "fresh"} {
  read_lef pdk/NangateOpenCellLibrary.tech.lef
  read_lef pdk/NangateOpenCellLibrary.macro.mod.lef
  read_verilog telemetry_before_hold.v
  link_design $top
  read_sdc telemetry_opensta.sdc
  initialize_floorplan -utilization 32 -aspect_ratio 1 -core_space 5 -site $site
  source pdk/make_tracks.tcl
  source pdk/setRC.tcl
  set_routing_layers -signal metal2-metal10 -clock metal4-metal10
  place_pins -hor_layers metal5 -ver_layers metal6
  connect_power
  source pdk/grid_strategy-M1-M4-M7.tcl
  pdngen
  write_db $pd/floorplan.odb
} else {
  read_db $pd/${restart}.odb
  read_sdc telemetry_opensta.sdc
  source pdk/setRC.tcl
  set_routing_layers -signal metal2-metal10 -clock metal4-metal10
}
if {$restart in {fresh floorplan}} {
  global_placement -density 0.5
  estimate_parasitics -placement
  repair_design -slew_margin 10 -cap_margin 10
  detailed_placement
  estimate_parasitics -placement
  check_placement -verbose
  timing_snapshot placed
  write_db $pd/placed.odb
}
if {$restart in {fresh floorplan placed}} {
  clock_tree_synthesis -root_buf CLKBUF_X3 -buf_list {CLKBUF_X1 CLKBUF_X2 CLKBUF_X3} -sink_clustering_enable
  detailed_placement
  set_propagated_clock [all_clocks]
  estimate_parasitics -placement
  timing_snapshot cts
  write_db $pd/cts.odb
}
set_propagated_clock [all_clocks]
if {$restart in {fresh floorplan placed cts}} {
  estimate_parasitics -placement
  repair_timing -setup -setup_margin 0.15
  repair_timing -hold -hold_margin 0.060 -max_buffer_percent 80
  detailed_placement
  check_placement -verbose
  estimate_parasitics -placement
  timing_snapshot repaired
  global_connect
  write_db $pd/repaired.odb
}
if {$restart in {fresh floorplan placed cts repaired}} {
  # The flattened Verilog reader creates empty one_/zero_ supply placeholders.
  # Only drop these names if no pin or port is attached. Preserve VDD and VSS.
  set block [ord::get_db_block]
  foreach name {one_ zero_} {
    set n [$block findNet $name]
    if {$n ne "NULL"} {
      if {[$n isSpecial] || [llength [$n getITerms]] || [llength [$n getBTerms]]} {
        error "Unexpected connected constant net $name. Inspect tie cells."
      }
      puts "Removing unconnected constant placeholder $name"
      odb::dbNet_destroy $n
    }
  }
  set_global_routing_layer_adjustment metal2-metal10 0.20
  global_route -guide_file $pd/route.guide -congestion_iterations 30 -verbose
  estimate_parasitics -global_routing
  timing_snapshot global
  write_db $pd/global.odb
}
if {$restart ne "routed"} {
  detailed_route -output_drc $pd/route_drc.rpt -output_maze $pd/maze.log -verbose 1
  write_db $pd/routed.odb
}
write_verilog $pd/routed.v
write_def $pd/routed.def
define_process_corner -ext_model_index 0 X
extract_parasitics -ext_model_file pdk/rcx_patterns.rules
write_spef $pd/routed.spef
read_spef $pd/routed.spef
timing_snapshot extracted
report_check_types -max_slew -max_capacitance -max_fanout -violators > $pd/limits.rpt
report_clock_skew > $pd/clock_skew.rpt
check_setup -verbose > $pd/check_setup.rpt
check_antennas -report_file $pd/antenna.rpt
report_power > $pd/power_vectorless.rpt
filler_placement {FILLCELL_X32 FILLCELL_X16 FILLCELL_X8 FILLCELL_X4 FILLCELL_X2 FILLCELL_X1}
global_connect
check_placement -verbose
write_def $pd/filled.def
write_db $pd/filled.odb
puts "PHYSICAL RUN COMPLETE"
