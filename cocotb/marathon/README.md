# cocotb/marathon

Python (cocotb) tests for the hand-written VHDL in `vivado/marathon/hdl/`,
run with GHDL. The RTL is not copied: tests read it in place. The xsim
testbenches in `vivado/marathon/sim/` stay as they are.

```
tests/       test_<name>.py, one cocotb test module per RTL block
wrappers/    wrap_<name>.vhd, flat-port wrapper (cocotb cannot reach record ports)
setup.sh     one time: build/venv (cocotb, pytest) + libLLVM shim
run.sh       ./run.sh <name> [wave] | ./run.sh all
sim.mk       internal makefile used by run.sh
clean.sh     wipes build/
build/       generated, gitignored (venv, sim_build, logs, waves)
```

Needs `sudo apt install ghdl-llvm gtkwave` (the `-llvm` variant: cocotb needs VPI).
Waves: `./run.sh tag_fifo wave`, then `gtkwave build/tag_fifo/tag_fifo.ghw`.

New block: add `tests/test_<n>.py` and `wrappers/wrap_<n>.vhd`, then its HDL
file list to `sources()` and `ALL` in `run.sh`.
