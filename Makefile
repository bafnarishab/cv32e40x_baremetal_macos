# ==============================================================================
# Global Makefile for CV32E40X Verilator Simulation Environment
# ==============================================================================

# Project Directories
SW_DIR  = $(CURDIR)/sw
SIM_DIR = $(CURDIR)/sim

# Relative path layout pointing to the cloned CV32E40X RTL core
export DESIGN_RTL_DIR ?= $(CURDIR)/../cv32e40x/rtl

.PHONY: all sw hw run clean

# Default rule: Compiles software, builds hardware model, and executes
all: sw hw run

# 1. Cross-compile Bare-Metal Firmware Application
sw:
	@echo "== [1/3] Compiling Embedded Software Target =="
	@cd $(SW_DIR) && ./build.sh

# 2. Translate SystemVerilog to C++ via Verilator & Build Executable
hw:
	@echo "== [2/3] Verilating RTL Manifest and Compiling C++ Model =="
	@cd $(SIM_DIR) && verilator --cc --exe --trace \
		-f cv32e40x_core_sim.flist \
		tb.sv memory.sv \
		--top-module tb \
		-Wno-fatal
	@make -C $(SIM_DIR)/obj_dir -f Vtb.mk

# 3. Launch Cycle-Accurate Simulator Loop
run:
	@echo "== [3/3] Executing Co-Simulation Loop =="
	@cd $(SIM_DIR) && ./obj_dir/Vtb

# 4. Flush Build and Simulation Artifacts
clean:
	@echo "== Purging build and simulation artifacts =="
	rm -rf $(SIM_DIR)/obj_dir $(SIM_DIR)/waves.vcd $(SIM_DIR)/program.hex
	rm -f $(SW_DIR)/program.elf $(SW_DIR)/program.bin $(SW_DIR)/program.hex
