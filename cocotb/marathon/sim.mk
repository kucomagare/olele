# Internal: called by run.sh from build/<test>/ with VHDL_SOURCES, COCOTB_TOPLEVEL,
# COCOTB_TEST_MODULES set.
SIM            ?= ghdl
TOPLEVEL_LANG  := vhdl
COMPILE_ARGS   += --std=93c
SIM_BUILD      := sim_build
include $(shell cocotb-config --makefiles)/Makefile.sim
