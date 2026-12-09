#!/usr/bin/env bash
# One-time: creates build/venv with cocotb + pytest and the libLLVM shim that
# Ubuntu's ghdl-llvm needs. Needs: sudo apt install ghdl-llvm gtkwave
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BUILD_DIR="$SCRIPT_DIR/build"
mkdir -p "$BUILD_DIR/ghdl-shim"
[ -d "$BUILD_DIR/venv" ] || python3 -m venv "$BUILD_DIR/venv"
"$BUILD_DIR/venv/bin/pip" install -q cocotb pytest
# ghdl-llvm looks for libLLVM-18.so.18.1; Ubuntu ships libLLVM.so.18.1.
ln -sf /usr/lib/x86_64-linux-gnu/libLLVM.so.18.1 "$BUILD_DIR/ghdl-shim/libLLVM-18.so.18.1"
ghdl --version | head -1
"$BUILD_DIR/venv/bin/cocotb-config" --version
