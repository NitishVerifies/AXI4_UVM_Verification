# =============================================================================
# Project   : AXI4-Lite UVM Verification
# File      : Makefile
# Author    : Nitish
# Description:
#   Universal Makefile for AXI4-Lite UVM Verification.
#   Supports three simulators:
#     • Siemens Questa / ModelSim  (SIM=questa  – default)
#     • Synopsys VCS               (SIM=vcs)
#     • Cadence Xcelium            (SIM=xcelium)
#
#   Usage examples:
#     make sim                              # Run default test (write test)
#     make sim TEST=axi4_stress_test        # Run stress test
#     make sim SIM=vcs TEST=axi4_rw_test    # Run RW test with VCS
#     make all_tests                        # Run all 7 tests sequentially
#     make clean                            # Remove generated files
# =============================================================================

# --------------------------------------------------------------------------
# Configurable variables (override from command line)
# --------------------------------------------------------------------------
SIM       ?= questa
TEST      ?= axi4_write_test
SEED      ?= 1
UVM_VER   ?= 1800.2
TOP       ?= axi4_tb_top
VERBOSITY ?= UVM_MEDIUM

# --------------------------------------------------------------------------
# Directory layout
# --------------------------------------------------------------------------
RTL_DIR   := ../rtl
TB_DIR    := ../tb
SIM_DIR   := .

# --------------------------------------------------------------------------
# Source file lists
# --------------------------------------------------------------------------
RTL_FILES := $(RTL_DIR)/axi4_slave_ram.sv

TB_FILES  := $(TB_DIR)/axi4_interface.sv   \
             $(TB_DIR)/axi4_pkg.sv          \
             $(TB_DIR)/axi4_tb_top.sv

# --------------------------------------------------------------------------
# Questa / ModelSim targets
# --------------------------------------------------------------------------
ifeq ($(SIM),questa)
  COMP_CMD  = vlog -sv -uvm -work work \
              +incdir+$(TB_DIR)         \
              $(RTL_FILES)              \
              $(TB_FILES)

  SIM_CMD   = vsim -c $(TOP) \
              -sv_lib $${UVM_HOME}/linux_x86_64/uvm_dpi \
              +UVM_TESTNAME=$(TEST)    \
              +UVM_VERBOSITY=$(VERBOSITY) \
              -sv_seed $(SEED)         \
              -do "run -all; coverage save -onexit cov_$(TEST).ucdb; quit -f"

  COV_CMD   = vcover merge merged.ucdb cov_*.ucdb && \
              vcover report -html merged.ucdb -output cov_report
endif

# --------------------------------------------------------------------------
# Synopsys VCS targets
# --------------------------------------------------------------------------
ifeq ($(SIM),vcs)
  COMP_CMD  = vcs -full64 -sverilog             \
              -ntb_opts uvm-$(UVM_VER)           \
              +incdir+$(TB_DIR)                  \
              -debug_access+all -kdb -lca        \
              $(RTL_FILES) $(TB_FILES)           \
              -l compile_$(TEST).log -o simv

  SIM_CMD   = ./simv                             \
              +UVM_TESTNAME=$(TEST)              \
              +UVM_VERBOSITY=$(VERBOSITY)        \
              +ntb_random_seed=$(SEED)           \
              -cm line+cond+fsm+branch+tgl       \
              -l sim_$(TEST).log

  COV_CMD   = urg -dir simv.vdb -format both -output urgReport
endif

# --------------------------------------------------------------------------
# Cadence Xcelium targets
# --------------------------------------------------------------------------
ifeq ($(SIM),xcelium)
  COMP_CMD  = xrun -sv -uvm                     \
              +incdir+$(TB_DIR)                  \
              -access +rwc -64bit                \
              $(RTL_FILES) $(TB_FILES)           \
              +UVM_TESTNAME=$(TEST)              \
              +UVM_VERBOSITY=$(VERBOSITY)        \
              -seed $(SEED)                      \
              -coverage all                      \
              -covfile coverage.ccf              \
              -l run_$(TEST).log

  SIM_CMD   = @echo "Xcelium: compile and sim done in single xrun command"

  COV_CMD   = imc -load cov_work -exec report_coverage.tcl
endif

# --------------------------------------------------------------------------
# Auto-detect simulator if not set: prefer iverilog when EDA tools absent
# --------------------------------------------------------------------------
ifeq ($(SIM),questa)
  ifeq ($(shell command -v vlog 2>/dev/null),)
    override SIM := iverilog
    $(info [INFO] vlog not found — falling back to SIM=iverilog)
  endif
endif
ifeq ($(SIM),vcs)
  ifeq ($(shell command -v vcs 2>/dev/null),)
    override SIM := iverilog
    $(info [INFO] vcs not found — falling back to SIM=iverilog)
  endif
endif
ifeq ($(SIM),xcelium)
  ifeq ($(shell command -v xrun 2>/dev/null),)
    override SIM := iverilog
    $(info [INFO] xrun not found — falling back to SIM=iverilog)
  endif
endif

# --------------------------------------------------------------------------
# iVerilog / vvp targets
# --------------------------------------------------------------------------
OUT_DIR  := ./out

ifeq ($(SIM),iverilog)
  # Map TEST name -> preprocessor define
  ifeq ($(TEST),axi4_write_test)
    TEST_DEF := -DTEST_axi4_write_test
  else ifeq ($(TEST),axi4_read_test)
    TEST_DEF := -DTEST_axi4_read_test
  else ifeq ($(TEST),axi4_rw_test)
    TEST_DEF := -DTEST_axi4_rw_test
  else ifeq ($(TEST),axi4_stress_test)
    TEST_DEF := -DTEST_axi4_stress_test
  else ifeq ($(TEST),axi4_error_test)
    TEST_DEF := -DTEST_axi4_error_test
  else ifeq ($(TEST),axi4_wr_rd_chk_test)
    TEST_DEF := -DTEST_axi4_wr_rd_chk_test
  else
    TEST_DEF :=
  endif

  VVP_BIN  := $(OUT_DIR)/sim_$(TEST).vvp
  VCD_FILE := $(OUT_DIR)/axi4_tb_top.vcd   # vvp runs from OUT_DIR so VCD lands here

  # Explicit compile order: RTL → pkg → interface → top
  ORDERED_SRCS := $(RTL_DIR)/axi4_slave_ram.sv \
                  $(TB_DIR)/axi4_pkg.sv         \
                  $(TB_DIR)/axi4_interface.sv   \
                  $(TB_DIR)/axi4_tb_top.sv

  COMP_CMD = mkdir -p $(OUT_DIR) && \
             iverilog -g2012 \
               $(TEST_DEF) \
               -I$(TB_DIR) \
               -I$(RTL_DIR) \
               -Wall \
               -o $(VVP_BIN) \
               $(ORDERED_SRCS)

  # cd into OUT_DIR first, then run vvp with just the filename
  SIM_CMD  = cd $(OUT_DIR) && vvp $(notdir $(VVP_BIN))

  COV_CMD  = @echo "[INFO] Coverage not supported with iverilog"
endif

# ==========================================================================
# Targets
# ==========================================================================

.PHONY: help compile sim all_tests clean waves cov

## help – list all available targets
help:
	@echo ""
	@echo "  AXI4-Lite UVM Verification Makefile"
	@echo "  ======================================"
	@echo "  make compile               Compile all sources"
	@echo "  make sim                   Compile + simulate (default test: $(TEST))"
	@echo "  make sim TEST=<name>       Run specific test"
	@echo "  make all_tests             Run all 7 test cases"
	@echo "  make waves                 Open VCD in GTKWave"
	@echo "  make cov                   Generate coverage report"
	@echo "  make clean                 Remove all generated files"
	@echo ""
	@echo "  Available tests:"
	@echo "    axi4_write_test"
	@echo "    axi4_read_test"
	@echo "    axi4_rw_test"
	@echo "    axi4_stress_test"
	@echo "    axi4_error_test"
	@echo "    axi4_wr_rd_chk_test"
	@echo ""
	@echo "  Simulators: questa (default) | vcs | xcelium"
	@echo "  Example: make sim SIM=vcs TEST=axi4_stress_test"
	@echo ""

## compile – compile all RTL + TB sources
compile:
	@echo "[COMPILE] Using simulator: $(SIM)"
	$(COMP_CMD)

## sim – compile and run simulation
sim: compile
	@echo "[SIM] Running test: $(TEST) | seed: $(SEED)"
	$(SIM_CMD)

## all_tests – run all tests sequentially, collect pass/fail summary
all_tests:
	@PASS=0; FAIL=0; \
	for test in axi4_write_test axi4_read_test axi4_rw_test \
	            axi4_stress_test axi4_error_test axi4_wr_rd_chk_test; do \
	    echo ""; \
	    echo "======================================================"; \
	    echo "  RUNNING TEST: $$test"; \
	    echo "======================================================"; \
	    if $(MAKE) --no-print-directory sim TEST=$$test SIM=$(SIM) SEED=$(SEED); then \
	        PASS=$$((PASS+1)); \
	        echo "  [RESULT] $$test — PASSED"; \
	    else \
	        FAIL=$$((FAIL+1)); \
	        echo "  [RESULT] $$test — FAILED"; \
	    fi; \
	done; \
	echo ""; \
	echo "======================================================"; \
	echo "  ALL TESTS DONE:  PASS=$$PASS  FAIL=$$FAIL"; \
	echo "======================================================"

## waves – open VCD in GTKWave
waves:
ifeq ($(SIM),iverilog)
	@if [ -f "$(VCD_FILE)" ]; then \
	    gtkwave $(VCD_FILE) & \
	else \
	    echo "[WAVES] VCD not found: $(VCD_FILE)"; \
	    echo "[WAVES] Run 'make sim TEST=$(TEST)' first."; \
	fi
else
	gtkwave axi4_tb_top.vcd &
endif

## cov – generate coverage report
cov:
	$(COV_CMD)

## clean – remove generated build artefacts
clean:
	@echo "[CLEAN] Removing simulation artefacts..."
	rm -rf work/ csrc/ simv simv.daidir *.vcd *.log *.ucdb urgReport
	rm -rf xcelium.d/ cov_work/ *.diag *.key AN.DB
	rm -rf DVEfiles/ inter.vpd *.vdb novas.* *.fsdb
	rm -rf transcript vsim.wlf $(OUT_DIR)/
	@echo "[CLEAN] Done."

## waves_all – open each test's VCD one by one in GTKWave
waves_all:
ifeq ($(SIM),iverilog)
	@for test in axi4_write_test axi4_read_test axi4_rw_test \
	             axi4_stress_test axi4_error_test axi4_wr_rd_chk_test; do \
	    VCD=$(OUT_DIR)/axi4_tb_top.vcd; \
	    if [ -f "$$VCD" ]; then \
	        echo "[WAVES] Opening $$test waveform..."; \
	        gtkwave $$VCD &\
	    else \
	        echo "[WAVES] VCD missing for $$test — run make all_tests first"; \
	    fi; \
	done
endif
