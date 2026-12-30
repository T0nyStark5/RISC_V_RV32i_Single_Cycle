`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 27.12.2026 23:44:29
// Design Name: 
// Module Name: tb_regfile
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

module tb_regfile;

  reg         clk;
  reg         we;
  reg  [4:0]  ra1, ra2, wa;
  reg  [31:0] wd;
  wire [31:0] rd1, rd2;
  integer     errors;
  integer     tests;
  integer     i;

  regfile dut (.clk(clk), .we(we), .ra1(ra1), .ra2(ra2),
               .wa(wa), .wd(wd), .rd1(rd1), .rd2(rd2));

  initial clk = 1'b0;
  always #5 clk = ~clk;

  // Drive inputs on the falling edge so the rising edge sees stable values
  task write_reg;
    input [4:0]  addr;
    input [31:0] data;
    input        en;
    begin
      @(negedge clk);
      we = en; wa = addr; wd = data;
      @(negedge clk);
      we = 1'b0;
    end
  endtask

  task expect_read;
    input [4:0]      addr1;
    input [31:0]     exp1;
    input [4:0]      addr2;
    input [31:0]     exp2;
    input [8*32-1:0] name;
    begin
      ra1 = addr1; ra2 = addr2;
      #1;
      tests = tests + 1;
      if (rd1 !== exp1 || rd2 !== exp2) begin
        errors = errors + 1;
        $display("FAIL: %0s  ra1=%0d rd1=%h (exp %h)  ra2=%0d rd2=%h (exp %h)",
                 name, addr1, rd1, exp1, addr2, rd2, exp2);
      end
    end
  endtask

  initial begin
    errors = 0;
    tests  = 0;
    we = 1'b0; ra1 = 5'd0; ra2 = 5'd0; wa = 5'd0; wd = 32'd0;
    @(negedge clk);

    // Basic write and read back
    write_reg(5'd5, 32'hDEADBEEF, 1'b1);
    expect_read(5'd5, 32'hDEADBEEF, 5'd0, 32'h0, "write/read x5");

    // Two read ports at the same time, different registers
    write_reg(5'd10, 32'h12345678, 1'b1);
    expect_read(5'd5, 32'hDEADBEEF, 5'd10, 32'h12345678, "dual read x5/x10");

    // Both ports reading the same register
    expect_read(5'd10, 32'h12345678, 5'd10, 32'h12345678, "dual read same reg");

    // Write to x0 must be ignored
    write_reg(5'd0, 32'hFFFFFFFF, 1'b1);
    expect_read(5'd0, 32'h0, 5'd0, 32'h0, "x0 stays zero after write");

    // we = 0 must not write
    write_reg(5'd7, 32'hCAFEBABE, 1'b0);
    expect_read(5'd7, 32'h0, 5'd7, 32'h0, "no write when we=0");

    // Highest register
    write_reg(5'd31, 32'hA5A5A5A5, 1'b1);
    expect_read(5'd31, 32'hA5A5A5A5, 5'd5, 32'hDEADBEEF, "write/read x31");

    // Overwrite an existing value
    write_reg(5'd5, 32'h00000001, 1'b1);
    expect_read(5'd5, 32'h1, 5'd10, 32'h12345678, "overwrite x5");

    // Every register x1..x31 holds its own value
    for (i = 1; i < 32; i = i + 1) write_reg(i, 32'h1000 + i, 1'b1);
    for (i = 1; i < 32; i = i + 1) expect_read(i, 32'h1000 + i, 5'd0, 32'h0, "sweep x1..x31");

    if (errors == 0) $display("tb_regfile: PASS (%0d checks)", tests);
    else             $display("tb_regfile: FAIL (%0d of %0d checks failed)", errors, tests);
    $finish;
  end

endmodule