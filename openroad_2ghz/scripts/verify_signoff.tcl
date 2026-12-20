set here [file dirname [file normalize [info script]]]
if {[info exists ::env(ASAP7_PDK)]} { set P $::env(ASAP7_PDK) } else { set P /home/sandeep/src/OpenROAD/test/asap7 }
# DB_DIR: delivered database (default ../openroad_2ghz_db); LIB_DIR: unpacked liberty files
if {[info exists ::env(DB_DIR)]} { set R $::env(DB_DIR) } else { set R $here/.. }
if {[info exists ::env(LIB_DIR)]} { set L $::env(LIB_DIR) } else { set L $here/../../openroad_2ghz/work/lib }
suppress_message STA 1212
read_lef $P/asap7_tech_1x_201209.lef
read_lef $P/asap7sc7p5t_28_L_1x_220121a.lef
read_lef $P/asap7sc7p5t_28_R_1x_220121a.lef
read_lef $P/asap7sc7p5t_28_SL_1x_220121a.lef
foreach l [lsort [glob $L/*.lib]] { read_liberty $l }
read_db $R/picorv32_routed.odb
if {[file exists $R/picorv32.sdc]} {
    read_sdc $R/picorv32.sdc
} else {
    read_sdc $here/picorv32.sdc
}
set_propagated_clock [all_clocks]
read_spef $R/picorv32_routed.spef

puts "=== STANDALONE SIGNOFF CHECKS ==="
check_placement -verbose
check_antennas
check_setup -verbose
puts "=== WORST SLACK & TNS ==="
report_worst_slack -max
report_worst_slack -min
report_tns -max
report_tns -min
puts "=== DRV VIOLATORS (max_slew / max_cap / max_fanout) ==="
report_check_types -max_slew -max_capacitance -max_fanout -violators
puts "=== TOP 5 SETUP PATHS (FULL CLOCK EXPANDED) ==="
report_checks -path_delay max -group_path_count 2 -fields {slew capacitance input_pins fanout} -format full_clock_expanded
puts "=== TOP 10 SETUP SUMMARY ==="
report_checks -path_delay max -group_path_count 10 -format summary
puts "=== TOP 10 HOLD SUMMARY ==="
report_checks -path_delay min -group_path_count 10 -format summary
puts "=== CLOCK SKEW & POWER & AREA ==="
report_clock_skew -setup
report_clock_skew -hold
report_power
report_design_area
exit
