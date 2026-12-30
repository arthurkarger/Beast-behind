"""Check the shipped place, independent of the builder's in-memory scene."""
import math
import sys
from pathlib import Path
import xml.etree.ElementTree as ET

p = Path(__file__).resolve().parents[1]
src = p / 'src'
path = Path(sys.argv[1]) if len(sys.argv)>1 else p.parent / 'DontSink_1.6.0.rbxlx'
root = ET.parse(path).getroot()
assert root.get('version') == '4'
items = list(root.iter('Item'))
refs = {obj.get('referent'):obj for obj in items}
assert len(refs)==len(items)
for ref in root.iter('Ref'):
    assert ref.text in refs
def data(obj,key):
    return obj[0].find(f"*[@name='{key}']")
def value(obj,key):
    return data(obj,key).text
def vec(obj,key):
    return [float(x.text) for x in data(obj,key)]
def find(name):
    found=[obj for obj in items if value(obj,'Name')==name]
    assert len(found)==1, name
    return found[0]
assert value(find('StarterPlayer'),'GameSettingsAvatar')=='0'
assert refs[value(find('Hull'),'PrimaryPart')] is find('Waterline')
deck = find('Deck')
spawn = find('Spawn')
assert spawn.get('class')=='SpawnLocation'
assert value(spawn,'Enabled')=='true' and value(spawn,'Neutral')=='true'
def top(obj):
    return vec(obj,'CFrame')[1]+vec(obj,'size')[1]/2
assert math.isclose(top(deck),top(spawn))
assert vec(deck,'size')[::2]==[16,16]
assert len([o for o in items if value(o,'Name').startswith('Plank_')])==16
for obj in items:
    if obj.get('class') not in ('SpawnLocation','Part'): continue
    assert value(obj,'Anchored')=='true'
    assert min(vec(obj,'size'))>0
    assert (value(obj,'CanCollide')=='true') == (obj is deck)
    mat=vec(obj,'CFrame')[3:]
    for a in (0,3,6):
        for b in (0,3,6):
            assert abs(sum(mat[a+k]*mat[b+k] for k in range(3)) - (a==b))<1e-5
embedded = {value(o,'Source') for o in items if o.get('class').endswith('Script')}
assert len(embedded)==97
assert embedded=={f.read_text(encoding='utf8') for f in src.glob('*.luau')}
print('OK:',len(items),'instances, 97 scripts, 1 solid floor, R6, spawn, transforms and references')
assert len(root.findall(".//Item[@class='SurfaceGui']"))==9
assert not {'Clouds','Cumulus'} & {value(o,'Name') for o in items}
assert value(find('Cloudless'),'CelestialBodiesShown')=='false'
assert value(find('BlueHour'),'PrimaryPart')==find('Zenith').get('referent')
assert len([o for o in items if value(o,'Name').startswith('Plank_') and value(o,'TopSurface')=='3'])==14
sun = find('Sun')
assert sun.find("Item[@class='UICorner']/Properties/UDim/S").text=='0.5'
assert not any(obj.get('class')=='WedgePart' for obj in items)
light=find('Lighting')
start,end=float(value(light,'FogStart')),float(value(light,'FogEnd'))
assert 95 < start < end < 640-56-38
haze=vec(light,'FogColor')
for i in range(8):
    obj=find('Sky panel '+str(i))
    v=vec(obj,'CFrame')
    radius=v[0]*v[5]+v[2]*v[11]
    width,height,depth=vec(obj,'size')
    assert radius>95 and math.isclose(v[1],height/2)
    assert math.hypot(radius+depth/2, width/2, height)<start
    assert width>2*radius*math.tan(math.pi/8)
    skirt=find('Mist '+str(i))
    x,y,z,*_=vec(skirt,'CFrame')
    w,h,d=vec(skirt,'size')
    assert math.hypot(x,z)-d/2 > end and y+h/2>0 and y-h/2 < -42
    assert w>2*math.hypot(x,z)*math.tan(math.pi/8)
    seq=obj.find(".//ColorSequence").text.split()
    assert len(seq)%5==0 and seq[0]=='0' and seq[-5]=='1'
    assert value(obj.find('Item'),'Face')=='5'
    assert list(map(float,seq[-4:-1]))==haze
print('OK: painted sky inside FogStart, horizon behind FogEnd, cloudless, round sun, studs')
xz = vec(deck,'CFrame')[:3:2]
assert xz == vec(spawn,'CFrame')[:3:2] == vec(find('Waterline'),'CFrame')[:3:2]
assert xz == vec(find('Camera'),'Focus')[:3:2] == [0,4.5]
assert root.find(".//Item[@class='Beam']") is None
assert {value(o,'Name') for o in items if 'Instance.new("Beam")' in (value(o,'Source') if o.get('class').endswith('Script') else '')}=={'HaulView','TideView','StrikeView'}
assert find('Harvest') in list(find('ServerScriptService'))
for name in ('Caldera','FireIsland','Needles','Sundial','Outfitter','SeaSites','HighSeas','ReefServer', 'SharkRoute', 'ReefShark', 'Workshop', 'BuildPhysics', 'DayServer', 'Voyage', 'ReturnCrew', 'SeaEvents', 'OpenOcean', 'TestWaters', 'WatersConfig', 'Uncharted', 'Landfall', 'Survival', 'IslandLayouts'):
    assert find(name) in list(find('ServerScriptService'))
for name in ('BeastRig','SeaPulse','Coffers','StrikeView','CrewBook','ArmorKit','ArmorView','DeckMotion','DeckClips','Seamanship','RunnerRig','RunnerView','CoastalUV','TideKit', 'TideView', 'Reef', 'ReefView', 'ReefKit', 'ReefShoal', 'ReefTerrace', 'ReefSpur', 'SharkRig', 'SharkView', 'AnglerClips', 'AnglerView', 'AnglingModels', 'BuildRules', 'Structures', 'Construction', 'WorkshopUI', 'DayConfig', 'Daylight', 'VoyageCamera', 'DayHUD', 'IslandForms', 'Coast', 'Weather', 'SurvivalHUD'):
    assert find(name) in list(find('ReplicatedStorage'))
assert find('EventView') in list(find('StarterPlayerScripts'))
assert find('Showers') in list(find('StarterPlayerScripts'))
assert find('Salvage') in list(find('StarterPlayerScripts'))
assert 'Instance.new("ParticleEmitter")' in value(find('Sailing'),'Source')
assert find('Sun') in list(find('Sky panel 4').find("Item[@class='SurfaceGui']"))
assert find("SeaLife").get('class')=='LocalScript'
assert value(light,'LightingStyle')=='1'
assert not any(o.get('class') in ('BloomEffect','Terrain') for o in items)
sailing = value(find('Sailing'),'Source')
assert 'Enum.MeshType.Sphere' in sailing and 'SplashDrop' in sailing
assert all(x not in sailing for x in ['Foam lip','Whitewater','frothHeight'])
current = find('Current')
assert current.get('class')=='LocalScript' and current in list(find('StarterPlayerScripts'))
assert 'Enum.HumanoidStateType.Swimming' in value(current,'Source')
print('OK: spawn, hull and camera aligned. Pooled 3D spray and local current script.')

assert 'api.all("alert"' not in value(find("ReefShark"),"Source")
assert 'R.alert' not in value(find("VoyageResult"),"Source")
assert 'results.alert' not in value(find("Salvage"),"Source")

assert find('DeckPlayback') in list(find('StarterPlayerScripts'))
assert find('DeckPlayback').get('class')=='LocalScript'
assert 'LoadCharacterWithAvatarRulesAsync' in value(find('Expedition'),'Source')
assert 'PreSimulation' in value(find('DeckPlayback'),'Source')
assert 'PreSimulation' not in value(find('HaulView'),'Source')
