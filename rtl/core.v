`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 28.12.2026 16:28:09
// Design Name: 
// Module Name: core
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


// Single-cycle RV32I core (Verilog-2001).
// Every instruction does all of this inside one clock cycle:
//   fetch -> decode -> read registers -> ALU -> data memory -> write back -> pick next PC
//
// Supported: ADD/SUB/AND/OR/XOR/SLT/SLTU/SLL/SRL/SRA (register and immediate forms),
//            LW, SW, BEQ/BNE/BLT/BGE/BLTU/BGEU, JAL, JALR, LUI, AUIPC.
// An unsupported instruction sets `illegal` and does nothing (the PC just moves on by 4).
module core #(
  parameter IMEM_FILE = "program.hex"
) (
  input  wire        clk,
  input  wire        rst,        // synchronous, active high: sets PC to 0
  output wire [31:0] pc_out,     // current PC (handy for testbenches)
  output wire        illegal     // current instruction is not supported
);

  // Write-back source codes (must match decoder.v)
  localparam [1:0] WB_ALU = 2'd0;
  localparam [1:0] WB_MEM = 2'd1;
  localparam [1:0] WB_PC4 = 2'd2;
  localparam [1:0] WB_IMM = 2'd3;

  // ------------------------------------------------------------ program counter
  reg  [31:0] pc;
  wire [31:0] pc_plus4 = pc + 32'd4;
  wire [31:0] next_pc;

  always @(posedge clk) begin
    if (rst) pc <= 32'b0;
    else     pc <= next_pc;
  end

  assign pc_out = pc;

  // ------------------------------------------------------------ fetch
  wire [31:0] instr;

  imem #(.INIT_FILE(IMEM_FILE)) u_imem (.addr(pc), .instr(instr));

  // ------------------------------------------------------------ decode
  wire [4:0] rs1 = instr[19:15];
  wire [4:0] rs2 = instr[24:20];
  wire [4:0] rd  = instr[11:7];

  wire       reg_write, alu_src_a, alu_src_b, mem_read, mem_write;  // mem_read unused: dmem always drives rdata
  wire       branch, jump, jalr;
  wire [3:0] alu_op;
  wire [1:0] wb_sel;

  decoder u_dec (
    .opcode   (instr[6:0]),
    .funct3   (instr[14:12]),
    .funct7   (instr[31:25]),
    .reg_write(reg_write),
    .alu_src_a(alu_src_a),
    .alu_src_b(alu_src_b),
    .alu_op   (alu_op),
    .mem_read (mem_read),
    .mem_write(mem_write),
    .wb_sel   (wb_sel),
    .branch   (branch),
    .jump     (jump),
    .jalr     (jalr),
    .illegal  (illegal)
  );

  wire [31:0] imm;
  imm_gen u_imm (.instr(instr), .imm(imm));

  // ------------------------------------------------------------ register file
  wire [31:0] rs1_data, rs2_data;
  reg  [31:0] wb_data;

  regfile u_regfile (
    .clk(clk),
    .we (reg_write),
    .ra1(rs1),
    .ra2(rs2),
    .wa (rd),
    .wd (wb_data),
    .rd1(rs1_data),
    .rd2(rs2_data)
  );

  // ------------------------------------------------------------ execute
  wire [31:0] alu_a = alu_src_a ? pc  : rs1_data;   // AUIPC uses the PC
  wire [31:0] alu_b = alu_src_b ? imm : rs2_data;
  wire [31:0] alu_result;

  ALU u_alu (.a(alu_a), .b(alu_b), .op(alu_op), .result(alu_result));

  // Branch condition: a separate comparator, so the ALU stays free for address arithmetic
  wire br_true;
  branch_cmp u_cmp (.a(rs1_data), .b(rs2_data), .funct3(instr[14:12]), .take(br_true));

  // ------------------------------------------------------------ data memory
  wire [31:0] dmem_rdata;

  dmem u_dmem (
    .clk  (clk),
    .we   (mem_write),
    .addr (alu_result),
    .wdata(rs2_data),
    .rdata(dmem_rdata)
  );

  // ------------------------------------------------------------ write back
  always @(*) begin
    case (wb_sel)
      WB_ALU:  wb_data = alu_result;
      WB_MEM:  wb_data = dmem_rdata;
      WB_PC4:  wb_data = pc_plus4;
      WB_IMM:  wb_data = imm;
      default: wb_data = 32'b0;
    endcase
  end

  // ------------------------------------------------------------ next PC
  wire [31:0] pc_target   = pc + imm;                    // branch and JAL target
  wire [31:0] jalr_target = {alu_result[31:1], 1'b0};    // (rs1 + imm) & ~1
  wire        take_branch = branch & br_true;

  assign next_pc = jalr                   ? jalr_target :
                   (jump | take_branch)   ? pc_target   :
                                            pc_plus4;

endmodule
