`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 27.12.2026 21:39:15
// Design Name: 
// Module Name: tb_ALU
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

module tb_alu;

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

  reg  [31:0] a, b;
  reg  [3:0]  op;
  wire [31:0] result;
  integer     errors;
  integer     tests;

  ALU dut (.a(a), .b(b), .op(op), .result(result));

  task check;
    input [3:0]       t_op;
    input [31:0]      t_a;
    input [31:0]      t_b;
    input [31:0]      expected;
    input [8*32-1:0]  name;
    begin
      a = t_a; b = t_b; op = t_op;
      #1;
      tests = tests + 1;
      if (result !== expected) begin
        errors = errors + 1;
        $display("FAIL: %0s  a=%h b=%h  got=%h expected=%h", name, t_a, t_b, result, expected);
      end
    end
  endtask

  initial begin
    errors = 0;
    tests  = 0;

    // ADD / SUB, including wraparound
    check(ALU_ADD, 32'd5,         32'd7,         32'd12,        "add basic");
    check(ALU_ADD, 32'hFFFFFFFF,  32'd1,         32'd0,         "add wraparound");
    check(ALU_ADD, 32'h7FFFFFFF,  32'd1,         32'h80000000,  "add signed overflow");
    check(ALU_SUB, 32'd7,         32'd5,         32'd2,         "sub basic");
    check(ALU_SUB, 32'd0,         32'd1,         32'hFFFFFFFF,  "sub underflow");

    // Logic
    check(ALU_AND, 32'hF0F0F0F0,  32'hFF00FF00,  32'hF000F000,  "and");
    check(ALU_OR,  32'hF0F0F0F0,  32'h0F0F0F0F,  32'hFFFFFFFF,  "or");
    check(ALU_XOR, 32'hAAAAAAAA,  32'hFFFFFFFF,  32'h55555555,  "xor");

    // SLT (signed) vs SLTU (unsigned) with negative numbers
    check(ALU_SLT,  32'hFFFFFFFF, 32'd1,         32'd1,         "slt  -1 < 1");
    check(ALU_SLT,  32'd1,        32'hFFFFFFFF,  32'd0,         "slt  1 < -1");
    check(ALU_SLTU, 32'hFFFFFFFF, 32'd1,         32'd0,         "sltu 0xFFFFFFFF < 1");
    check(ALU_SLTU, 32'd1,        32'hFFFFFFFF,  32'd1,         "sltu 1 < 0xFFFFFFFF");
    check(ALU_SLT,  32'h80000000, 32'h7FFFFFFF,  32'd1,         "slt  INT_MIN < INT_MAX");
    check(ALU_SLT,  32'd9,        32'd9,         32'd0,         "slt  equal");
    check(ALU_SLTU, 32'd9,        32'd9,         32'd0,         "sltu equal");

    // Shifts
    check(ALU_SLL, 32'd1,         32'd31,        32'h80000000,  "sll by 31");
    check(ALU_SLL, 32'd1,         32'd0,         32'd1,         "sll by 0");
    check(ALU_SRL, 32'h80000000,  32'd31,        32'd1,         "srl by 31");
    check(ALU_SRA, 32'h80000000,  32'd31,        32'hFFFFFFFF,  "sra negative by 31");
    check(ALU_SRA, 32'hF0000000,  32'd4,         32'hFF000000,  "sra negative by 4");
    check(ALU_SRA, 32'h7FFFFFFF,  32'd4,         32'h07FFFFFF,  "sra positive by 4");
    check(ALU_SRL, 32'hF0000000,  32'd4,         32'h0F000000,  "srl negative by 4 (zero fill)");
    // Only b[4:0] is used as the shift amount
    check(ALU_SLL, 32'd1,         32'd32,        32'd1,         "sll amount 32 -> 0");
    check(ALU_SLL, 32'd1,         32'h00000021,  32'd2,         "sll amount 33 -> 1");

    if (errors == 0) $display("tb_alu: PASS (%0d checks)", tests);
    else             $display("tb_alu: FAIL (%0d of %0d checks failed)", errors, tests);
    $finish;
  end

endmodule

