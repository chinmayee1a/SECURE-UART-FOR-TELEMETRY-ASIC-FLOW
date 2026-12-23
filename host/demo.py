"""Offline demo with the fixed reference frames used by the serial pin monitor."""
from pathlib import Path
import re
from cryptography.exceptions import InvalidTag
from receiver import decode, Reading
root = Path(__file__).resolve().parents[1]
bench = (root/'dv/tb_boundary.sv').read_text()
frames = [bytes.fromhex(t) for t in re.findall(r"FRAME_[12] = 632'h([a-f0-9]+);",bench)]
assert len(frames)==2
keys=[bytes(range(16)),bytes.fromhex('ffeeddccbbaa99887766554433221100')]
expected=[Reading(2,103,11300,-4000,1),Reading(15,104,11400,12500,3)]
for frame, key, target in zip(frames,keys,expected):
    r = decode(frame,key)
    assert r==target and r.sensor_valid
    print(f'PASS sensor={r.sensor_id} sequence={r.sequence} time_ms={r.timestamp_ms} temperature={r.centi_c/100:.2f} C status=0x{r.status:04x}')
try:
    decode(frames[0],keys[1])
except InvalidTag:
    print('PASS wrong host key rejected')
else:
    raise AssertionError('Unexpected delivery')
for invalid in (frames[0][:-1], frames[0][:-2]+bytes(2)):
    try:
        decode(invalid,keys[0])
    except ValueError as e:
        print('PASS rejected frame', e)
    else:
        raise AssertionError('Unexpected delivery')
print('HOST DEMO PASS')
