`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 28.12.2026 16:33:12
// Design Name: 
// Module Name: tb_branch_cmp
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

// Self-checking testbench for branch_cmp (Verilog-2001).
module tb_branch_cmp;

  reg  [31:0] a, b;
  reg  [2:0]  funct3;
  wire        take;
  integer     errors;
  integer     tests;

  branch_cmp dut (.a(a), .b(b), .funct3(funct3), .take(take));

  task check;
    input [2:0]      f3;
    input [31:0]     t_a;
    input [31:0]     t_b;
    input            expected;
    input [8*16-1:0] name;
    begin
      funct3 = f3; a = t_a; b = t_b;
      #1;
      tests = tests + 1;
      if (take !== expected) begin
        errors = errors + 1;
        $display("FAIL: %0s funct3=%b a=%h b=%h  got=%b expected=%b", name, f3, t_a, t_b, take, expected);
      end
    end
  endtask

  // Check all six branch types for one pair of operands.
  // Order of expected values: BEQ BNE BLT BGE BLTU BGEU
  task check6;
    input [31:0] t_a;
    input [31:0] t_b;
    input e_beq, e_bne, e_blt, e_bge, e_bltu, e_bgeu;
    begin
      check(3'b000, t_a, t_b, e_beq,  "BEQ");
      check(3'b001, t_a, t_b, e_bne,  "BNE");
      check(3'b100, t_a, t_b, e_blt,  "BLT");
      check(3'b101, t_a, t_b, e_bge,  "BGE");
      check(3'b110, t_a, t_b, e_bltu, "BLTU");
      check(3'b111, t_a, t_b, e_bgeu, "BGEU");
    end
  endtask

  initial begin
    errors = 0;
    tests  = 0;

    //          a            b            BEQ BNE BLT BGE BLTU BGEU
    check6(32'd5,        32'd5,        1, 0, 0, 1, 0, 1);   // equal
    check6(32'd0,        32'd0,        1, 0, 0, 1, 0, 1);   // both zero
    check6(32'd3,        32'd5,        0, 1, 1, 0, 1, 0);   // a < b
    check6(32'd5,        32'd3,        0, 1, 0, 1, 0, 1);   // a > b
    check6(32'hFFFFFFFF, 32'd1,        0, 1, 1, 0, 0, 1);   // -1 vs 1: signed less, unsigned greater
    check6(32'd1,        32'hFFFFFFFF, 0, 1, 0, 1, 1, 0);   // 1 vs -1: signed greater, unsigned less
    check6(32'h80000000, 32'h7FFFFFFF, 0, 1, 1, 0, 0, 1);   // INT_MIN vs INT_MAX
    check6(32'h7FFFFFFF, 32'h80000000, 0, 1, 0, 1, 1, 0);   // INT_MAX vs INT_MIN
    check6(32'hFFFFFFFE, 32'hFFFFFFFF, 0, 1, 1, 0, 1, 0);   // -2 vs -1 (same sign)

    // funct3 = 010 and 011 are not branch conditions: never taken
    check(3'b010, 32'd5, 32'd5, 1'b0, "funct3=010");
    check(3'b011, 32'd5, 32'd5, 1'b0, "funct3=011");

    if (errors == 0) $display("tb_branch_cmp: PASS (%0d checks)", tests);
    else             $display("tb_branch_cmp: FAIL (%0d of %0d checks failed)", errors, tests);
    $finish;
  end

endmodule