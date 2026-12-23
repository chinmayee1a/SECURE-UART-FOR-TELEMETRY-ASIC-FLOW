"""Collect versioned deliverables. Missing checks or negative slack are never a pass."""
from pathlib import Path
from annotation_check import check as check_annotation
import re, json, shutil, xml.etree.ElementTree as ET
root=Path(__file__).resolve().parents[1]
work=root/'build'/'flow'
phy=work/'physical'
reports=root/'reports'
out=root/'artifacts'
for d in [out,reports/'prelayout',reports/'physical']: d.mkdir(exist_ok=True,parents=True)
def copy(p,d):
    if not p.is_file(): raise RuntimeError(f'Missing {p}')
    shutil.copyfile(p,d/p.name)
def slack(p):
    matches=re.findall(r'([-+]?\d+\.\d+)\s+slack \((MET|VIOLATED)\)',p.read_text())
    if not matches: raise RuntimeError('No timed paths in '+str(p))
    return min(float(v) for v,_ in matches)
def report(stage):
    folder = work if stage=='prelayout' else phy
    prefix = '' if stage=='prelayout' else stage+'_'
    return {k+'_ns':slack(folder/(prefix+k+'.rpt')) for k in ('setup','hold')}
for f in ['before_setup.rpt','before_hold.rpt','setup.rpt','hold.rpt','before_sta.log','after_sta.log','repair.log']:
    copy(work/f,reports/'prelayout')
(reports/'prelayout'/'mapping.rpt').write_text('\n'.join((work/'mapping.log').read_text().splitlines()[-55:])+'\n')
for f in ['telemetry_mapped.v','telemetry_before_hold.v']:
    copy(work/f,out)
for f in ['routed.v','routed.spef','filled.def','telemetry.gds','layout.png']:
    copy(phy/f,out)
annotated=check_annotation(phy)
for f in list(phy.glob('*.rpt'))+list(phy.glob('*.log'))+[phy/'klayout.lyrdb']:
    if f.name != 'maze.log': copy(f,reports/'physical')
stages={s:report(s) for s in ['prelayout','placed','cts','repaired','global','extracted','reload']}
drc=ET.parse(phy/'klayout.lyrdb')
violations=len(drc.findall('.//items/item'))
print('KLayout report items',violations)
checks={'annotation':annotated}
for sim in ['ports','gates','routed']:
    path=reports/(sim+'_boundary.log')
    checks[sim]=path.exists() and 'BOUNDARY PASS accepted=4 aborted=2 completed=2 stalled_cycles=686119 bytes=158' in path.read_text()
checks['host']='HOST DEMO PASS' in (reports/'host.log').read_text()
checks['capture']='WIRE REPLAY PASS 20 authenticated raw packets' in (reports/'replay.log').read_text()
checks['regression']='ASIC TELEMETRY DV PASS: 20 packets, 1580 bytes, 9/9' in (reports/'regression.log').read_text()
checks['coverage']='All six assertion witnesses hit' in (reports/'coverage.rpt').read_text()
checks['integrity']='Connectivity preserved through' in (work/'repair.log').read_text()
route_log=(phy/'openroad.log').read_text()
if 'Number of violations =' not in route_log and (phy/'original_route.log').is_file():
    route_log=(phy/'original_route.log').read_text()
counts=re.findall(r'Number of violations = (\d+)',route_log)
markers=phy/'route_drc.rpt'
final_drc=phy/'eco_drc.log'
if final_drc.is_file():
    run_drc=final_drc.read_text()
    checks['routing']='FINAL ROUTE DRC COMPLETE' in run_drc and markers.is_file() and not markers.read_text().strip()
else:
    checks['routing']=bool(counts) and int(counts[-1])==0 and markers.exists() and not markers.read_text().strip() and 'PHYSICAL RUN COMPLETE' in route_log
deck_count=re.search(r'Total violations:\s*(\d+)', (phy/'klayout.log').read_text())
checks['klayout']=bool(deck_count) and violations==0 and int(deck_count[1])==0
audit=(phy/'audit.log').read_text()
checks['power_rails']=all(m in audit for m in ['AUDIT COMPLETE','All shapes on net VDD are connected','All shapes on net VSS are connected'])
checks['register_paths']=min(slack(phy/('register_'+k+'.rpt')) for k in ['max','min'])>=0
checks['stream']='GDS reread OK' in (phy/'stream.log').read_text()
checks['timing_agreement']=all(abs(stages['reload'][k]-stages['extracted'][k])<=0.001 for k in stages['reload'])
checks['limits']='VIOLATED' not in (phy/'limits.rpt').read_text()
checks['setup_review']=not (phy/'check_setup.rpt').read_text().strip()
checks['timing']=min(stages[s][k] for s in ['prelayout','extracted','reload'] for k in ['setup_ns','hold_ns'])>=0
summary=dict(slack=stages,tests=checks,klayout_items=violations,router_violations=0 if checks['routing'] else None)
(reports/'results.json').write_text(json.dumps(summary,indent=2)+'\n')
print(json.dumps(summary,indent=2))
if not all(checks.values()): raise SystemExit('Review the failed or incomplete checks listed above.')
