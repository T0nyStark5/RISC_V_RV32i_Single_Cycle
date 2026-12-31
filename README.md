# Single-Cycle RV32I Processor Core

A single-cycle implementation of the RISC-V RV32I base integer instruction set in Verilog-2001, verified with self-checking testbenches and six assembly programs.

![Datapath block diagram](docs/block_diagram.png)

## Overview

Every instruction completes in one clock cycle: fetch, decode, register read, ALU operation, memory access, write-back and next-PC selection. The goal of this project is to understand the RISC-V datapath and control end to end, and to verify it with automated tests rather than manual waveform inspection.

- Plain Verilog-2001 (`.v`), simulated in Vivado 2022.2 (XSim); also runs under Icarus Verilog.
- Word-aligned loads and stores only, with separate instruction and data memories.
- Unsupported instructions are flagged (`illegal`) and have no side effects.

## Supported Instructions

| Type | Instructions |
|---|---|
| R-type ALU | ADD, SUB, AND, OR, XOR, SLL, SRL, SRA, SLT, SLTU |
| I-type ALU | ADDI, ANDI, ORI, XORI, SLLI, SRLI, SRAI, SLTI, SLTIU |
| Load / Store | LW, SW |
| Branch | BEQ, BNE, BLT, BGE, BLTU, BGEU |
| Jump | JAL, JALR |
| Upper immediate | LUI, AUIPC |

**Not supported:** CSRs, FENCE, ECALL/EBREAK, byte and halfword loads/stores, the M/F/C extensions, interrupts, exceptions and traps (a misaligned jump target is not detected). An unsupported instruction raises `illegal`, writes nothing and the PC moves on by 4.

## How It Works

| Stage | What happens |
|---|---|
| Fetch | The PC addresses the instruction memory. |
| Decode | The decoder turns `opcode`, `funct3` and `funct7` into control signals; the immediate generator builds the I, S, B, U or J immediate. |
| Execute | The ALU computes the result or the memory address. A separate comparator decides branches. |
| Memory | `LW` reads and `SW` writes the data memory. |
| Write-back | A mux picks ALU result, memory data, PC+4 or the immediate and writes it to `rd`. |
| Next PC | PC+4, the branch/JAL target (`PC + imm`), or the JALR target (`(rs1 + imm) & ~1`). |

## Modules

| File | Description |
|---|---|
| `rtl/core.v` | Top level: connects every block and holds the PC |
| `rtl/alu.v` | ADD, SUB, AND, OR, XOR, signed and unsigned compare, SLL, SRL, SRA |
| `rtl/regfile.v` | 32 x 32-bit registers, two read ports, one write port, `x0` hardwired to zero |
| `rtl/imm_gen.v` | Immediate generation and sign extension for I, S, B, U and J formats |
| `rtl/decoder.v` | Opcode / funct3 / funct7 decode, control signals, illegal-instruction detection |
| `rtl/branch_cmp.v` | Branch condition evaluation from `funct3` |
| `rtl/imem.v` | Instruction memory, loaded from a `.hex` file with `$readmemh` |
| `rtl/dmem.v` | Data memory, combinational read and clocked write |

## Verification

Each block has its own self-checking testbench, and `tb_core.v` runs complete programs on the whole core. Instruction encodings in the decoder and immediate tests come from the GNU RISC-V assembler, and expected values are worked out by hand from the specification.

| Testbench | What it checks | Checks |
|---|---|---|
| `tb_alu.v` | Every ALU operation; signed vs unsigned compare, shift by 31, SRA of a negative number, shift-amount masking | 24 |
| `tb_regfile.v` | Read/write, two read ports, `x0` stays zero, no write when `we = 0` | 38 |
| `tb_imm_gen.v` | Assembler-generated vectors for every format, plus 2,500 randomised round trips | 2541 |
| `tb_decoder.v` | Control signals for every supported instruction, and illegal-instruction handling | 49 |
| `tb_branch_cmp.v` | All six branch conditions with signed, unsigned and equal operands | 56 |
| `tb_core.v` | Six full programs (below), final registers, memory and PC | 79 + per-cycle checks |

`tb_core.v` loads each program, resets the core, wipes registers and data memory, runs it, and compares results with hand-computed values. Every clock cycle it also checks that `x0` is zero, the PC is word aligned and no illegal instruction executes.

| Program | What it exercises | Result checked |
|---|---|---|
| `first` | Smoke test: `addi`, `addi`, `add` | `x3 = 12` |
| `arith` | ALU ops, shifts, LUI, AUIPC, a write to `x0` | 17 registers |
| `fib` | Loop with a backward branch, stores | `fib(10) = 55`, `mem[0..9]` |
| `array_sum` | Stores, loads, array sum, memory copy | sum = 31, both arrays |
| `branches` | All six branches taken and not taken, backward loop | `x10 = 25`, `x11 = 50` |
| `call_return` | JAL, JALR, return addresses, JALR bit-0 clearing | `x10 = 30` |

To check that the tests can actually fail, I injected bugs into the design (for example JALR keeping bit 0, a wrong branch target, BLT treated as unsigned, a store ignoring its write enable) and confirmed the testbenches reported them.

## Repository Structure

```
.
├── rtl/        # design files
├── tb/         # testbenches
├── programs/   # test programs: assembly (.s) and machine code (.hex)
├── docs/       # block diagram
└── README.md
```

## How to Run

### Vivado (XSim)

1. Add everything in `rtl/` as **Design Sources** and everything in `tb/` as **Simulation Sources**.
2. Open `tb/tb_core.v` and set `DIR` near the top to the full path of the `programs/` folder, using forward slashes and ending with `/`, for example:
   ```verilog
   parameter DIR = "C:/path/to/riscv-rv32i-single-cycle/programs/";
   ```
3. Set `tb_core` as the simulation top and run **Simulation -> Run All** (or `run -all` in the Tcl console).
4. Expected output ends with:
   ```
   tb_core: PASS (6 programs, 79 checks, 1800 monitored cycles)
   ```

To run a block-level test instead, make that testbench (for example `tb_alu`) the simulation top.

### Icarus Verilog

From the repository root:

```bash
# Full core, all six programs
iverilog -g2001 -Ptb_core.DIR=\"programs/\" -o sim_core rtl/*.v tb/tb_core.v
vvp sim_core

# Unit tests
iverilog -g2001 -o sim_alu       rtl/alu.v       tb/tb_alu.v       && vvp sim_alu
iverilog -g2001 -o sim_regfile   rtl/regfile.v   tb/tb_regfile.v   && vvp sim_regfile
iverilog -g2001 -o sim_imm_gen   rtl/imm_gen.v   tb/tb_imm_gen.v   && vvp sim_imm_gen
iverilog -g2001 -o sim_decoder   rtl/decoder.v   tb/tb_decoder.v   && vvp sim_decoder
iverilog -g2001 -o sim_branch    rtl/branch_cmp.v tb/tb_branch_cmp.v && vvp sim_branch
```

"Not enough words in the file" warnings from `$readmemh` are harmless: the programs are shorter than the 256-word memory.

## Writing Your Own Program

1. Write `myprog.s` in `programs/` and assemble it with [RARS](https://github.com/TheThirdOne/rars) or the RISC-V GNU toolchain.
2. Export machine code as one 8-digit hex word per line (in RARS: *File -> Dump Memory*, `.text` segment, *Hexadecimal Text*) and save it as `myprog.hex`.
3. Add a `run_program(...)` call and checks to `tb_core.v`. End the program with `done: jal x0, done` so the PC parks at a known address.

## Limitations and Future Work

- Single-cycle: the clock period is set by the slowest path (the load), which is why real cores are pipelined.
- No synthesis or timing results yet.
- No CSRs, traps or byte/halfword memory access.
- Possible extensions: 5-stage pipeline with forwarding and hazard handling, M extension, CSRs and traps, caches, an AXI bus interface.

## Tools

Verilog-2001, RISC-V assembly, Vivado 2022.2 simulator, Icarus Verilog.

## References

- *The RISC-V Instruction Set Manual, Volume I: Unprivileged ISA*
- Harris & Harris, *Digital Design and Computer Architecture: RISC-V Edition*

## Author

Shudharshan A, IIIT Bangalore
