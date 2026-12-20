set here [file dirname [file normalize [info script]]]
# Open the routed 2.0 GHz design in the OpenROAD GUI.
# Run from the repo root:
#   /home/sandeep/src/install/OpenROAD/bin/openroad -gui scripts/view_gui.tcl
if {[info exists ::env(ASAP7_PDK)]} { set P $::env(ASAP7_PDK) } else { set P /home/sandeep/src/OpenROAD/test/asap7 }
# DB_DIR: delivered database (default ../openroad_2ghz_db); LIB_DIR: unpacked liberty files
if {[info exists ::env(DB_DIR)]} { set R $::env(DB_DIR) } else { set R $here/.. }
if {[info exists ::env(LIB_DIR)]} { set L $::env(LIB_DIR) } else { set L $here/../../openroad_2ghz/work/lib }
read_lef $P/asap7_tech_1x_201209.lef
read_lef $P/asap7sc7p5t_28_L_1x_220121a.lef
read_lef $P/asap7sc7p5t_28_R_1x_220121a.lef
read_lef $P/asap7sc7p5t_28_SL_1x_220121a.lef
foreach l [lsort [glob $L/*.lib]] { read_liberty $l }
read_db $R/picorv32_routed.odb
read_sdc $R/picorv32.sdc
source $P/setRC.tcl
set_propagated_clock [all_clocks]
read_spef $R/picorv32_routed.spef
