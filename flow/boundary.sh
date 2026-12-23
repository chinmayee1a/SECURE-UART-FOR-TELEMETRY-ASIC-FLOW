#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p build reports
python3 dv/vectors.py
verilator --binary --timing --assert --unroll-count 1 --top-module tb_boundary \
  -CFLAGS "-std=c++20" -j 2 --Mdir build/ports \
  rtl/telemetry_100mhz.sv dv/tb_boundary.sv >build/ports-build.log 2>&1
build/ports/Vtb_boundary | tee reports/ports_boundary.log
grep -q 'BOUNDARY PASS' reports/ports_boundary.log
