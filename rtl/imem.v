`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 28.12.2026 16:29:05
// Design Name: 
// Module Name: imem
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

// Instruction memory (read-only ROM): gives the core the instruction at address `addr`.
// The program is loaded from a hex file with one 32-bit word per line (8 hex digits).
// Memory size is 2**ADDR_BITS words (default 256 words = 1 KB).
// Addresses beyond the memory wrap around. Unused words are 0, which the decoder treats as illegal.
module imem #(
  parameter INIT_FILE = "program.hex",
  parameter ADDR_BITS = 8
) (
  input  wire [31:0] addr,    // byte address from the PC
  output wire [31:0] instr
);

  reg [31:0] mem [0:(1 << ADDR_BITS) - 1];
  integer i;

  initial begin
    for (i = 0; i < (1 << ADDR_BITS); i = i + 1) mem[i] = 32'b0;
    $readmemh(INIT_FILE, mem);
  end

  // Instructions are 4 bytes, so drop the two low address bits to get a word index
  assign instr = mem[addr[ADDR_BITS + 1 : 2]];

endmodule
