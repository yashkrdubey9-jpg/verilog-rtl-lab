[![RTL Lint & Sim](https://github.com/yashkrdubey9-jpg/verilog-rtl-lab/actions/workflows/ci.yml/badge.svg)](https://github.com/yashkrdubey9-jpg/verilog-rtl-lab/actions/workflows/ci.yml)

# verilog-rtl-lab

Curated, lint-clean Verilog RTL modules with self-checking testbenches, Yosys synthesis checks, and automated GitHub Actions CI.

## Repository Structure

```text
verilog-rtl-lab/
├── .github/workflows/ci.yml   # Verilator lint, Icarus sim, and Yosys synthesis CI
├── docs/                      # Architecture notes, register maps, waveform captures
├── rtl/                       # Synthesizable Verilog modules
├── sim/Makefile               # Per-module lint, simulation, synthesis, and clean targets
├── synth/out/                 # Local Yosys stat outputs (gitignored)
└── tb/                        # Self-checking testbenches
```

## Modules & Synthesis

| Module | RTL Source | Testbench | Description | Yosys Cells (proc; opt; stat) | Latches |
| :--- | :--- | :--- | :--- | :---: | :---: |
| axi_lite_reg_file | rtl/axi_lite_reg_file.v | tb/axi_lite_reg_file_tb.v | 32-bit AXI-Lite slave register file with independent AW/W latching, WSTRB byte-lane writes, read-only STATUS, and OKAY responses | 73 | 0 |
| moore_1011 | rtl/moore_1011.v | tb/moore_1011_tb.v | Moore FSM sequence detector for overlapping 1011 bitstreams | 12 | 0 |
| sync_fifo | rtl/sync_fifo.v | tb/sync_fifo_tb.v | Parameterized synchronous FIFO with full/empty flags and overflow/underflow protection | 22 | 0 |

## Usage

make -C sim lint sim
make -C sim synth
make -C sim clean

## Notes & Hygiene

- LF line endings enforced via .gitattributes.
- Build/simulation artifacts (build/, obj_dir/, *.vcd, *.vvp, synth/out/) ignored via .gitignore.
