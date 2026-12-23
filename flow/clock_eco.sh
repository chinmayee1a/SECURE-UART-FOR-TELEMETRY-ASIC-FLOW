#!/usr/bin/env bash
# Run only on the exact original placement, clock input route and die dimensions.
set -euo pipefail
repo="$(cd "$(dirname "$0")/.." && pwd)"
cd "$repo/build/flow"
d=physical
expected=ef942f968a7ad46899c748030a22d78a0385f1ec397f608ecd7dda3cf3f20ebb
actual=$(sha256sum "$d/routed.def" | cut -d' ' -f1)
if [[ "$actual" != "$expected" ]]; then
    echo "The DEF differs from the recorded route. Keep its geometry and review its own KLayout results."
    exit 0
fi
for ext in def v odb; do cp "$d/routed.$ext" "$d/original.$ext"; done
cp "$d/openroad.log" "$d/original_route.log"
cp "$d/route_drc.rpt" "$d/original_drc.rpt"
python3 "$repo/physical/route_patch.py" >"$d/route_patch.log"
openroad -no_init -exit "$repo/physical/clock_eco.tcl" |& tee "$d/eco.log"
cmp "$d/patched.def" "$d/eco.def"
python3 "$repo/flow/netlist_compare.py" "$d/original.v" "$d/eco.v" | tee "$repo/reports/netlist_comparison.log"
FROM_STAGE=routed bash "$repo/flow/physical.sh"
cmp "$d/patched.def" "$d/routed.def"
cmp "$d/eco.v" "$d/routed.v"
