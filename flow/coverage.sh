#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p build reports
verilator --binary --timing --assert --coverage-line --coverage-user --unroll-count 1 \
  -CFLAGS "-std=c++20" -j 3 --top-module tb_asic_telemetry -GDUMP_WAVES=0 \
  --Mdir build/cov rtl/telemetry_100mhz.sv dv/tb_asic_telemetry_dv.sv >build/coverage-build.log 2>&1
build/cov/Vtb_asic_telemetry +verilator+coverage+file+build/coverage.dat | tee reports/regression.log
python3 flow/report_coverage.py | tee reports/coverage.rpt
