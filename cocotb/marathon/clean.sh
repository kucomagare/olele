#!/usr/bin/env bash
# Wipes ./build/ (venv included; re-run ./setup.sh afterwards).
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# empty build/ but keep the folder itself, so a shell sitting inside it is not stranded
mkdir -p "$SCRIPT_DIR/build"
find "$SCRIPT_DIR/build" -mindepth 1 -not -name .gitkeep -delete
touch "$SCRIPT_DIR/build/.gitkeep"
find "$SCRIPT_DIR" -name __pycache__ -prune -exec rm -rf {} +
echo "cocotb/marathon/build/ wiped clean."
