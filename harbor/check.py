from pathlib import Path
from xml.etree import ElementTree as ET
import subprocess,shutil,tempfile
def parse(file):
    root=ET.parse(file).getroot()
    assert root.get('version')=='4'
    allitems=list(root.iter('Item'))
    refs={i.get('referent') for i in allitems}
    assert len(refs)==len(allitems)
    names=[i.findtext('Properties/string[@name="Name"]') for i in allitems]
    scripts={n:i.findtext('Properties/ProtectedString[@name="Source"]') for n,i in zip(names,allitems) if i.get('class').endswith('Script')}
    return names,scripts
_,base=parse('4WeeksOnARaft_0.5.1.rbxlx')
n,l=parse('Lobby.rbxlx')
m,s=parse('Survival.rbxlx')
assert 'Raft' not in n and 'Raft' in m and n.count('Pad')==5 and n.count('Sign')==5 and 'Board' in n
assert set(l)=={'Port','Records','Boarding','Crossing'} and '114663547468277' in l['Port']
assert set(s)-set(base)=={'Passage','Arrival','Crossing'} and '8505391483' in s['Passage']
assert {k for k,v in base.items() if s[k]!=v}=={'Harvest','Expedition','Salvage','VoyageResult'}
if shutil.which('luau-compile'):
    with tempfile.TemporaryDirectory() as d:
        files=[]
        for i,(k,v) in enumerate([*l.items(),*s.items()]):
            f=Path(d)/f'{i}-{k}.luau'
            f.write_text(v)
            files.append(str(f))
        subprocess.run(['luau-compile','--null',*files],check=True)
print('Verified',len(l),'lobby and',len(s),'survival scripts')
