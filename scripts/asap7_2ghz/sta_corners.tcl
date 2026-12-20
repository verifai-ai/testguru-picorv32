# Single-corner STA on the delivered PicoRV32 ASAP7 @2GHz design.
# Usage:  STA_CORNER=FF|SS STA_LIBDIR=<dir> openroad -exit scripts/asap7_2ghz/sta_corners.tcl
# Run from repo root.
#
# We link from the ROUTED VERILOG netlist (not the .odb) so the chosen corner's
# liberty is the one actually bound to the cells. The .odb carries its own
# (FF) liberty binding, which is why reading it returned INF for SS.
#
#  FF : full RVT/LVT/SLVT FF NLDM set (15 libs) -- the original signoff corner.
#  SS : this PDK ships only RVT SS libs (5 libs). The design is ~97% SLVT, so
#       most instances have NO SS timing model -> their paths are unconstrained
#       (INF slack). We measure and report exactly how many.

set P /home/sandeep/src/OpenROAD/test/asap7
set R asap7_2ghz

if {![info exists ::env(STA_CORNER)]} { set ::env(STA_CORNER) UNKNOWN }
if {![info exists ::env(STA_LIBDIR)]} { set ::env(STA_LIBDIR) $P }
set corner $::env(STA_CORNER)
set libdir $::env(STA_LIBDIR)

puts "\n############################################################"
puts "## CORNER: $corner"
puts "## LIBDIR: $libdir"
puts "############################################################"

read_lef $P/asap7_tech_1x_201209.lef
read_lef $P/asap7sc7p5t_28_L_1x_220121a.lef
read_lef $P/asap7sc7p5t_28_R_1x_220121a.lef
read_lef $P/asap7sc7p5t_28_SL_1x_220121a.lef

set libs [lsort [glob -nocomplain $libdir/*.lib*]]
if {[llength $libs] == 0} {
  puts "  ERROR: no liberty files in $libdir"
  exit 1
}
puts "  liberty files ([llength $libs]):"
foreach l $libs { puts "    [file tail $l]" }
foreach l $libs { read_liberty $l }

# Link from the routed netlist so THIS corner's liberty is bound.
read_verilog $R/picorv32_routed.v
link_design picorv32
read_sdc $R/picorv32.sdc
set_propagated_clock [all_clocks]
read_spef $R/picorv32_routed.spef

# How many design instances have a real timing model in this corner?
set insts [get_cells *]
set total [llength $insts]
set unmod 0
foreach c $insts {
  if {[llength [get_property $c liberty_cell]] == 0} { incr unmod }
}
puts "  --- $corner: design cells=$total  without_liberty_model=$unmod ---"

puts "  --- $corner: check_setup ---"
catch {check_setup -verbose} err
puts "  --- $corner: worst slack (setup=max / hold=min) ---"
catch {report_worst_slack -max} e1
catch {report_worst_slack -min} e2
puts "  --- $corner: TNS ---"
catch {report_tns -max} e3
catch {report_tns -min} e4
puts "  --- $corner: clock skew ---"
catch {report_clock_skew -setup} e5
catch {report_clock_skew -hold} e6

puts "## DONE CORNER: $corner"
exit
