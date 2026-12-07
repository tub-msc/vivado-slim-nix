set part [lindex $argv 0]
read_verilog top.v
read_xdc top.xdc
synth_design -top top -part $part
opt_design
place_design
route_design
report_utilization -file util.rpt
report_timing_summary -file timing.rpt
set_property SEVERITY {Warning} [get_drc_checks {UCIO-1 NSTD-1}]
write_bitstream -force top.bit
puts "FLOW_DONE $part"
