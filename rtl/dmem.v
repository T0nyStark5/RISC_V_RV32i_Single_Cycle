`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 28.12.2026 16:30:09
// Design Name: 
// Module Name: dmem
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

// Data memory (RAM) for LW / SW. Word accesses only.
// Read is combinational; write happens on the rising clock edge when `we` is 1.
// Memory size is 2**ADDR_BITS words (default 256 words = 1 KB). Addresses wrap around.
module dmem #(
  parameter ADDR_BITS = 8
) (
  input  wire        clk,
  input  wire        we,
  input  wire [31:0] addr,    // byte address from the ALU (rs1 + imm)
  input  wire [31:0] wdata,
  output wire [31:0] rdata
);

  reg [31:0] mem [0:(1 << ADDR_BITS) - 1];
  integer i;

  // Simulation-only initialisation so reads of unwritten words return 0, not X
  initial begin
    for (i = 0; i < (1 << ADDR_BITS); i = i + 1) mem[i] = 32'b0;
  end

  always @(posedge clk) begin
    if (we) mem[addr[ADDR_BITS + 1 : 2]] <= wdata;
  end

  assign rdata = mem[addr[ADDR_BITS + 1 : 2]];

endmodule
