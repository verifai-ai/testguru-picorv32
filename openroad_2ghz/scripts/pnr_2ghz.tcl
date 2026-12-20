if {[info exists ::env(ASAP7_PDK)]} { set P $::env(ASAP7_PDK) } else { set P /home/sandeep/src/OpenROAD/test/asap7 }
set R work
suppress_message STA 1212

# 1. Read technology LEFs & ASAP7 FF Liberty libraries
read_lef $P/asap7_tech_1x_201209.lef
read_lef $P/asap7sc7p5t_28_L_1x_220121a.lef
read_lef $P/asap7sc7p5t_28_R_1x_220121a.lef
read_lef $P/asap7sc7p5t_28_SL_1x_220121a.lef
foreach l [lsort [glob $R/lib/*.lib]] {
  read_liberty $l
}

# 2. Read synthesized SLVT netlist & 2.0 GHz (500 ps) SDC
read_verilog $R/picorv32_netlist.v
link_design picorv32
read_sdc scripts/picorv32.sdc
set_dont_use {*x1p*_ASAP7* *xp*_ASAP7* SDF* ICG*}

# 3. Floorplan, tracks, RC model, pin placement, and timing-driven global placement
initialize_floorplan -utilization 45 -aspect_ratio 1 -core_space 2 -site asap7sc7p5t
source $P/asap7.tracks.tcl
source $P/setRC.tcl
place_pins -hor_layers M4 -ver_layers M5
global_placement -density 0.65 -timing_driven -skip_io
place_pins -hor_layers M4 -ver_layers M5
global_placement -density 0.65 -timing_driven

estimate_parasitics -placement
repair_design
repair_timing -setup
detailed_placement
check_placement -verbose

# 4. Power distribution network (PDN)
source $P/asap7.pdn.tcl
pdngen

# 5. Clock Tree Synthesis (SLVT clock buffers)
estimate_parasitics -placement
clock_tree_synthesis -root_buf BUFx4_ASAP7_75t_SL -buf_list {BUFx4_ASAP7_75t_SL BUFx8_ASAP7_75t_SL} -sink_clustering_enable
set_propagated_clock [all_clocks]
detailed_placement
estimate_parasitics -placement

puts "=== POST-CTS (before repair) ==="
report_worst_slack -max
report_worst_slack -min
report_tns -max

repair_timing -setup -hold -setup_margin 8 -hold_margin 8
detailed_placement
estimate_parasitics -placement

puts "=== POST-CTS-REPAIR (before useful clock skew) ==="
report_worst_slack -max
report_worst_slack -min
report_tns -max
report_tns -min

# 6. Useful Clock Skew Optimization
# Delay capture clocks on critical flip-flops that have tight setup slack (< 28 ps)
# and abundant downstream launch setup slack (> 80 ps).
proc apply_useful_skew {slack_thresh ds_min_slack prefix} {
  set paths [find_timing_paths -path_delay max -slack_max $slack_thresh -endpoint_path_count 1 -group_path_count 500]
  set raw_eps {}
  array set seen {}
  foreach p $paths {
    set ep [get_property $p endpoint]
    set ep_name [get_full_name $ep]
    set slk [get_property $p slack]
    if {[info exists seen($ep_name)]} { continue }
    set seen($ep_name) 1
    lappend raw_eps [list $ep_name $slk]
  }

  set targets {}
  foreach item $raw_eps {
    lassign $item ep_name slk
    if {![regexp {^(.+)/D$} $ep_name -> inst_name]} {
      puts "  \[uskew\] Skipping non-FF endpoint $ep_name (slack=$slk)"
      continue
    }
    set clk_pin [get_pins $inst_name/CLK]
    set ds_paths [find_timing_paths -from $clk_pin -path_delay max -group_path_count 1]
    set ds_slk 999.0
    if {[llength $ds_paths] > 0} {
      set ds_slk [get_property [lindex $ds_paths 0] slack]
    }
    set h_paths [find_timing_paths -to [get_pins $inst_name/D] -path_delay min -group_path_count 1]
    set h_slk 999.0
    if {[llength $h_paths] > 0} {
      set h_slk [get_property [lindex $h_paths 0] slack]
    }
    puts [format "  \[uskew\] Candidate %-12s setup=%6.2f ps  hold=%6.2f ps  downstream_setup=%6.2f ps" $inst_name $slk $h_slk $ds_slk]
    if {$ds_slk > $ds_min_slack} {
      lappend targets [list $inst_name $slk $h_slk $ds_slk]
    }
  }

  set block [ord::get_db_block]
  set dbu [$block getDbUnitsPerMicron]
  set idx 0
  foreach item $targets {
    lassign $item inst_name slk h_slk ds_slk
    set db_inst [$block findInst $inst_name]
    lassign [$db_inst getLocation] ix iy
    set ux [expr {double($ix) / $dbu}]
    set uy [expr {double($iy) / $dbu}]
    set clk_pin [get_pins $inst_name/CLK]
    set clk_net [get_nets -of_objects $clk_pin]
    disconnect_pin $clk_net $clk_pin

    if {$slk < 14.0 && $ds_slk > 120.0} {
      # ~24-26 ps capture clock delay (2x BUFx4_ASAP7_75t_SL)
      set b1 "${prefix}_b1_${idx}"
      set b2 "${prefix}_b2_${idx}"
      set n1_obj [make_net "${prefix}_n1_${idx}"]
      set n2_obj [make_net "${prefix}_n2_${idx}"]
      make_instance $b1 BUFx4_ASAP7_75t_SL
      make_instance $b2 BUFx4_ASAP7_75t_SL
      connect_pin $clk_net [get_pins $b1/A]
      connect_pin $n1_obj [get_pins $b1/Y]
      connect_pin $n1_obj [get_pins $b2/A]
      connect_pin $n2_obj [get_pins $b2/Y]
      connect_pin $n2_obj $clk_pin
      place_inst -name $b1 -location [list $ux $uy] -status PLACED
      place_inst -name $b2 -location [list $ux $uy] -status PLACED
    } else {
      # ~12-13 ps capture clock delay (1x BUFx4_ASAP7_75t_SL)
      set b1 "${prefix}_b1_${idx}"
      set n1_obj [make_net "${prefix}_n1_${idx}"]
      make_instance $b1 BUFx4_ASAP7_75t_SL
      connect_pin $clk_net [get_pins $b1/A]
      connect_pin $n1_obj [get_pins $b1/Y]
      connect_pin $n1_obj $clk_pin
      place_inst -name $b1 -location [list $ux $uy] -status PLACED
    }
    incr idx
  }
  puts "  \[uskew\] Inserted useful clock skew buffers on $idx flip-flop endpoints."
  return $idx
}

apply_useful_skew 28.0 80.0 "uskew_cts"
detailed_placement
estimate_parasitics -placement

puts "=== POST-USEFUL-SKEW (before hold repair) ==="
report_worst_slack -max
report_worst_slack -min
report_tns -max
report_tns -min

# Repair any hold violations induced by useful skew while preserving setup margin
repair_timing -hold -setup_margin 12 -hold_margin 10
repair_design
detailed_placement
check_placement -verbose
estimate_parasitics -placement

puts "=== POST-USEFUL-SKEW + HOLD REPAIR ==="
report_worst_slack -max
report_worst_slack -min
report_tns -max
report_tns -min
report_clock_skew -setup
report_clock_skew -hold
write_db $R/picorv32_cts.odb

# 7. Global Routing & Post-GRT Timing Closure
set_routing_layers -signal M2-M6 -clock M2-M6
global_route -guide_file $R/route.guide -congestion_iterations 50 -allow_congestion
estimate_parasitics -global_routing

puts "=== POST-GRT ==="
report_worst_slack -max
report_worst_slack -min
report_tns -max
report_tns -min

repair_timing -setup -hold -setup_margin 8 -hold_margin 8
repair_design
detailed_placement
check_placement -verbose
global_route -start_incremental -congestion_iterations 50 -allow_congestion
global_route -end_incremental -congestion_iterations 50
estimate_parasitics -global_routing

puts "=== POST-GRT-REPAIR ==="
report_worst_slack -max
report_worst_slack -min
report_tns -max
report_tns -min

# 8. Detailed Routing & Antenna Check
detailed_route -output_drc $R/route_drc.rpt -verbose 1
check_antennas
check_placement -verbose

# 9. Live Global-Routing Parasitics STA Check
estimate_parasitics -global_routing
puts "=== FINAL POST-DR STA (Global Routing Parasitics) ==="
report_worst_slack -max
report_worst_slack -min
report_tns -max
report_tns -min
report_check_types -max_slew -max_capacitance -max_fanout -violators
report_checks -path_delay max -group_path_count 10 -format summary
report_checks -path_delay min -group_path_count 10 -format summary

# 10. Write Routed Artifacts + Signoff RCX Extraction & SPEF STA
write_db $R/picorv32_routed.odb
write_def $R/picorv32_routed.def
write_verilog $R/picorv32_routed.v

set_extraction_rules_file $P/rcx_patterns.rules
extract_parasitics
write_spef $R/picorv32_routed.spef
read_spef $R/picorv32_routed.spef

puts "=== FINAL POST-DR SIGNOFF STA (RCX Extracted SPEF) ==="
report_worst_slack -max
report_worst_slack -min
report_tns -max
report_tns -min
report_check_types -max_slew -max_capacitance -max_fanout -violators
report_checks -path_delay max -group_path_count 10 -format summary
report_checks -path_delay min -group_path_count 10 -format summary
report_checks -unconstrained -format summary
report_clock_skew -setup
report_clock_skew -hold
report_design_area
exit
