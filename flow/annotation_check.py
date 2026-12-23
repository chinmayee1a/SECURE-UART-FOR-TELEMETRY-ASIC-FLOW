"""Check extracted net names and classify every unannotated output against DEF."""
from pathlib import Path
import re
def check(folder):
    info=(folder/'annotation.rpt').read_text()
    missing={tuple(row.split('/')) for row in info.split() if '/' in row}
    assert len(missing)==int(re.search(r'Found (\d+) unannotated drivers',info)[1])
    assert 'Found 0 partially unannotated drivers' in info
    def normalize(name): return name.replace('\\','')
    net_section=(folder/'filled.def').read_text().split('\nNETS ',1)[1].split('\nEND NETS')[0]
    expected_count=int(net_section.split(None,1)[0])
    full,stub,single=set(),set(),set()
    for item in re.split(r'\n\s*- ',net_section)[1:]:
        name=normalize(item.split(None,1)[0])
        pins=re.findall(r'\(\s*(\S+)\s+(\S+)\s*\)',item.split('+',1)[0])
        if len(pins)>1:
            assert '+ ROUTED' in item and not missing.intersection(pins), name
            full.add(name)
        else:
            assert len(pins)==1 and pins[0] in missing,(name,pins)
            stub.add(name)
            single.add(pins[0])
    assert len(stub)+len(full)==expected_count
    raw=(folder/'routed.spef').read_text()
    names={i:normalize(n) for i,n in re.findall(r'^\*(\d+) (\S+)',raw,re.M)}
    records=re.findall(r'^\*D_NET \*(\d+)',raw,re.M)
    extracted={names[i] for i in records}
    assert len(records)==len(extracted)
    if extracted!=full: raise ValueError((len(full-extracted),sorted(full-extracted)[:5],sorted(extracted-full)[:5]))
    v=(folder/'routed.v').read_text()
    dummy=dict(re.findall(r'\b(clkload\d+)\s*\((.*?)\);',v,re.S))
    dangling=missing-single
    for cell,pin in dangling:
        assert cell in dummy and ('.'+pin+'(') not in dummy[cell], (cell,pin)
    lines=[f"Loaded DEF nets matching SPEF D_NET records  {len(full)} / {len(full)}",
           f"Single-pin nets with unused outputs         {len(single)}",
           f"Unwired clock-tree dummy cell outputs       {len(dangling)}",
           f"Unannotated drivers classified              {len(missing)} / {len(missing)}",
           "Partially unannotated drivers               0",
           "No loaded signal or clock net missing from the extracted SPEF."]
    (folder/'annotation_check.rpt').write_text('\n'.join(lines)+'\n')
    print('\n'.join(lines))
    return True
if __name__=='__main__':
    check(Path(__file__).resolve().parents[1]/'build/flow/physical')
