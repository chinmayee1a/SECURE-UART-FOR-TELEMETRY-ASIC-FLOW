"""Local comparison of the KLayout antenna polygon and the revised GDS layers."""
from pathlib import Path
import re,xml.etree.ElementTree as ET,sys
import klayout.db as db
before,after,marker=map(Path,sys.argv[1:])
report=ET.parse(marker)
item=report.find('.//items/item')
assert item.findtext('category')=='METAL5_ANTENNA'
values=[n.text for n in item.findall('values/value')]
points=next(t for t in values if t.startswith('polygon:')).split('(',1)[1].split(')')[0]
gate=float(next(t for t in values if '#agate' in t).split()[-1])
limit=float(next(t for t in values if '#max_ratio' in t).split()[-1])
def read(path):
    layout=db.Layout()
    layout.read(str(path))
    assert layout.top_cell().name=='secure_uart_telemetry_tx'
    assert abs(layout.dbu-.0001)<1e-10
    unit=1/layout.dbu
    box=db.DBox(166,112,303,114.5).to_itype(layout.dbu)
    out=[]
    for layer in [19,20,21]:
        region=db.Region(layout.top_cell().begin_shapes_rec_touching(layout.layer(layer,0),box))
        out.append((region & db.Region(box)).merged())
    return out
clock=db.Region(db.Polygon([db.Point(*[round(float(v)*10000) for v in point.split(',')]) for point in points.split(';')]))
m5,via,m6=read(before)
m5e,viae,m6e=read(after)
assert (clock-m5).is_empty()
assert (m5e-m5).is_empty() and ((m5-m5e)-clock).is_empty()
assert (via-viae).is_empty() and (m6-m6e).is_empty()
new5=(m5e & clock).merged()
new6=(m6e-m6).merged()
vias=(viae-via).merged()
assert new5.count()==4 and new6.count()==3 and vias.count()==6
assert (vias-new5).is_empty() and (vias-new6).is_empty()
assert new6.interacting(m6).is_empty()
print('Revised clock input geometry, using the original marker gate area',gate,'um^2')
for label,rgn in [('Original M5',clock),('Revised M5',new5),('Revised M6',new6)]:
    area=rgn.area()/1e8
    ratio=area/gate
    print(f'{label:12s} area {area:8.4f} um^2  area ratio {ratio:.4f}  deck limit {limit:.0f}')
    if label.startswith('Revised'):assert ratio<limit
print('Six added via5 cuts are enclosed by both metals. The three M6 segments do not touch prior M6 geometry.')
