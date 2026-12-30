`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 27.12.2026 23:44:15
// Design Name: 
// Module Name: regfile
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////

module regfile (
  input  wire        clk,
  input  wire        we,
  input  wire [4:0]  ra1,
  input  wire [4:0]  ra2,
  input  wire [4:0]  wa,
  input  wire [31:0] wd,
  output wire [31:0] rd1,
  output wire [31:0] rd2
);

  reg [31:0] regs [0:31];
  integer i;

  // Simulation-only initialisation so no register reads as X
  initial begin
    for (i = 0; i < 32; i = i + 1) regs[i] = 32'b0;
  end

  always @(posedge clk) begin
    if (we && (wa != 5'd0)) regs[wa] <= wd;
  end

  assign rd1 = (ra1 == 5'd0) ? 32'b0 : regs[ra1];
  assign rd2 = (ra2 == 5'd0) ? 32'b0 : regs[ra2];

endmodule