`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 28.12.2026 16:31:38
// Design Name: 
// Module Name: branch_cmp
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

// Branch comparator: decides whether a conditional branch condition is true.
// funct3 (instr[14:12]) selects which comparison to make between rs1 (a) and rs2 (b).
module branch_cmp (
  input  wire [31:0] a,
  input  wire [31:0] b,
  input  wire [2:0]  funct3,
  output reg         take
);

  always @(*) begin
    case (funct3)
      3'b000:  take = (a == b);                    // BEQ
      3'b001:  take = (a != b);                    // BNE
      3'b100:  take = ($signed(a) <  $signed(b));  // BLT  (signed)
      3'b101:  take = ($signed(a) >= $signed(b));  // BGE  (signed)
      3'b110:  take = (a <  b);                    // BLTU (unsigned)
      3'b111:  take = (a >= b);                    // BGEU (unsigned)
      default: take = 1'b0;                        // 010 / 011 are not branches
    endcase
  end

endmodule
