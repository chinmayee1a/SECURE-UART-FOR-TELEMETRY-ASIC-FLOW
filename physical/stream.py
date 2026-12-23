"""Merge standard cells into the routed DEF using the pinned ORFS stream utility."""
import re
import sys
from pathlib import Path
import klayout.db as db

wd = Path.cwd()
sys.path.insert(0, str(wd))
from def2stream import merge_gds
pdk = wd/'pdk'
phys = wd/'physical'
top = 'secure_uart_telemetry_tx'
lib = 'NangateOpenCellLibrary'
tech = (pdk/'FreePDK45.lyt').read_text()
tech = re.sub(r'<base-path>.*?</base-path>',f'<base-path>{pdk}/</base-path>',tech)
tech = re.sub(r'<lef-files>.*?</lef-files>', '\n'.join(
    f'<lef-files>{pdk}/{lib}.{ext}.lef</lef-files>' for ext in ('tech','macro.mod')),tech)
techfile = pdk/'with_lefs.lyt'
techfile.write_text(tech)
gds = phys/'telemetry.gds'
failures = merge_gds(db, str(techfile), '', str(phys/'filled.def'),top,
                     str(pdk/f'{lib}.gds'),'',str(gds))
if failures:
    raise RuntimeError(f'Stream-out has {failures} missing or orphaned cells')
layout = db.Layout()
layout.read(str(gds))
assert len(layout.top_cells())==1 and layout.top_cell().name == top
assert all(not cell.is_empty() for cell in layout.each_cell())
assert not layout.top_cell().bbox().empty()
# Retain the 0.1 nm GDS precision supplied by the cell library. Verify DEF units.
header = (phys/'filled.def').read_text()[:5000]
scale = int(re.search(r'UNITS DISTANCE MICRONS (\d+)', header).group(1))
x1,y1,x2,y2 = map(int,re.search(r'DIEAREA \( (\d+) (\d+) \) \( (\d+) (\d+) \)', header).groups())
bounds = layout.top_cell().dbbox()
assert abs(bounds.width()-(x2-x1)/scale)<0.01
assert abs(bounds.height()-(y2-y1)/scale)<0.01
print('GDS reread OK' ,top,'cells',layout.cells(),'bbox (um)',layout.top_cell().dbbox())
