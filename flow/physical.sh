#!/usr/bin/env bash
set -euo pipefail
repo="$(cd "$(dirname "$0")/.." && pwd)"
cd "$repo/build/flow"
mkdir -p physical
if [[ "${FROM_STAGE:-fresh}" == "routed" && -f physical/openroad.log ]] && grep -q "Number of violations =" physical/openroad.log; then
    cp physical/openroad.log physical/original_route.log
elif [[ "${FROM_STAGE:-fresh}" != "routed" ]]; then
    rm -f physical/original_route.log
fi
openroad -no_init -exit "$repo/physical/run.tcl" |& tee physical/openroad.log
grep -q 'PHYSICAL RUN COMPLETE' physical/openroad.log
openroad -no_init -exit "$repo/physical/audit.tcl" |& tee physical/audit.log
grep -q 'AUDIT COMPLETE' physical/audit.log
if [[ "${FROM_STAGE:-fresh}" == "routed" ]]; then
    openroad -no_init -exit "$repo/physical/clock_drc.tcl" |& tee physical/eco_drc.log
    grep -q 'FINAL ROUTE DRC COMPLETE' physical/eco_drc.log
fi
