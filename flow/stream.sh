#!/usr/bin/env bash
set -euo pipefail
repo="$(cd "$(dirname "$0")/.." && pwd)"
cd "$repo/build/flow"
python3 "$repo/physical/stream.py" |& tee physical/stream.log
python3 "$repo/physical/render.py"
python3 klayout_drc.py --deck FreePDK45_drc.py --in-gds physical/telemetry.gds \
   --report-file physical/klayout.lyrdb |& tee physical/klayout.log
