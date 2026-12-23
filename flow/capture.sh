#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p build reports
verilator --binary --timing --assert --unroll-count 1 -CFLAGS "-std=c++20" -j 2 \
   --top-module tb_capture --Mdir build/capture rtl/telemetry_100mhz.sv \
   dv/tb_asic_telemetry_dv.sv dv/tb_capture.sv >build/capture-build.log 2>&1
build/capture/Vtb_capture >build/capture.log 2>&1
grep -q 'ASIC TELEMETRY DV PASS: 20 packets' build/capture.log
{
  echo 'sequence,timestamp_ms,sensor_id,centi_c,status,mode,wire_hex'
  sed -n 's/^WIRE //p' build/capture.log
} >reports/wire.csv
python3 host/replay.py | tee reports/replay.log
