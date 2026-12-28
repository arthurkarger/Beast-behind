"""Build only the port. All art is editable, anchored native geometry."""
from pathlib import Path
import json,math,os,random
from math import sin,cos,radians as rad
base=Path(__file__).resolve().parent
exec((base.parent/'raft/build.py').read_text().split("ws = item(root,'Workspace')")[0])
rng=random.Random(48)
ws=item(root,'Workspace')
flags(ws,StreamingEnabled=False)
def mul(a,b):
    return tuple(sum(a[3*i+k]*b[3*k+j] for k in range(3)) for i in range(3) for j in range(3))
def local(model,x0,z0,angle=0):
    co,si=cos(rad(angle)),sin(rad(angle))
    def put(n,x,y,z,w,h,d,c,a=0,b=0,solid=False,cyl=False,studs=False,shade=True):
        return part(model,n,(x0+x*co+z*si,y,z0+z*co-x*si),(w,h,d),c,
                    rot=mul(yaw(a+angle),rz(b)),solid=solid,cyl=cyl,studs=studs,shade=shade)
    return put
def disk(p,n,x,y,z,r,h,c,solid=False):
    return p(n,x,y,z,h,2*r,2*r,c,0,90,solid,True)
def group(n,x=0,z=0,a=0):
    return local(item(ws,'Model',n),x,z,a)
def rope(p,x1,z1,x2,z2,y,c='FFE4AC',sag=.65):
    dx,dz=(x2-x1)/2,(z2-z1)/2
    for k in (0,1):
        p('Hawser',x1+dx*(k+.5),y-sag/2,z1+dz*(k+.5),math.hypot(dx,dz,sag)+.08,.16,.16,c,
          math.degrees(math.atan2(-dz,dx)),(-1 if k==0 else 1)*math.degrees(math.atan2(sag,math.hypot(dx,dz))))
ink,beam,wood,cream,red,teal,gold='17354B','77432E','BC7041','FFF0CA','E8493C','188F92','FFBE37'
sand='F8D88D'
tints=['FF8269','FFCB55','46E2C2','7CBBFF','F9A1CA']
sea=group('Sound')
sea('Offshore',0,-2.5,0,1536,5,1536,'118CBA',shade=False)
for j,(r,c) in enumerate([(103,'119BC3'),(78,'16AACC'),(61,'1BBBD0'),(49,'20C6C8')]):
    disk(sea,'Shoal',0,.012*j,1,r,.04,c)
land=group('Crescent Quay')
# Overlapping sandbars with different shorelines and a high headland to the west.
for k,(x,z,r) in enumerate([(0,0,30),(-22,6,16),(26,9,16),(-15,20,21),(10,22,20),
                             (-8,-17,16),(17,-10,16),(-34,20,14),(30,20,11)]):
    y=2.52+.008*k
    disk(land,'Surf',x,.09+k*.006,z,r+3.4,.06,'79E9D7')
    disk(land,'WetSand',x,-.7+k*.012,z,r+2.5,3.4,'EABA69',True)
    disk(land,'Beach',x,y-2,z,r,4,sand,True)
for i,(x,z,r,h) in enumerate([(-17,19,16,.45),(9,23,17,.37),(24,14,13,.42),(-32,19,13,3.1),(-32,20,10,4.2)]):
    disk(land,'Ochre',x,1+h/2,z,r,2.8+h,'BD6C3D',True)
    disk(land,'Meadow',x,2.34+h,z,r+.15,.44,'78C943',True)
# Broad steps lead from the wharf to the lighthouse.
for i in range(7): land('Step',-19.6-i*1.28,2.82+.55*i,20,1.43,.75,6.4,'E0B578',solid=True)
for j,(r,c) in enumerate([(12.4,'C78550'),(11.8,'FFF0C3'),(10.9,'DFAB66'),(9.7,'F6CC85'),(6.9,'1C7384'),(6.4,ink)]):
    disk(land,'Compass ring',0,2.61+j*.028,0,r,.14,c,True)
for a in range(0,360,45):
    d=local(ws,0,0,a)
    for j in range(3):
        d('Windrose',0,2.85+j*.007,-(1.3+1.65*j)*(1 if a%90==0 else .72),2.2-.68*j,.065,1.72,
            gold if a==0 else cream if a%90==0 else '2CB8B4')
disk(land,'Hub',0,2.91,0,1.25,.14,gold)
part(ws,'Plaza',(0,3,3.8),(5,.2,4),cream,alpha=1,spawn=True)
def light(p,x,y,z):
    p('Lamp',x,y,z,.86,1.2,.86,'FFDB67')
    for s in [-1,1]: p('Cast',x,y+.69*s,z,1.12,.22,1.12,ink)
def flag(p,x,y,z,c,s=1):
    p('Staff',x,y+4,z,.26,8,.26,beam)
    p('Finial',x,y+8.03,z,.46,.46,.46,gold)
    for k in range(3):
        p('Pennant',x+s*(.74+k*1.32),y+6.57+.26*sin(k*3+1),z+.23*(k%2),1.48,2.2-.42*k,.16,c,(-1)**k*s*10)
def barrel(p,x,y,z):
    disk(p,'Cask',x,y+1.3,z,1.14,2.6,'AE5D31',True)
    for dy in (.38,2.1):disk(p,'Band',x,y+dy,z,1.2,.24,ink)
    disk(p,'Lid',x,y+2.61,z,1,.1,'DB9551')
def crate(p,x,y,z,w=2.6):
    p('Crate',x,y+w/2,z,w,w,w,'A36235',solid=True,studs=True)
    for s in (-1,1):
        p('Brace',x,y+w/2,z-w/2,w*1.3,.28,.18,'F1AF65',0,s*45)
        p('Batten',x+w*.43*s,y+w/2,z,w*.14,w+.12,w+.07,'D88C49')
def ring(p,x,y,z,r):
    for k in range(8):
        t=k*45
        p('Life ring',x+r*cos(rad(t)),y+r*sin(rad(t)),z,.47*r,.87*r,.52,cream if k%2 else red,0,t)

# Faces of the pier signs look back along local +Z into the plaza.
for i,(a,start) in enumerate([(82,29),(42,25),(0,28),(-41,26),(-81,29)],1):
    p=group('Pier'+str(i),0,0,a)
    tint=tints[i-1]
    end=start+22
    for k in range(7):
        length=(start-10)/7
        p('Walk',0,2.655+.011*k,-10-(k+.5)*length,6.7+.16*k,.16,length+.06,
          ['FFE9AF','FCE3A6','FFE8B8'][k%3],solid=True)
    for side in (-1,1):
        p('Rail beam',side*3.9,2.24,-start-14,.82,1.14,30,beam)
        p('Guide',side*3.12,2.82,-start+4.8,.28,.06,8,tint)
    for k in range(18):
        z=-start-1.6667*k
        p('Plank',0,2.72,z,(9.8 if k<9 else 15.5)+rng.uniform(-.09,.09),.6,1.675,
          rng.choice(['D99154','E19E5F','D78A50','E7A566']),solid=True,studs=k in (0,8))
    for side in (-1,1):
        for k in range(6):
            z=-start-5.6*k
            x=side*(4.65 if k<3 else 7.4)
            p('Pile',x,1.56,z,.92,6.24,.92,beam,solid=True)
            p('Collar',x,4.1,z,1,.46,1,cream)
            p('Cap',x,4.76,z,1.1,.2,1.1,wood)
            if k in (0,1,3,4): rope(p,x,z,x,z-5.6,4.22)
            if k==3:light(p,x,5.64,z)
        p('Stripe',side*6.17,3.1,-end,.29,.14,12.64,tint)
        p('Stripe',0,3.1,-end+side*6.17,12.64,.14,.29,tint)
        p('Post',side*4.3,5.14,-end-6.5,.55,5.2,.55,beam,solid=True)
    p('Pad',0,3.026,-end,12.1,.05,12.1,'185567')
    for j in range(4):
        for side in (-1,1):
            p('Corner',side*5.64,3.078,-end+(5.65 if j<2 else -5.65),
              .24 if j%2 else 1.2,.05,1.2 if j%2 else .24,cream)
    p('Sign',0,7.9,-end-6.42,9.8,2.7,.48,ink)
    p('Lintel',0,9.38,-end-6.42,10.5,.34,1,tint)
    flag(p,-4.6,4.64,-start,tint,-1)
    for side in (-1,1):
        p('Chevron',side*.69,3.08,-start-4.5,1.78,.07,.38,tint,-side*32)
    p('Beacon',4.63,5.3,-start,.4,2,.4,beam)
    light(p,4.63,6.93,-start)
    if i%2:barrel(p,6,3,-end+6)
    else:crate(p,-6,3,-end+6,2.15)

def palm(x,z,h,a,ground=2.5):
    p=group('Coconut',x,z,a)
    for j in range(4):
        p('Trunk',j*j*.13,ground+h*(j+.5)/4,0,1.54-j*.12,h/4+.32,1.5-j*.12,
          'AC6234' if j%2 else 'C67A40',0,-3-j*4,solid=j<2)
    y=ground+h
    for k in range(7):
        t=k*360/7
        for r,dy,b,w,c in [(1.5,.45,24,2.63,'3CBA4E'),(4,.6,-18,2.33,'71D642'),(5.9,-.49,-41,1.32,'93DC38')]:
            p('Frond',1.5+r*cos(rad(t)),y+dy+.53*(k%2),-r*sin(rad(t)),3 if r<5 else 2.04,.54,w,
              c if k%2 else '22994D',t,b)
    for j in range(3):p('Nut',1.25+j*.7,y-.68-.4*(j%2),.68,1.05,1.25,1.2,'763B21',20*j,23)
for x,z,h,a,y in [(-27,7,11,70,2.5),(-21,-12,10,-10,2.5),(-10,-22,13,48,2.5),(10,-21,10,127,2.5),
                   (23,-12,12,120,2.5),(34,7,11,190,2.5),(9,34,13,280,2.8),(-16,31,12,130,2.9),(-38,16,10,40,6.5)]:
    palm(x,z,h,a,y)
    p=group('Border',x,z,a)
    for j in range(6):
        w=rng.uniform(1.44,3.12)
        p('Hedge',rng.uniform(-2.7,2.7),y+.56,rng.uniform(-2.7,2.7),w,w,w,
          rng.choice(['359F45','80C630','59B433','A8D83D']),j*34,23,studs=True)
    for j in range(3):p('Hibiscus',-1.8+1.4*j,y+1.61,2,.78,.78,.75,red if j%2 else gold,15*j,27)

def cottage(x,z,a,w,wall,roof):
    p=group('Boathouse',x,z,a)
    p('Wall',0,7.05,0,w,8.55,11,wall,solid=True,studs=True)
    p('Base',0,3.35,0,w+.28,.74,11.32,beam)
    for j in range(5):
        p('Gable',0,11.5+.72*j,0,w*(.88-j*.176),.83,11.1,wall)
    for s in (-1,1):
        p('Roof',s*w*.28,13.1,0,w*.67,.87,14,roof,0,-s*29,studs=True)
        for edge in (-1,1):
            p('Gingerbread',s*w*.28,13.11,edge*7,w*.69,.64,.5,cream,0,-s*29)
            p('Timber',s*(w/2-.2),7.15,edge*5.45,.72,8.72,.67,beam)
        p('Glazing',s*w*.3,7,-5.6,2.9,3.2,.34,'226280')
        p('Sill',s*w*.3,5.36,-5.9,3.56,.4,.94,cream)
        p('Mullion',s*w*.3,7,-5.85,.2,3.3,.2,cream)
        p('Mullion',s*w*.3,7,-5.85,2.96,.21,.2,cream)
        for j in range(4):
            p('Valance',s*(j+.5)*1.6,9.08,-6.6,1.61,.36,2.9,cream if j%2 else roof)
            p('Scallop',s*(j+.5)*1.6,8.7,-7.88,1.6,.72,.36,cream if j%2 else roof)
    p('Door',0,5.94,-5.69,3.44,6,.37,beam)
    p('Handle',1,6,-5.96,.33,.33,.3,gold)
    p('Capping',0,15.58,0,1,.68,14.18,cream)
    ring(p,0,12,-5.81,1.2)
    barrel(p,-w*.52,3,-7.4)
    crate(p,w*.45,2.98,-7.7)
cottage(-13.5,22,-14,14,'FFC55C',teal)
cottage(20,19,25,16,'69CFCC',red)
# The point light is a painted lantern with an octagonal gallery.
p=group('West Light',-32,21)
for j,(y,r,h,c) in enumerate([(7,6,1.6,ink),(10,4.9,5,cream),(14.5,4.5,4.5,red),(18.6,4.14,4,cream),
                              (22.5,3.85,4,red),(25,4.9,1,ink),(27.5,3,4,'FFE37B'),(30,4,.9,ink),
                              (30.8,3.48,.86,red),(31.5,2.65,.74,red),(32.12,1.75,.68,red),(32.8,.64,1.26,gold)]):
    disk(p,'Tower',0,y,0,r,h,c,j<6)
for j in range(8):
    x,z=cos(rad(j*45)),sin(rad(j*45))
    p('Rib',x*3,27.4,z*3,.29,4.3,.29,ink)
    p('Baluster',x*4.5,26.3,z*4.5,.2,1.74,.2,cream)
    p('Gallery',x*4.46,27.17,z*4.46,.26,.22,3.76,cream,-j*45)
for j in range(3):
    p('Window',0,11+4*j,-4.81+j*.38,1.4,2,.36,ink)
p('Door',4.78,9.41,0,.5,4.4,2.89,beam)
for x,z,a in [(-26,1,12),(28,2,-24),(-19,-10,31),(20,-9,-25),(10,10,11),(-10,10,-12)]:
    p=group('Freight',x,z,a)
    crate(p,0,2.55,0)
    barrel(p,2.63,2.55,.48)
    if z>0:crate(p,0,5.15,0,1.91)
# Scoreboard is on the returning side of the compass.
for x in (-6,6):part(ws,'Support',(x,8,16),(.85,12,.82),beam,solid=True)
part(ws,'Board',(0,9,16),(13,11,.82),ink,solid=True)
part(ws,'Cap',(0,14.76,16),(14,.55,1.9),gold)
for s in (-1,1):
    p=group('Marker',s*7.56,15.7)
    p('Staff',0,6,0,.42,6,.42,beam)
    light(p,0,9.6,0)
for k,(x,z,a) in enumerate([(-46,4,16),(43,-19,-18),(13,-48,19),(-44,-30,64),(32,38,-65)]):
    p=group('Skiff',x,z,a)
    for n,(u,y,v),(w,h,d),c,t,b in json.loads((base/'skiff.json').read_text()):
        p(n,u,y,v,w,h,d,([red,teal,gold,teal,red][k] if c=='FF6751' else c),t,b)
p=group('Tender',-15,-44,14)
for j in range(6): p('Log',j*1.19,.36,0,1.2,.82,9,'AC6537')
for z in (-3,3): p('Tie',3,.8,z,7.6,.36,.39,cream)
for k,(x,z,h) in enumerate([(82,16,18),(111,-54,22),(-95,-63,27),(-69,41,10),(55,89,18),(-39,-126,15),(35,-132,10)]):
    p=group('Sea stacks',x,z,k*26)
    for j in range(4):
        r=rng.uniform(6,13)
        u,v=rng.uniform(-11,11),rng.uniform(-7,7)
        l=h/(j*.55+1)
        p('Basalt',u,l*.44,v,r,l,r,'617985' if j%2 else '486878',j*27)
        if j<2:p('Sod',u,l*.94,v,r+.4,1.5,r+.4,'69BA47',j*27)
    disk(p,'Reef',0,.095,0,17,.09,'47D5CC')
for j in range(54):
    a=j*137
    d=rng.uniform(46,114)
    sea('Whitecap',d*cos(rad(a)),.16,d*sin(rad(a)),rng.uniform(1.6,6),.066,.3,'8CEBE5',a%24,shade=False)
lightobj=item(root,'Lighting')
floats(lightobj,Brightness=2.5,GeographicLatitude=15,ShadowSoftness=.35,FogStart=95,FogEnd=250)
flags(lightobj,GlobalShadows=True)
prop(lightobj,'string','TimeOfDay','14:35:00')
for key,c in [('OutdoorAmbient','AEC6DA'),('Ambient','8C8683'),('FogColor','B2E9FD')]:prop(lightobj,'Color3',key,c)
cam=item(ws,'Camera')
prop(cam,'CoordinateFrame','CFrame',(0,40,53,1,0,0,0,.8660254,.5,0,-.5,.8660254))
prop(cam,'CoordinateFrame','Focus',(0,4,-9,*Y))
prop(cam,'token','CameraType',5)
prop(ws,'Ref','CurrentCamera',cam)
rep=item(root,'ReplicatedStorage')
prop(item(rep,'IntValue','HarborMusic'),'int64','Value',int(os.getenv('HARBOR_MUSIC') or 0))
for n in ['Top','Port']:item(rep,'RemoteEvent',n)
server=item(root,'ServerScriptService')
starter=item(item(root,'StarterPlayer'),'StarterPlayerScripts')
for par,cls,files in [(server,'Script',['Port.server','Records.server']),(server,'ModuleScript',['Rooms']),
                      (starter,'LocalScript',['Boarding.client','HarborView.client']),(rep,'ModuleScript',['Crossing'])]:
    for f in files:
        obj=item(par,cls,f.split('.')[0])
        prop(obj,'ProtectedString','Source',(base/(f+'.luau')).read_text())
        if cls!='ModuleScript':flags(obj,Disabled=False)
ET.ElementTree(root).write('Lobby.rbxlx',encoding='utf-8')
print('Lobby:',len(items),'instances')
