# Single-Cycle RV32I Processor Core

A single-cycle implementation of the RISC-V RV32I base integer instruction set in SystemVerilog, verified with a self-checking testbench.

**Status:** In progress. See the [Roadmap](#roadmap) for what is complete.

## Overview

Every instruction completes in one clock cycle: fetch, decode, register read, ALU operation, memory access, write-back and next-PC selection. The goal of this project is to understand the RISC-V datapath and control end to end, and to verify it with automated tests rather than manual waveform inspection.

## Supported Instructions

| Type | Instructions |
|---|---|
| R-type ALU | ADD, SUB, AND, OR, XOR, SLL, SRL, SRA, SLT, SLTU |
| I-type ALU | ADDI, ANDI, ORI, XORI, SLLI, SRLI, SRAI, SLTI, SLTIU |
| Load / Store | LW, SW |
| Branch | BEQ, BNE, BLT, BGE, BLTU, BGEU |
| Jump | JAL, JALR |
| Upper immediate | LUI, AUIPC |

Not supported: CSRs, FENCE, ECALL/EBREAK, byte and halfword loads/stores, the M/F/C extensions, interrupts and exceptions.

## Architecture

```
          +-----+     +----------+     +---------+
  PC ---> | IMEM| --> | Decoder  | --> | Control |
   ^      +-----+     +----------+     +---------+
   |                        |                |
   |                  +-----------+   +------------+
   |                  | Regfile   |-->|    ALU     |--> DMEM --> Write-back
   |                  +-----------+   +------------+        |
   |                        ^                                |
   |                        +--------------------------------+
   +---- next-PC mux (PC+4 / branch target / JAL / JALR)
```

*(Replace with a proper block diagram image once the design is finished.)*

### Modules

| Module | Description |
|---|---|
| `alu.sv` | Arithmetic and logic operations, including signed/unsigned compare and shifts |
| `regfile.sv` | 32 x 32-bit register file, two read ports, one write port, `x0` hardwired to zero |
| `imm_gen.sv` | Immediate generation and sign extension for I, S, B, U and J formats |
| `decoder.sv` | Opcode/funct3/funct7 decode and control signal generation |
| `core.sv` | Top-level datapath connecting all modules |
| `imem.sv` / `dmem.sv` | Behavioral instruction and data memories |

## Verification

A self-checking testbench loads each program, runs it to completion, and compares final register and memory state against expected values. It reports PASS/FAIL for each program and exits with an error on any mismatch.

| Test program | What it checks | Status |
|---|---|---|
| `arith` | ALU operations and immediates | TODO |
| `fib` | Loops, branches, register usage | TODO |
| `array_sum` | Load/store, address generation | TODO |
| `branches` | Every branch type, taken and not taken | TODO |
| `call_return` | JAL / JALR | TODO |

Assertions: `x0` is always zero, `PC[1:0]` is always zero, and no write to `x0` occurs.

## Repository Structure

```
.
├── rtl/          # SystemVerilog design files
├── tb/           # Testbench
├── programs/     # Assembly sources and hex files
├── docs/         # Block diagram and notes
└── README.md
```

## How to Run

```bash
# TODO: fill in once the testbench is working
# Example (Icarus Verilog):
# iverilog -g2012 -o sim rtl/*.sv tb/tb_core.sv
# vvp sim
```

## Roadmap

- [ ] ALU and register file with unit tests
- [ ] Immediate generator and control decoder
- [ ] Top-level datapath, first program running
- [ ] Load/store, branches, JAL/JALR
- [ ] Self-checking testbench and assertions
- [ ] Block diagram and documentation

Possible extensions: 5-stage pipeline with hazard handling, M extension, CSRs and traps, caches.

## Tools

SystemVerilog, RISC-V assembly, and a simulator (update with the one you use: Vivado Simulator / Icarus Verilog / Verilator).

## References

- *The RISC-V Instruction Set Manual, Volume I: Unprivileged ISA*
- Harris & Harris, *Digital Design and Computer Architecture: RISC-V Edition*

## Author

Shudharshan A, IIIT Bangalore
