#!/usr/bin/env bash
set -euo pipefail
repo="$(cd "$(dirname "$0")/.." && pwd)"
cd "$repo/build/flow"
mkdir -p physical checkpoint
python3 "$repo/flow/fetch.py"
cp "$repo"/flow/{telemetry_opensta.sdc,models.ys} .
yowasp-yosys -s models.ys >cells.log 2>&1
openroad -no_init -exit "$repo/physical/checkpoint.tcl" |& tee checkpoint/checkpoint.log
grep -q 'GLOBAL CHECKPOINT OK' checkpoint/checkpoint.log
