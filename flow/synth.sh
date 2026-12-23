#!/usr/bin/env bash
set -euo pipefail
repo="$(cd "$(dirname "$0")/.." && pwd)"
mkdir -p "$repo/build/flow" "$repo/reports/prelayout"
cd "$repo/build/flow"
python3 "$repo/flow/fetch.py"
cp "$repo"/flow/{map.ys,models.ys,telemetry_opensta.sdc,sta_run.tcl} .
cp "$repo/rtl/telemetry_100mhz.sv" design.sv
sta="$PWD/opensta/usr/bin/sta"
yowasp-yosys -s map.ys > mapping.log 2>&1
sed -i -E 's/^( +)(input|output|inout|wire) signed /\1\2 /' telemetry_mapped.v
cp telemetry_mapped.v telemetry_before_hold.v
# Write the SDC before the first timing call, including on a fresh runtime.
"$sta" -exit sta_run.tcl > before_sta.log 2>&1
cp setup.rpt before_setup.rpt
cp hold.rpt before_hold.rpt
python3 "$repo/flow/repair_hold.py" "$sta" | tee repair.log
python3 "$repo/flow/check_buffers.py" | tee -a repair.log
"$sta" -exit sta_run.tcl >after_sta.log 2>&1
yowasp-yosys -s models.ys >cells.log 2>&1
cp before_{setup,hold}.rpt setup.rpt hold.rpt {before,after}_sta.log repair.log "$repo/reports/prelayout/"
tail -55 mapping.log > "$repo/reports/prelayout/mapping.rpt"
for f in setup.rpt hold.rpt; do
  grep -m1 'slack (MET)' "$f"
  if grep -q 'VIOLATED' "$f"; then exit 1; fi
done
