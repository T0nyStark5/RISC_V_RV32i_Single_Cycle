`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 28.12.2026 16:14:43
// Design Name: 
// Module Name: imm_gen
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

// Immediate generator: builds the sign-extended 32-bit immediate
// for I, S, B, U and J instruction formats.
module imm_gen (
  input  wire [31:0] instr,
  output reg  [31:0] imm
);

  // Opcodes (instr[6:0])
  localparam [6:0] OP_LOAD   = 7'b0000011;
  localparam [6:0] OP_IMM    = 7'b0010011;
  localparam [6:0] OP_AUIPC  = 7'b0010111;
  localparam [6:0] OP_STORE  = 7'b0100011;
  localparam [6:0] OP_LUI    = 7'b0110111;
  localparam [6:0] OP_BRANCH = 7'b1100011;
  localparam [6:0] OP_JALR   = 7'b1100111;
  localparam [6:0] OP_JAL    = 7'b1101111;

  always @(*) begin
    case (instr[6:0])
      // I-type: imm[11:0] = instr[31:20]
      OP_LOAD, OP_IMM, OP_JALR:
        imm = {{20{instr[31]}}, instr[31:20]};

      // S-type: imm[11:5] = instr[31:25], imm[4:0] = instr[11:7]
      OP_STORE:
        imm = {{20{instr[31]}}, instr[31:25], instr[11:7]};

      // B-type: imm[12|10:5] = instr[31|30:25], imm[4:1|11] = instr[11:8|7], imm[0] = 0
      OP_BRANCH:
        imm = {{19{instr[31]}}, instr[31], instr[7], instr[30:25], instr[11:8], 1'b0};

      // U-type: imm[31:12] = instr[31:12], low 12 bits zero
      OP_LUI, OP_AUIPC:
        imm = {instr[31:12], 12'b0};

      // J-type: imm[20|10:1|11|19:12] = instr[31|30:21|20|19:12], imm[0] = 0
      OP_JAL:
        imm = {{11{instr[31]}}, instr[31], instr[19:12], instr[20], instr[30:21], 1'b0};

      default:
        imm = 32'b0;
    endcase
  end

endmodule