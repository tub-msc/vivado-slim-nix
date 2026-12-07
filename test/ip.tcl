# Exercises the IP catalog: clocking wizard + FIFO generator, out-of-context synth
set part [lindex $argv 0]
create_project -in_memory -part $part
set_property target_language Verilog [current_project]
file mkdir ./ip
create_ip -name clk_wiz -vendor xilinx.com -library ip -module_name clk0 -dir ./ip
create_ip -name fifo_generator -vendor xilinx.com -library ip -module_name fifo0 -dir ./ip
generate_target all [get_ips]
synth_ip [get_ips]
puts "IP_DONE"
