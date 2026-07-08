# CV32E40X Bare-Metal Development Environment (macOS)

A lightweight bare-metal development and simulation environment for the **OpenHW Group CV32E40X** RISC-V processor using **Verilator**.

This repository provides everything required to compile, execute, and benchmark standalone bare-metal C programs on the CV32E40X RTL without requiring commercial EDA tools. The environment includes a custom behavioral memory model, automated software build flow, cycle-accurate simulation, and performance benchmarking support.

---

## Table of Contents

- [Highlights](#highlights)
- [Architecture](#architecture)
- [Repository Structure](#repository-structure)
- [Prerequisites](#prerequisites)
- [Quick Start](#quick-start)
- [Expected Output](#expected-output)
- [Documentation](#documentation)
- [License](#license)




## Highlights

- Bare-metal RISC-V software development
- Cycle-accurate RTL simulation using Verilator
- Automated ELF-to-HEX conversion
- Custom behavioral memory model
- Instruction cycle counting
- Execution time measurement
- Instruction fetch profiling
- Memory-mapped result monitoring
- GTKWave waveform generation
- Tested on macOS (Apple Silicon)



## Architecture

The framework consists of two major components:

- **Software Workspace (`sw/`)** – Builds standalone bare-metal RISC-V applications using a custom linker script and startup code.
- **Simulation Workspace (`sim/`)** – Simulates the CV32E40X processor using Verilator and executes the generated program image through a behavioral memory model.

The complete execution flow is illustrated below.

```text
                    Bare-Metal C Program
                             │
                             ▼
                  RISC-V Cross Compiler
                             │
                             ▼
                       ELF Executable
                             │
                             ▼
                    Binary / HEX Image
                             │
                             ▼
              Behavioral Memory (memory.sv)
                             │
                             ▼
                    CV32E40X Processor
                             │
                             ▼
                  Verilator Simulation
                             │
                             ▼
            Benchmark & Performance Results
```




## Repository Structure

```text
cv32e40x_baremetal_macos/
│
├── Makefile
├── README.md
├── .gitignore
│
├── docs/
│   └── Project documentation
│
├── sim/
│   ├── Makefile
│   ├── cv32e40x_core_sim.flist
│   ├── memory.sv
│   └── tb.sv
│
└── sw/
    ├── build.sh
    ├── linker.ld
    ├── startup.s
    └── main.c
```



### Directory Description

| Directory/File | Description |
|----------------|-------------|
| `docs/` | Project documentation, setup guides, architecture notes, and troubleshooting. |
| `sim/` | RTL simulation environment including the Verilator testbench, behavioral memory model, and RTL file list. |
| `sw/` | Bare-metal software workspace containing the application source, linker script, startup code, and software build script. |
| `Makefile` | Top-level build system that automates software compilation and RTL simulation. |
| `README.md` | Project overview and quick-start guide. |
| `.gitignore` | Excludes generated binaries, waveforms, and temporary files from version control. |



## Prerequisites

This project has been developed and tested on **macOS running on Apple Silicon (M1)**.

Before building the project, install the following software.

| Software | Purpose |
|----------|---------|
| Homebrew | Package manager for macOS |
| Verilator | SystemVerilog simulator |
| RISC-V GNU Toolchain | Cross-compiles bare-metal RISC-V applications |
| GTKWave | Waveform viewer (optional) |
| Git | Version control |

### Install Homebrew

If Homebrew is not already installed:

```bash
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
```

### Install the RISC-V Toolchain

```bash
brew tap xpack-dev-tools/homebrew-tap
brew install --cask riscv-gcc-bin
```

### Install Verilator

```bash
brew install verilator
```

### Install GTKWave (Optional)

```bash
brew install gtkwave
```

### Verify the Installation

```bash
verilator --version
```

```bash
riscv-none-elf-gcc --version
```



## Quick Start

Once the required software has been installed (see **Prerequisites**), the entire build and simulation flow can be executed using a single command.

### Clone the Repository

```bash
git clone https://github.com/<your-username>/cv32e40x_baremetal_macos.git
cd cv32e40x_baremetal_macos
```

### Build and Run

Execute:

```bash
make
```

The top-level Makefile automatically performs the complete build and simulation process.

```text
make
 │
 ├── Build bare-metal software
 │      ├── Compile main.c
 │      ├── Link using linker.ld
 │      ├── Generate program.elf
 │      ├── Generate program.bin
 │      ├── Generate program.hex
 │      └── Copy program.hex to sim/
 │
 ├── Compile the CV32E40X RTL using Verilator
 │
 ├── Build the simulation executable
 │
 └── Execute the simulation
```

No additional commands are required.

### View Waveforms (Optional)

If waveform generation is enabled, the generated VCD file can be viewed using GTKWave.

```bash
gtkwave sim/waves.vcd
```

## Expected Output

After a successful simulation, output similar to the following should be displayed.

```text
================================
BENCHMARK COMPLETE

Instruction cycles  : 162
Execution time      : 1620 ns
Instructions fetched: 141
Result              : 00000037

================================
```

### Output Description

| Field | Description |
|-------|-------------|
| Instruction cycles | Total number of processor cycles required to execute the application. |
| Execution time | Total execution time based on the simulated clock period. |
| Instructions fetched | Number of instructions fetched by the processor during execution. |
| Result | Final value written by the application to the memory-mapped result register (`0x00002000`). |

## Acknowledgements

This project is built around the **OpenHW Group CV32E40X** RISC-V processor core.

Special thanks to:

- OpenHW Group for developing and maintaining the CV32E40X processor.
- Verilator for providing a fast open-source SystemVerilog simulator.
- RISC-V International for the open RISC-V Instruction Set Architecture.

## License

This repository contains a custom bare-metal development and simulation environment for the OpenHW Group CV32E40X processor.

The original CV32E40X RTL is developed by the OpenHW Group and is licensed under the **Solderpad Hardware License Version 2.0**.

Only the custom build scripts, documentation, testbench enhancements, and software examples contained in this repository are original work. Please refer to the upstream CV32E40X repository for licensing details of the processor RTL.
