"""Count Verilator instrumentation points, including zero-hit cases and branches."""
import collections, re, shutil
from pathlib import Path
points = collections.defaultdict(list)
witness = {}
rtl = Path('rtl/telemetry_100mhz.sv')
lines = rtl.read_text().splitlines()
for row in Path('build/coverage.dat').read_text().split('\n'):
    if not row.startswith("C '"):
        continue
    body, n = row[3:].rsplit("' ", 1)
    fields=dict(pair.split(chr(2),1) for pair in body.split(chr(1)) if chr(2) in pair)
    if fields.get('f','').endswith(str(rtl)) and fields.get('t') == 'line':
        module=fields['page'].split('/')[-1].split('__')[0]
        points[module].append((int(fields['l']),fields['o'],int(n)))
    if fields.get('t')=='user' and fields['o'].startswith('c_'):
        witness[fields['o']]=int(n)
assert len(points)==5 and len(witness)==6 and min(witness.values()) > 0
total = sum(map(len,points.values()))
hit = sum(n>0 for pts in points.values() for _,_,n in pts)
print('Verilator RTL line instrumentation points, 20-packet run')
for m,pts in sorted(points.items()):
    print(f'{m:<27} {sum(n>0 for _,_,n in pts):3d}/{len(pts)}')
print(f'Total {hit}/{total} ({100*hit/total:.2f}%)')
print('Counts include cases, ifs and implicit branches that may share source lines.')
print('No waivers. This metric excludes the testbench and library sources.')
print('\nZero-hit points')
for m,pts in sorted(points.items()):
    for line,reason,n in sorted(pts):
        if n==0: print(f'line {line:3d} {reason:5s}  {lines[line-1].strip()}')
print('\nCover-property hits in clock samples')
for key,num in sorted(witness.items()):
    print(f'{key:<24} {num}')
print('Witness counts establish exercise. They do not constitute formal proof.')
log=Path('reports/regression.log').read_text()
assert 'ASIC TELEMETRY DV PASS: 20 packets, 1580 bytes, 9/9' in log
assert not re.search(r'Assertion failed|%Error',log)
print('All six assertion witnesses hit. No assertion failures reported.')
shutil.copyfile('build/coverage.dat','reports/coverage.dat')
