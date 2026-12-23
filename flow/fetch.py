"""Acquire the exact public files by checked SHA-256. Reruns use matching copies."""
import hashlib, json, subprocess
from pathlib import Path
from concurrent.futures import ThreadPoolExecutor
here=Path(__file__).resolve().parent
spec=json.loads((here/'resources.json').read_text())
def fetch(item):
    name,(url,digest)=item
    dst=Path(name)
    dst.parent.mkdir(exist_ok=True,parents=True)
    def good(): return dst.is_file() and hashlib.sha256(dst.read_bytes()).hexdigest()==digest
    if good(): return
    for src in [url.replace('/master/', '/bf9f1d2b54e0a34cd87dc9c09b47aa2719a8d15b/'),url]:
        tmp=dst.with_suffix(dst.suffix+'.part')
        if subprocess.run(['curl','--retry','2','--max-time','120','-fsSL',src,'-o',str(tmp)]).returncode==0:
            if hashlib.sha256(tmp.read_bytes()).hexdigest()==digest:
                tmp.replace(dst)
                return
        tmp.unlink(missing_ok=True)
    raise RuntimeError(f'Could not obtain a verified copy of {name}')
with ThreadPoolExecutor(4) as pool:
    list(pool.map(fetch,spec.items()))
subprocess.run(['dpkg-deb','-x','sta.deb','opensta'],check=True)
subprocess.run(['opensta/usr/bin/sta','-version'],check=True)
print('Verified tool and platform inputs',len(spec))
