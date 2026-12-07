`timescale 1ns/1ps
module tb;
  reg clk = 0, rst = 1;
  reg [7:0] din = 8'h5a;
  wire [7:0] led;
  always #5 clk = ~clk;
  top dut (.clk_in(clk), .rst(rst), .din(din), .led(led));
  initial begin
    #200 rst = 0;
    #20000 $display("TB_DONE led=%h cnt=%0d", led, dut.cnt);
    $finish;
  end
endmodule
