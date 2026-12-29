"""Audit actual place files, including routes from the compass to all five pads."""
from pathlib import Path
from xml.etree import ElementTree as ET
from math import hypot
import subprocess,shutil,tempfile,sys
def value(i,k):
    return i.find('Properties/*[@name="'+k+'"]')
def vec(i,k):
    return [float(e.text) for e in value(i,k)]
def name(i):
    return value(i,'Name').text
def parse(file):
    root=ET.parse(file).getroot()
    assert root.get('version')=='4'
    allitems=list(root.iter('Item'))
    refs={i.get('referent') for i in allitems}
    assert len(refs)==len(allitems)
    assert all(r.text in refs for r in root.iter('Ref'))
    names=[name(o) for o in allitems]
    scripts={name(i):value(i,'Source').text for i in allitems if i.get('class').endswith('Script')}
    return names,scripts,allitems
_,base,_=parse('DontSink_1.0.0.rbxlx')
n,l,items=parse('Lobby.rbxlx')
m,s,_=parse('Survival.rbxlx')
assert 'Raft' not in n and 'Raft' in m and n.count('Pad')==n.count('Sign')==5 and 'Board' in n
assert set(l)=={'Port','Rooms','Records','Boarding','Crossing','HarborView','Journal','Logbook','Accounts'} and '114663547468277' in l['Port']
assert set(s)-set(base)=={'Passage','Arrival','Crossing','Logbook','Accounts'} and '8505391483' in s['Passage']
assert {k for k,v in base.items() if s[k]!=v}=={'Harvest','Expedition','Salvage','VoyageResult'}
assert l['Accounts']==s['Accounts'] and l['Logbook']==s['Logbook']
assert n.count("Enamel")>40 and "Breakwater" in n and "Rigger" in n
assert s['ReefShark']==Path('raft/src/ReefShark.luau').read_text()
assert sum(o.get('class')=='SpawnLocation' for o in items)==1
assert {name(o) for o in items if o.get('class')=='RemoteEvent'}=={'Port','Top'}
assert n.count('Plank')==90
solid=[]
for o in items:
    if o.get('class')!='Part':continue
    assert value(o,'Anchored').text=='true'
    w,h,d=vec(o,'size')
    assert min(w,h,d)>0
    if value(o,'CanCollide').text!='true':continue
    x,y,z,*r=vec(o,'CFrame')
    if value(o,'shape').text=='2':
        solid.append((name(o),x,z,y+w/2,h/2,d/2,1,0,True))
    else:
        solid.append((name(o),x,z,y+h/2,w/2,d/2,r[0],r[2],False))
for i in range(1,6):
    pier=next(o for o in items if name(o)=='Pier'+str(i))
    parts={name(o):o for o in pier.findall('Item')}
    pad=parts['Pad']
    x,y,z,*rot=vec(pad,'CFrame')
    assert 46<hypot(x,z)<55 and min(vec(pad,'size')[::2])>=12
    assert abs(x*rot[0]-z*rot[2])<.001 and z*rot[0]+x*rot[2]<0
    # Check headroom, continuous support and step height in three lanes.
    for side in (-1.35,0,1.35):
        prev=2.9
        for j in range(121):
            u,v=x*j/120+side*rot[0],z*j/120-side*rot[2]
            floor=[]
            for obj,a,b,top,w,d,c,t,round_ in solid:
                dx,dz=u-a,v-b
                if (hypot(dx,dz)<=w if round_ else abs(dx*c-dz*t)<=w and abs(dx*t+dz*c)<=d):
                    floor.append((top,obj))
            assert floor,(i,j,side)
            high=max(floor)
            assert abs(high[0]-prev)<.65,(i,j,side,u,v,high)
            prev=high[0]
print('OK: 5 accessible piers, exposed pad bounds, server modules, preserved survival and shark')
if '--compile' in sys.argv or shutil.which('luau-compile'):
    with tempfile.TemporaryDirectory() as d:
        files=[]
        for i,(k,v) in enumerate([*l.items(),*s.items()]):
            f=Path(d)/f'{i}-{k}.luau'
            f.write_text(v)
            files.append(str(f))
        subprocess.run(['luau-compile','--null',*files],check=True)
print('Verified',len(l),'lobby and',len(s),'survival scripts')
test=Path(__file__).with_name('boarding_test.luau').read_text()
test=test.replace('-- ROOMS_SOURCE',l['Rooms']).replace('-- SERVER_SOURCE',l['Port'])
with tempfile.TemporaryDirectory() as d:
    file=Path(d)/'boarding.luau'
    file.write_text(test)
    if '--compile' in sys.argv or shutil.which('luau'):
        subprocess.run(['luau','harbor/rooms_test.luau'],check=True)
        subprocess.run(['luau',str(file)],check=True)

# Diagnostic only. Studio builds remain offline. MarketplaceService checks live offers in game.
if __import__('os').getenv('GITHUB_ACTIONS')=='true':
    import json, urllib.request
    expected={2134673218,2134876804,2134533327,2134545270}
    endpoint='https://apis.roblox.com/game-passes/v1/universes/10795128460/game-passes?passView=Full&pageSize=50'
    try:
        with urllib.request.urlopen(endpoint,timeout=10) as resp:
            passes=json.load(resp)['gamePasses']
        for row in passes:
            pid=int(row['id'])
            if pid in expected:
                print("Roblox pass",pid,ascii(row.get("name")),row.get("price"),row.get("isForSale"))
                expected.remove(pid)
        if expected: print('Missing from public catalog',sorted(expected))
    except Exception as exc:
        print("Public catalog unavailable",type(exc).__name__,getattr(exc,'code',''))
    endpoint='https://apis.roblox.com/developer-products/v1/universes/10795128460/developerproducts?pageNumber=1&pageSize=50'
    try:
        with urllib.request.urlopen(endpoint,timeout=10) as resp:
            catalog=json.load(resp)
        entries=catalog.get('DeveloperProducts',catalog.get('developerProducts',[]))
        for product in entries:
            fields={k.lower():v for k,v in product.items()}
            print('Roblox product',fields.get('developerproductid'),ascii(fields.get('name')),fields.get('priceinrobux'),fields.get('isforsale'))
        if not entries: print('Catalog has no listed developer products')
    except Exception as exc:
        print('Public catalog for products unavailable',type(exc).__name__,getattr(exc,'code',''))
