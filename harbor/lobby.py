from pathlib import Path
import json,math,random
from math import sin,cos,radians as rad
base=Path(__file__).resolve().parent
exec((base.parent/'raft/build.py').read_text().split("ws = item(root,'Workspace')")[0])
random.seed(97)
def mul(a,b):
    return tuple(sum(a[3*i+k]*b[3*k+j] for k in range(3)) for i in range(3) for j in range(3))
ws=item(root,'Workspace')
flags(ws,StreamingEnabled=False)
def disk(x,y,z,r,h,c,solid=False,parent=ws):
    return part(parent,'Round',(x,y,z),(h,2*r,2*r),c,rot=rz(90),cyl=True,solid=solid)
def box(n,x,y,z,w,h,d,c,a=0,b=0,solid=False,parent=ws):
    return part(parent,n,(x,y,z),(w,h,d),c,rot=mul(yaw(a),rz(b)),solid=solid)
sand,wood,beam,cream,grass='F6CF88','B87645','76432F','FFF2CD','75C749'
box('Lagoon',0,-2,0,1800,4,1800,'099BC4')
for x,z,r in [(0,1,30),(-16,7,18),(13,10,21),(-6,22,16),(19,-5,13),(-17,-9,14)]:
    disk(x,.45,z,r,4,sand,True)
for x,z,r in [(-16,11,15),(15,15,14),(-5,23,12),(-13,-11,6),(12,-12,6)]:
    disk(x,2.52,z,r,.18,grass,True)
disk(0,2.59,0,10,.32,'E8A963',True)
disk(0,2.78,0,8.9,.12,cream,True)
part(ws,'Plaza',(0,2.95,0),(6,.2,6),cream,alpha=1,spawn=True)
for i,a in enumerate([84,42,0,-42,-84],1):
    g=item(ws,'Model','Pier'+str(i))
    def p(n,x,y,z,w,h,d,c,solid=False,b=0):
        return box(n,x*cos(rad(a))+z*sin(rad(a)),y,z*cos(rad(a))-x*sin(rad(a)),w,h,d,c,a,b,solid,g)
    for k in range(4):p('Path',sin(k)*.5,2.64+.012*k,-11-k*4,7,.16,4.2,'FFE4A6',True)
    for k in range(16):
        p('Plank',0,2.65,-24-1.65*k,10 if k<8 else 14,.54,1.656,random.choice(['C88552','D49158','D89B62']),True)
    for side in [-1,1]:
        for k in range(5):
            z=-24-6*k
            x=side*(4.9 if k<3 else 6.6)
            p('Pile',x,1.6,z,.8,6,.8,beam,True)
            p('Lashing',x,4.06,z,.94,.43,.94,cream)
            if k in (0,1,3):p('Rope',x,3.94,z-3,.16,.16,6,'F4C274')
        p('Stripe',side*5.89,2.99,-42,.24,.12,12,'FFF2CD')
        p('Stripe',0,2.99,-42+side*5.9,12,.12,.24,'FFF2CD')
    p('Pad',0,2.953,-42,11.65,.06,11.65,'249EA4')
    p('Sign',0,6,-48.2,8,2.15,.48,'183851')
    for x in [-3.5,3.5]:p('Post',x,4.6,-48.4,.38,4,.46,beam)
    p('Flagstaff',-5,6,-24,.26,7,.26,beam)
    p('Flag',-3.45,8.55,-24,3,1.7,.17,['FF725B','FFBE39','10BDBA','5495EF','E67EB1'][i-1])
def tree(x,z,h,palm=True):
    a=random.randrange(360)
    dx,dz=cos(rad(a)), -sin(rad(a))
    box('Trunk',x,h/2+2.4,z,1.32,h,1.32,wood,a,-8,True)
    x+=dx*h*.069;z+=dz*h*.069
    if palm:
        for j in range(7):
            t=a+j*360/7
            for r,y,b,w in [(1.5,.35,18,2.45),(4,.25,-23,1.87)]:
                box('Frond',x+r*cos(rad(t)),h+2.4+y+(j%2)*.48,z-r*sin(rad(t)),3.25,.56,w,['279355','5CBC3F','90D53C'][j%3],t,b)
        for j in [-1,0,1]:box('Coconut',x+j*.88,h+1.48,z+.58,1,1,1,'97532C',a,15)
    else:
        for j in [-1,1,0]:box('Canopy',x+j*2,h+2.4-abs(j)*2,z+j,5,5,5,['56AA37','85CD3B','329D53'][j],a,15*j)
for x,z,h in [(-27,8,10),(-22,-16,9),(-10,-22,11),(11,-21,8),(22,-13,12),(29,9,9),(7,29,13),(-19,22,14),(-11,30,10),(-24,16,8),(22,21,11)]:
    tree(x,z,h,z<20)
    for j in range(6):
        w=random.uniform(1.4,3.6)
        box('Scrub' if j<4 else 'Stone',x+random.uniform(-3,3),2.6,z+random.uniform(-3,3),w,w*1.1,w,random.choice(['449B38','99D839','6EB82F']) if j<4 else '82929B',j*37,20)
for x,z,c,w in [(-17,14,'F35A42',13),(18,14,'1EA29C',11),(2,27,'EFA138',12)]:
    box('Boathouse',x,6.6,z,w,8,10,'FFDA96',solid=True)
    for s in [-1,1]:
        box('Roof',x+s*w*.29,12,z,w*.68,.85,13,c,0,-s*28)
        box('Trim',x+s*w*.29,12,z-6.55,w*.69,.45,.3,cream,0,-s*28)
        box('Stud',x+s*(w/2-.35),6.7,z-5,.65,8.6,.6,beam)
        box('Glass',x+s*3.4,7,z-5.1,2.1,2.8,.26,'285270')
        box('Sill',x+s*3.4,5.45,z-5.22,2.6,.32,.62,cream)
    box('Door',x,5.5,z-5.2,3.2,5.9,.3,wood)
    box('Awning',x,9,z-6,5,.4,2.8,c)
for x,z in [(-25,4),(25,5),(-10,9),(10,11),(-18,-14),(17,-15)]:
    box('Cargo',x,3.9,z,2.8,2.8,2.8,wood,solid=True)
    for s in [-1,1]:box('Brace',x,3.9,z-1.42,3.65,.3,.16,'FFBA6F',0,s*45)
    disk(x+2.85,4,z,1.19,3,beam,True)
    for y in [3.1,5]:disk(x+2.85,y,z,1.24,.25,'354354')
for x,z,a in [(-42,12,24),(42,-13,-28),(13,-42,14)]:
    g=item(ws,'Model','Skiff')
    for n,(u,y,v),(w,h,d),c,t,b in json.loads((base/'skiff.json').read_text()):
        box(n,x+u*cos(rad(a))+v*sin(rad(a)),y,z+v*cos(rad(a))-u*sin(rad(a)),w,h,d,c,t+a,b,parent=g)
for j in range(6):box('Log',-39+j*1.18,.28,-16,1.18,.72,9,wood)
for z in [-19,-13]:box('Tie',-36,.74,z,7.4,.24,.4,cream)
for x in [-6,6]:box('Support',x,8,15,.8,12,.8,beam,solid=True)
box('Board',0,9,15,13,11,.8,'142B43',solid=True)
box('Cap',0,14.7,15,14,.6,1.7,'FFB537')
light=item(root,'Lighting')
floats(light,Brightness=2.4,GeographicLatitude=18,ShadowSoftness=.4)
flags(light,GlobalShadows=True)
prop(light,'string','TimeOfDay','14:35:00')
prop(light,'Color3','OutdoorAmbient','A0B3CB')
prop(light,'Color3','Ambient','85777A')
rep=item(root,'ReplicatedStorage')
prop(item(rep,'IntValue','HarborMusic'),'int64','Value',0)
for n in ['Top','Port']:item(rep,'RemoteEvent',n)
server=item(root,'ServerScriptService')
starter=item(item(root,'StarterPlayer'),'StarterPlayerScripts')
for par,n,cls,f in [(server,'Port','Script','Port.server'),(server,'Records','Script','Records.server'),(starter,'Boarding','LocalScript','Boarding.client'),(rep,'Crossing','ModuleScript','Crossing')]:
    obj=item(par,cls,n)
    prop(obj,'ProtectedString','Source',(base/(f+'.luau')).read_text())
ET.ElementTree(root).write('Lobby.rbxlx',encoding='utf-8')
