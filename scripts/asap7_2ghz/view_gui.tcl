# Open the routed 2.0 GHz design in the OpenROAD GUI.
# Run from the repo root:
#   /home/sandeep/src/install/OpenROAD/bin/openroad -gui scripts/asap7_2ghz/view_gui.tcl
set P /home/sandeep/src/OpenROAD/test/asap7
set R asap7_2ghz
read_lef $P/asap7_tech_1x_201209.lef
read_lef $P/asap7sc7p5t_28_L_1x_220121a.lef
read_lef $P/asap7sc7p5t_28_R_1x_220121a.lef
read_lef $P/asap7sc7p5t_28_SL_1x_220121a.lef
foreach l [lsort [glob $R/lib/*.lib]] { read_liberty $l }
read_db $R/picorv32_routed.odb
read_sdc $R/picorv32.sdc
source $P/setRC.tcl
set_propagated_clock [all_clocks]
read_spef $R/picorv32_routed.spef
