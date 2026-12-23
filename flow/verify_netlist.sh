#!/usr/bin/env bash
# Pass a flat, supply-implicit netlist and a directory containing its cells.v.
set -euo pipefail
net=$(realpath "$1")
lib=$(realpath "$2")
name=${3:-gates}
cd "$(dirname "$0")/.."
mkdir -p build reports
verilator --binary --timing --assert --top-module tb_boundary \
  -Wno-PINMISSING -Wno-TIMESCALEMOD -Wno-fatal -j 3 \
  --Mdir "build/$name" -CFLAGS "-std=c++20" \
  "$lib/cells.v" "$net" dv/tb_boundary.sv >"build/$name-build.log" 2>&1
"build/$name/Vtb_boundary" | tee "reports/${name}_boundary.log"
grep -q 'BOUNDARY PASS' "reports/${name}_boundary.log"
