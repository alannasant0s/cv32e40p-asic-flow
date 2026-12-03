REPO_ROOT  := $(shell git rev-parse --show-toplevel)
TB_DIR     := $(REPO_ROOT)/third_party/cv32e40p/example_tb/core
BHV_DIR    := $(REPO_ROOT)/third_party/cv32e40p/bhv
FLIST_RTL  := $(REPO_ROOT)/tool_data/vcs/flist_rtl.f
SIMV       := $(REPO_ROOT)/tool_data/vcs/simv
WORK_DIR   := $(REPO_ROOT)/tool_data/vcs/csrc
FIRMWARE   ?= $(REPO_ROOT)/verif/sw/hello.hex
DUMP_TCL   := $(REPO_ROOT)/tool_data/vcs/dump.tcl
WAVE_FSDB  := $(REPO_ROOT)/tool_data/vcs/wave.fsdb

SHELL      := /bin/bash
.SHELLFLAGS := -eu -o pipefail -c

VCS_FLAGS := \
    -full64 \
    -sverilog \
    -timescale=1ns/1ps \
    -debug_access+all \
    -kdb \
    -top tb_top

TB_FILES := \
    $(TB_DIR)/include/perturbation_pkg.sv \
    $(TB_DIR)/cv32e40p_random_interrupt_generator.sv \
    $(TB_DIR)/tb_top.sv \
    $(TB_DIR)/cv32e40p_tb_subsystem.sv \
    $(TB_DIR)/dp_ram.sv \
    $(TB_DIR)/mm_ram.sv \
    $(TB_DIR)/amo_shim.sv \
    $(TB_DIR)/riscv_gnt_stall.sv \
    $(TB_DIR)/riscv_rvalid_stall.sv

TB_INCDIRS := \
    +incdir+$(TB_DIR) \
    +incdir+$(BHV_DIR) \
    +incdir+$(BHV_DIR)/include

.PHONY: compile run sim gui wave verdi clean flist

flist:
	$(REPO_ROOT)/scripts/gen_filelist.sh

compile: flist
	vcs $(VCS_FLAGS) \
	    -file $(FLIST_RTL) \
	    $(TB_INCDIRS) \
	    $(TB_FILES) \
	    -o $(SIMV) \
	    2>&1 | tee compile.log
	@echo ""
	@echo "=== Compilação concluída. Executável: $(SIMV) ==="
	@echo "=== Para rodar: make run FIRMWARE=../../verif/sw/hello.hex ==="

run: $(SIMV)
	$(SIMV) \
	    +firmware=$(FIRMWARE) \
	    +verbose \
	    2>&1 | tee run.log

sim: compile run

gui: $(SIMV)
	$(SIMV) \
	    +firmware=$(FIRMWARE) \
	    +verbose \
	    -gui &

wave: $(SIMV)
	$(SIMV) \
	    +firmware=$(FIRMWARE) \
	    +verbose \
	    -ucli -i $(DUMP_TCL) \
	    2>&1 | tee wave.log
	@echo ""
	@echo "=== Forma de onda gerada: $(WAVE_FSDB) ==="
	@echo "=== Para abrir: make verdi ==="

verdi: $(WAVE_FSDB)
	verdi -ssf $(WAVE_FSDB) &

clean:
	rm -rf $(SIMV) $(WORK_DIR) $(FLIST_RTL) \
	       compile.log run.log wave.log *.vcd *.fsdb \
	       ucli.key vc_hdrs.h

$(SIMV): compile

$(WAVE_FSDB): wave
