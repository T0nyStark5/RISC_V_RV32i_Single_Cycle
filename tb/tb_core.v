`timescale 1ns / 1ps

// Self-checking testbench for the whole core (Verilog-2001).
//
// It runs six programs one after another. For each one it:
//   1. loads the program's .hex file into the instruction memory,
//   2. resets the core and clears the registers and data memory,
//   3. lets it run, then checks registers, data memory and the final PC
//      against values worked out by hand (see the comments in programs/*.s).
//
// While a program runs, three checks happen every clock cycle:
//   - x0 is always zero
//   - the PC is word aligned
//   - no illegal (unsupported) instruction is executed
//
// !!! Set DIR below to the folder holding the .hex files.
// !!! Use forward slashes and end with "/", for example "C:/riscv_v/programs/".
module tb_core;

  parameter DIR = "C:/FPGA_Lab/RISC_V/RISCV_32_i_Processor_Core/RISCV_32_i_Processor_Core.srcs/";

  localparam IMEM_WORDS = 256;   // must match the ADDR_BITS of imem.v and dmem.v (2**8)
  localparam DMEM_WORDS = 256;
  localparam RUN_CYCLES = 300;   // far more than any program needs; each one parks in a loop

  reg         clk;
  reg         rst;
  reg         monitor;           // per-cycle checks on/off
  reg         reported;          // report each per-cycle problem once per program
  wire [31:0] pc_out;
  wire        illegal;

  integer        errors;
  integer        checks;
  integer        monitor_cycles;
  integer        programs_run;
  integer        programs_passed;
  integer        errors_at_start;
  integer        i;
  reg [8*16-1:0] cur_name;

  core #(.IMEM_FILE({DIR, "first.hex"})) dut (
    .clk    (clk),
    .rst    (rst),
    .pc_out (pc_out),
    .illegal(illegal)
  );

  initial clk = 1'b0;
  always #5 clk = ~clk;

  // ---------------------------------------------------------------- per-cycle checks
  always @(negedge clk) begin
    if (monitor) begin
      monitor_cycles = monitor_cycles + 1;
      if (dut.u_regfile.regs[0] !== 32'b0 && !reported) begin
        errors = errors + 1; reported = 1'b1;
        $display("  FAIL [%0s]: x0 is not zero (%h) at pc=%h", cur_name, dut.u_regfile.regs[0], pc_out);
      end
      if (pc_out[1:0] !== 2'b00 && !reported) begin
        errors = errors + 1; reported = 1'b1;
        $display("  FAIL [%0s]: PC not word aligned: %h", cur_name, pc_out);
      end
      if (illegal !== 1'b0 && !reported) begin
        errors = errors + 1; reported = 1'b1;
        $display("  FAIL [%0s]: illegal instruction at pc=%h", cur_name, pc_out);
      end
    end
  end

  // ---------------------------------------------------------------- check helpers
  task check_reg;
    input integer idx;
    input [31:0]  expected;
    begin
      checks = checks + 1;
      if (dut.u_regfile.regs[idx] !== expected) begin
        errors = errors + 1;
        $display("  FAIL [%0s]: x%0d = %h, expected %h", cur_name, idx, dut.u_regfile.regs[idx], expected);
      end
    end
  endtask

  task check_mem;                // idx is a word index (byte address / 4)
    input integer idx;
    input [31:0]  expected;
    begin
      checks = checks + 1;
      if (dut.u_dmem.mem[idx] !== expected) begin
        errors = errors + 1;
        $display("  FAIL [%0s]: mem word %0d = %h, expected %h", cur_name, idx, dut.u_dmem.mem[idx], expected);
      end
    end
  endtask

  task check_pc;
    input [31:0] expected;
    begin
      checks = checks + 1;
      if (pc_out !== expected) begin
        errors = errors + 1;
        $display("  FAIL [%0s]: final pc = %h, expected %h (program did not reach its end loop)",
                 cur_name, pc_out, expected);
      end
    end
  endtask

  // ---------------------------------------------------------------- program runner
  task run_program;
    input [8*16-1:0]  name;
    input [8*256-1:0] path;
    begin
      cur_name        = name;
      errors_at_start = errors;
      programs_run    = programs_run + 1;
      monitor         = 1'b0;
      reported        = 1'b0;
      rst             = 1'b1;

      // Load the program into the instruction memory
      for (i = 0; i < IMEM_WORDS; i = i + 1) dut.u_imem.mem[i] = 32'b0;
      $readmemh(path, dut.u_imem.mem);
      if (dut.u_imem.mem[0] === 32'b0) begin
        $display("FAIL: program not loaded: %0s", path);
        $display("      Check DIR at the top of tb_core.v (forward slashes, ending with /).");
        $display("tb_core: FAIL (cannot load %0s.hex)", name);
        $finish;
      end

      // Hold reset for two clock edges, then wipe state and release reset together
      repeat (2) @(posedge clk);
      @(negedge clk);
      for (i = 0; i < DMEM_WORDS; i = i + 1) dut.u_dmem.mem[i] = 32'b0;
      for (i = 0; i < 32; i = i + 1)         dut.u_regfile.regs[i] = 32'b0;
      rst     = 1'b0;
      monitor = 1'b1;

      repeat (RUN_CYCLES) @(posedge clk);
      @(negedge clk);
      monitor = 1'b0;
    end
  endtask

  task finish_program;
    begin
      if (errors == errors_at_start) begin
        programs_passed = programs_passed + 1;
        $display("PASS: %0s", cur_name);
      end else begin
        $display("FAIL: %0s", cur_name);
      end
    end
  endtask

  // ---------------------------------------------------------------- the tests
  initial begin
    errors = 0; checks = 0; monitor_cycles = 0;
    programs_run = 0; programs_passed = 0;
    monitor = 1'b0; reported = 1'b0; rst = 1'b1;
    #1;

    // ---- first: x3 = 5 + 7 ----
    run_program("first", {DIR, "first.hex"});
    check_reg(1, 32'd5);
    check_reg(2, 32'd7);
    check_reg(3, 32'd12);
    check_pc(32'h0000000C);
    finish_program;

    // ---- arith: ALU ops, shifts, LUI, AUIPC, write to x0 ----
    run_program("arith", {DIR, "arith.hex"});
    check_reg(0,  32'h00000000);
    check_reg(1,  32'hABCDE000);
    check_reg(2,  32'h00001004);
    check_reg(3,  32'hFFFFFFF0);
    check_reg(4,  32'hFFFFFFFC);
    check_reg(5,  32'h0000000F);
    check_reg(6,  32'h000000F0);
    check_reg(7,  32'h00000001);
    check_reg(8,  32'h00000000);
    check_reg(9,  32'hFFFFFFF1);
    check_reg(12, 32'h00000000);
    check_reg(13, 32'hFFFFFFFF);
    check_reg(14, 32'h000000F0);
    check_reg(15, 32'h000000FF);
    check_reg(16, 32'hFFFFFFFF);
    check_reg(17, 32'h00078000);
    check_reg(18, 32'h0001FFFF);
    check_reg(19, 32'h00000001);
    check_reg(20, 32'h00000001);
    check_pc(32'h0000004C);
    finish_program;

    // ---- fib: loop, backward branch, stores ----
    run_program("fib", {DIR, "fib.hex"});
    check_reg(1, 32'd55);
    check_reg(2, 32'd89);
    check_reg(3, 32'd10);
    check_reg(5, 32'd40);
    check_reg(6, 32'd89);
    check_mem(0, 32'd0);
    check_mem(1, 32'd1);
    check_mem(2, 32'd1);
    check_mem(3, 32'd2);
    check_mem(4, 32'd3);
    check_mem(5, 32'd5);
    check_mem(6, 32'd8);
    check_mem(7, 32'd13);
    check_mem(8, 32'd21);
    check_mem(9, 32'd34);
    check_mem(10, 32'd0);      // nothing written past the end
    check_pc(32'h00000030);
    finish_program;

    // ---- array_sum: store, load, array sum, memory copy ----
    run_program("array_sum", {DIR, "array_sum.hex"});
    check_reg(10, 32'd31);
    check_reg(11, 32'd32);
    check_reg(12, 32'd32);
    check_reg(13, 32'd6);
    check_mem(0, 32'd3);   check_mem(16, 32'd3);
    check_mem(1, 32'd1);   check_mem(17, 32'd1);
    check_mem(2, 32'd4);   check_mem(18, 32'd4);
    check_mem(3, 32'd1);   check_mem(19, 32'd1);
    check_mem(4, 32'd5);   check_mem(20, 32'd5);
    check_mem(5, 32'd9);   check_mem(21, 32'd9);
    check_mem(6, 32'd2);   check_mem(22, 32'd2);
    check_mem(7, 32'd6);   check_mem(23, 32'd6);
    check_mem(8, 32'd0);       // the gap between the array and its copy is untouched
    check_mem(15, 32'd0);
    check_mem(24, 32'd0);
    check_pc(32'h00000070);
    finish_program;

    // ---- branches: all six types, taken and not taken ----
    run_program("branches", {DIR, "branches.hex"});
    check_reg(1,  32'hFFFFFFFF);
    check_reg(2,  32'd1);
    check_reg(10, 32'd25);     // 1 + 8 + 16
    check_reg(3,  32'd7);
    check_reg(4,  32'd7);
    check_reg(11, 32'd50);     // 2 + 16 + 32
    check_reg(5,  32'd3);
    check_reg(6,  32'd3);
    check_pc(32'h00000088);
    finish_program;

    // ---- call_return: JAL / JALR ----
    run_program("call_return", {DIR, "call_return.hex"});
    check_reg(10, 32'd30);
    check_reg(1,  32'h00000018);
    check_reg(20, 32'h00000008);
    check_reg(21, 32'h00000010);
    check_pc(32'h0000002C);
    finish_program;

    // ---- summary ----
    if (errors == 0 && programs_passed == programs_run)
      $display("tb_core: PASS (%0d programs, %0d checks, %0d monitored cycles)",
               programs_run, checks, monitor_cycles);
    else
      $display("tb_core: FAIL (%0d of %0d programs passed, %0d errors)",
               programs_passed, programs_run, errors);
    $finish;
  end

endmodule