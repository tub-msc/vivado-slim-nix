# Flow test: a small design through synthesis, bitstream, IP generation and
# xsim (test/).
{ runCommand, vivado }:
runCommand "vivado-tests" { nativeBuildInputs = [ vivado ]; } ''
  export HOME=$PWD
  cp -r ${./test}/. . && chmod -R u+w .

  vivado -mode batch -source flow.tcl -tclargs xc7a200tsbg484-1 | tee flow.log
  grep -q FLOW_DONE flow.log

  vivado -mode batch -source ip.tcl -tclargs xc7a200tsbg484-1 | tee ip.log
  grep -q IP_DONE ip.log

  bash sim.sh | tee sim.log
  grep -q SIM_DONE sim.log

  touch $out
''
