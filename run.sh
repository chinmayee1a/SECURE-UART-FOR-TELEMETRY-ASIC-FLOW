#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
source flow/toolchain.sh
stage=${1:-all}
case "$stage" in
  all) for step in dv capture map gates route routed stream report; do bash run.sh "$step"; done ;;
  dv) mkdir -p reports; python3 host/demo.py | tee reports/host.log; bash flow/boundary.sh; bash flow/coverage.sh ;;
  capture) bash flow/capture.sh ;;
  map) bash flow/synth.sh ;;
  gates) bash flow/verify_netlist.sh build/flow/telemetry_mapped.v build/flow gates ;;
  route) bash flow/physical.sh
         if [[ "${FROM_STAGE:-fresh}" != "routed" ]]; then bash flow/clock_eco.sh; fi ;;
  routed) bash flow/verify_netlist.sh build/flow/physical/routed.v build/flow routed ;;
  stream) bash flow/stream.sh ;;
  report) python3 flow/collect.py ;;
  *) echo "Use dv, capture, map, gates, route, routed, stream, report or all"; exit 2 ;;
esac
