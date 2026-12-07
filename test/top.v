module top (
  input  wire       clk_in,
  input  wire       rst,
  input  wire [7:0] din,
  output reg  [7:0] led
);
  wire clk_fb, clk0, clk;
  MMCME2_BASE #(.CLKIN1_PERIOD(10.0), .CLKFBOUT_MULT_F(10.0), .CLKOUT0_DIVIDE_F(10.0))
    mmcm (.CLKIN1(clk_in), .CLKFBIN(clk_fb), .CLKFBOUT(clk_fb), .CLKOUT0(clk0),
          .RST(rst), .PWRDWN(1'b0), .LOCKED());
  BUFG bufg (.I(clk0), .O(clk));

  reg [31:0] cnt;
  reg [17:0] mem [0:1023];
  reg [17:0] rd;
  reg signed [47:0] acc;
  always @(posedge clk) begin
    cnt <= rst ? 0 : cnt + 1;
    mem[cnt[9:0]] <= {din, cnt[9:0]};
    rd  <= mem[cnt[19:10]];
    acc <= rst ? 0 : acc + $signed(rd) * $signed({din, din, din[1:0]});
    led <= acc[47:40] ^ cnt[31:24];
  end
endmodule
