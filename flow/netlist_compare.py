"""Compare every line, allowing reordered single-line internal wire declarations."""
from pathlib import Path
import hashlib, sys

def canonical(path):
    lines = path.read_bytes().splitlines(keepends=True)
    wire = [line for line in lines if line.lstrip().startswith(b'wire ')]
    assert all(line.count(b';')==1 and line.rstrip().endswith(b';') for line in wire)
    other = [line for line in lines if not line.lstrip().startswith(b'wire ')]
    print(path.name,hashlib.sha256(path.read_bytes()).hexdigest(),len(wire),"wire declarations")
    return sorted(wire),other

a,b=map(Path,sys.argv[1:])
if canonical(a)!=canonical(b):
    raise SystemExit('Connection or interface difference')
print('PASS identical ports, cell instances and connections. Only wire declaration order changed.')
