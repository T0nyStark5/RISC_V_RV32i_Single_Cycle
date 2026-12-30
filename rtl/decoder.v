`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 28.12.2026 16:17:45
// Design Name: 
// Module Name: decoder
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

// Control decoder: turns opcode / funct3 / funct7 into datapath control signals.
//
// Branch conditions (BEQ, BNE, BLT, ...) are chosen in the datapath from
// instr[14:12] (funct3), so the decoder only says "this is a branch".
//
// An unsupported instruction sets `illegal` and every side-effect signal
// (reg_write, mem_read, mem_write, branch, jump, jalr) is forced to 0.
module decoder (
  input  wire [6:0] opcode,
  input  wire [2:0] funct3,
  input  wire [6:0] funct7,

  output wire       reg_write,   // write result to rd
  output wire       alu_src_a,   // 0: rs1, 1: PC (AUIPC)
  output wire       alu_src_b,   // 0: rs2, 1: immediate
  output wire [3:0] alu_op,
  output wire       mem_read,
  output wire       mem_write,
  output wire [1:0] wb_sel,      // what gets written back to rd
  output wire       branch,      // conditional branch
  output wire       jump,        // JAL or JALR
  output wire       jalr,        // JALR: target = (rs1 + imm) & ~1
  output wire       illegal      // opcode / encoding not supported
);

  // ALU op codes (must match alu.v)
  localparam [3:0] ALU_ADD  = 4'd0;
  localparam [3:0] ALU_SUB  = 4'd1;
  localparam [3:0] ALU_AND  = 4'd2;
  localparam [3:0] ALU_OR   = 4'd3;
  localparam [3:0] ALU_XOR  = 4'd4;
  localparam [3:0] ALU_SLT  = 4'd5;
  localparam [3:0] ALU_SLTU = 4'd6;
  localparam [3:0] ALU_SLL  = 4'd7;
  localparam [3:0] ALU_SRL  = 4'd8;
  localparam [3:0] ALU_SRA  = 4'd9;

  // Write-back source select
  localparam [1:0] WB_ALU = 2'd0;  // ALU result (R-type, I-type ALU, AUIPC)
  localparam [1:0] WB_MEM = 2'd1;  // data memory read (LW)
  localparam [1:0] WB_PC4 = 2'd2;  // PC + 4 (JAL, JALR)
  localparam [1:0] WB_IMM = 2'd3;  // immediate (LUI)

  // Opcodes
  localparam [6:0] OP_LOAD   = 7'b0000011;
  localparam [6:0] OP_IMM    = 7'b0010011;
  localparam [6:0] OP_AUIPC  = 7'b0010111;
  localparam [6:0] OP_STORE  = 7'b0100011;
  localparam [6:0] OP_REG    = 7'b0110011;
  localparam [6:0] OP_LUI    = 7'b0110111;
  localparam [6:0] OP_BRANCH = 7'b1100011;
  localparam [6:0] OP_JALR   = 7'b1100111;
  localparam [6:0] OP_JAL    = 7'b1101111;

  // ALU operation for R-type and I-type ALU instructions.
  // is_reg distinguishes them: only R-type uses funct7[5] to pick SUB;
  // for I-type, funct7[5] only matters for the shifts (SRLI vs SRAI).
  function [3:0] alu_decode;
    input [2:0] f3;
    input       f7_5;     // funct7[5]
    input       is_reg;
    begin
      case (f3)
        3'b000:  alu_decode = (is_reg && f7_5) ? ALU_SUB : ALU_ADD;
        3'b001:  alu_decode = ALU_SLL;
        3'b010:  alu_decode = ALU_SLT;
        3'b011:  alu_decode = ALU_SLTU;
        3'b100:  alu_decode = ALU_XOR;
        3'b101:  alu_decode = f7_5 ? ALU_SRA : ALU_SRL;
        3'b110:  alu_decode = ALU_OR;
        3'b111:  alu_decode = ALU_AND;
        default: alu_decode = ALU_ADD;
      endcase
    end
  endfunction

  // Raw decode, before the illegal-instruction gating
  reg       rw, asa, asb, mr, mw, br, jp, jr, bad;
  reg [3:0] aop;
  reg [1:0] wbs;

  always @(*) begin
    // Safe defaults: do nothing, write nothing
    rw  = 1'b0;
    asa = 1'b0;
    asb = 1'b0;
    aop = ALU_ADD;
    mr  = 1'b0;
    mw  = 1'b0;
    wbs = WB_ALU;
    br  = 1'b0;
    jp  = 1'b0;
    jr  = 1'b0;
    bad = 1'b0;

    case (opcode)
      OP_REG: begin
        rw  = 1'b1;
        aop = alu_decode(funct3, funct7[5], 1'b1);
        // funct7 must be 0000000, or 0100000 for SUB / SRA
        // (anything else, e.g. the M extension, is unsupported)
        if (!(funct7 == 7'b0000000 ||
             (funct7 == 7'b0100000 && (funct3 == 3'b000 || funct3 == 3'b101))))
          bad = 1'b1;
      end

      OP_IMM: begin
        rw  = 1'b1;
        asb = 1'b1;
        aop = alu_decode(funct3, funct7[5], 1'b0);
        // shifts: funct7 must be 0000000 (SLLI, SRLI) or 0100000 (SRAI)
        if ((funct3 == 3'b001 && funct7 != 7'b0000000) ||
            (funct3 == 3'b101 && funct7 != 7'b0000000 && funct7 != 7'b0100000))
          bad = 1'b1;
      end

      OP_LOAD: begin            // address = rs1 + imm
        rw  = 1'b1;
        asb = 1'b1;
        mr  = 1'b1;
        wbs = WB_MEM;
        if (funct3 != 3'b010) bad = 1'b1;   // only LW supported
      end

      OP_STORE: begin           // address = rs1 + imm
        asb = 1'b1;
        mw  = 1'b1;
        if (funct3 != 3'b010) bad = 1'b1;   // only SW supported
      end

      OP_BRANCH: begin          // comparison done in the datapath
        br = 1'b1;
        if (funct3 == 3'b010 || funct3 == 3'b011) bad = 1'b1;
      end

      OP_JAL: begin             // rd = PC+4, PC = PC + imm
        rw  = 1'b1;
        jp  = 1'b1;
        wbs = WB_PC4;
      end

      OP_JALR: begin            // rd = PC+4, PC = (rs1 + imm) & ~1
        rw  = 1'b1;
        asb = 1'b1;
        jp  = 1'b1;
        jr  = 1'b1;
        wbs = WB_PC4;
        if (funct3 != 3'b000) bad = 1'b1;
      end

      OP_LUI: begin             // rd = imm
        rw  = 1'b1;
        wbs = WB_IMM;
      end

      OP_AUIPC: begin           // rd = PC + imm
        rw  = 1'b1;
        asa = 1'b1;
        asb = 1'b1;
      end

      default: bad = 1'b1;
    endcase
  end

  // Outputs: an unsupported instruction has no side effects
  assign alu_src_a = asa;
  assign alu_src_b = asb;
  assign alu_op    = aop;
  assign wb_sel    = wbs;
  assign illegal   = bad;
  assign reg_write = rw & ~bad;
  assign mem_read  = mr & ~bad;
  assign mem_write = mw & ~bad;
  assign branch    = br & ~bad;
  assign jump      = jp & ~bad;
  assign jalr      = jr & ~bad;

endmodule
