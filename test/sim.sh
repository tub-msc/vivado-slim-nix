set -e
: "${XILINX_VIVADO:?}"
xvlog tb.v top.v
xvlog "$XILINX_VIVADO/data/verilog/src/glbl.v"
xelab -L unisims_ver -L unimacro_ver -debug typical tb glbl -s tb_sim
xsim tb_sim -R | tee sim.out
grep TB_DONE sim.out
echo SIM_DONE
