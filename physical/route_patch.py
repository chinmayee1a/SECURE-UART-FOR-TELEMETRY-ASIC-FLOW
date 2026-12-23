"""Substitute just the routed primary clock net on this particular layout."""
from pathlib import Path
import re,hashlib
p=Path("physical")
original=p/'original.def'
if hashlib.sha256(original.read_bytes()).hexdigest()!='ef942f968a7ad46899c748030a22d78a0385f1ec397f608ecd7dda3cf3f20ebb':
    raise ValueError("This route patch is specific to the supplied DEF.")
raw=original.read_text()
def clock(s):
    match=re.findall(r"^    - clk \( PIN clk \) \( clkbuf_0_clk A \).*?;",s,re.S|re.M)
    if len(match)!=1:raise ValueError("Unexpected clock topology")
    return match[0]
before=clock(raw)
after=clock(Path(__file__).with_name('clock_patch.def').read_text())
assert '333390 227500' in before and '604590 ' in before and '226380' in before and before.count('via5_0')==0
assert after.count('via5_0')==6
(p/'patched.def').write_text(raw.replace(before,after))
print("Original and revised primary clock routes")
print(before,after,sep='\n')
