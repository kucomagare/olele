#!/usr/bin/env bash
# Runs one cocotb test (or all) against the RTL in vivado/marathon/hdl.
#   ./run.sh tag_fifo            ./run.sh all            ./run.sh tag_fifo wave
# Output (sim_build_*, results.xml, waves) goes to ./build/ (gitignored).
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BUILD_DIR="$SCRIPT_DIR/build"
HDL="$(cd "$SCRIPT_DIR/../../vivado/marathon/hdl" && pwd)"
[ -x "$BUILD_DIR/venv/bin/cocotb-config" ] || { echo "run ./setup.sh first"; exit 1; }

# test name -> HDL files it needs (packages first)
sources() {
  case "$1" in
    tag_fifo) echo "$HDL/axil_pkg.vhd $HDL/dsp_pkg.vhd $HDL/tag_fifo.vhd" ;;
    *) echo "unknown test '$1' (add it to run.sh)" >&2; return 1 ;;
  esac
}
ALL="tag_fifo"

run_one() {
  local name="$1" wave="${2:-}" dir="$BUILD_DIR/$1"
  mkdir -p "$dir"; cd "$dir"
  export PATH="$BUILD_DIR/venv/bin:$PATH"
  export LD_LIBRARY_PATH="$BUILD_DIR/ghdl-shim:${LD_LIBRARY_PATH:-}"
  export PYTHONPATH="$SCRIPT_DIR/tests"
  [ -n "$wave" ] && export SIM_ARGS="--wave=$name.ghw"
  make -f "$SCRIPT_DIR/sim.mk" \
    VHDL_SOURCES="$(sources "$name") $SCRIPT_DIR/wrappers/wrap_$name.vhd" \
    COCOTB_TOPLEVEL="wrap_$name" COCOTB_TEST_MODULES="test_$name" 2>&1 | tee run.log \
    | grep -E "PASS|FAIL|Error|error|assert" || true
  grep -q "FAIL=0" run.log && grep -q "PASS=[1-9]" run.log
}

if [ "${1:-all}" = all ]; then
  rc=0; for t in $ALL; do echo "== $t"; run_one "$t" || rc=1; done; exit $rc
else
  run_one "$1" "${2:-}"
fi
