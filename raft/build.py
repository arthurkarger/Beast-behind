"""Build the editable Roblox place, including the geometry and all Luau sources."""
from pathlib import Path
import math
import random
import sys
import xml.etree.ElementTree as ET

HERE = Path(__file__).resolve().parent
DEFAULT = HERE / '4WeeksOnARaft_0.1.1.rbxlx'
Y = (1,0,0, 0,1,0, 0,0,1)
root = ET.Element('roblox', version='4', attrib={
    'xmlns:xmime':'http://www.w3.org/2005/05/xmlmime',
    'xmlns:xsi':'http://www.w3.org/2001/XMLSchema-instance'})
for external in ('null','nil'):
    ET.SubElement(root, 'External').text = external
items = []

def number(n):
    if isinstance(n, bool):
        return str(n).lower()
    if isinstance(n, float):
        return '0' if abs(n) < 1e-7 else f'{n:.7g}'
    return str(n)

def prop(item, kind, key, value):
    e = ET.SubElement(item[0], kind, name=key)
    if kind == 'Ref':
        e.text = value.get('referent')
    elif kind == 'Color3':
        for k, v in zip('RGB', bytes.fromhex(value)):
            ET.SubElement(e,k).text = number(v/255)
    elif kind in ('Vector3', 'CoordinateFrame'):
        keys = ['X','Y','Z']
        if kind == 'CoordinateFrame':
            keys.extend(f'R{i}{j}' for i in range(3) for j in range(3))
        assert len(keys) == len(value)
        for k,v in zip(keys,value):
            ET.SubElement(e,k).text = number(v)
    else:
        e.text = number(value)

def item(parent, cls, name=None):
    obj = ET.SubElement(parent,'Item',{'class':cls,'referent':f'RBX{len(items)+1:032X}'})
    items.append(obj)
    ET.SubElement(obj,'Properties')
    prop(obj,'string','Name',name or cls)
    return obj

def flags(obj, **kwargs):
    for key, value in kwargs.items():
        prop(obj, 'bool', key, value)

def floats(obj, **kwargs):
    for key, value in kwargs.items():
        prop(obj, 'float', key, value)

def yaw(deg):
    s,c = math.sin(math.radians(deg)),math.cos(math.radians(deg))
    return (c,0,s, 0,1,0, -s,0,c)

def rz(deg):
    s,c = math.sin(math.radians(deg)),math.cos(math.radians(deg))
    return (c,-s,0, s,c,0, 0,0,1)

def part(parent, name, pos, size, color, *, rot=Y, studs=False, cyl=False,
         alpha=0, solid=False, shade=True, spawn=False):
    obj = item(parent, 'SpawnLocation' if spawn else 'Part', name)
    prop(obj,'CoordinateFrame','CFrame',(*pos,*rot))
    prop(obj,'Vector3','size',size)
    prop(obj,'Color3uint8','Color3uint8',0xff000000 | int(color,16))
    flags(obj, Anchored=True, CanCollide=solid, CanQuery=solid, CanTouch=solid,
          CastShadow=shade and alpha==0)
    prop(obj,'token','Material',256 if studs else 272)
    prop(obj,'token','shape',2 if cyl else 1)
    prop(obj,'token','TopSurface',3 if studs else 0)
    prop(obj,'token','BottomSurface',0)
    if alpha: floats(obj,Transparency=alpha)
    if spawn:
        flags(obj,Neutral=True,Enabled=True,AllowTeamChangeOnTouch=False)
        prop(obj,'int','Duration',0)
    return obj

def script(parent, name, cls, filename):
    obj = item(parent,cls,name)
    prop(obj,'ProtectedString','Source',(HERE/'src'/filename).read_text(encoding='utf-8'))
    if cls != 'ModuleScript':
        flags(obj,Disabled=False)
    return obj

ws = item(root,'Workspace')
flags(ws,StreamingEnabled=False)
prop(ws,'Vector3','GlobalWind',(5,0,8))
cam = item(ws,'Camera')
# Open Studio looking across the starboard quarter.
eye = (16.7,12.8,21.4)
focus = (0,1,0)
dx,dy,dz = (x-y for x,y in zip(eye,focus))
dist = math.hypot(dx,dy,dz)
xz = math.hypot(dx,dz)
rot = (dz/xz,-dy*dx/(xz*dist),dx/dist, 0,xz/dist,dy/dist,
       -dx/xz,-dy*dz/(xz*dist),dz/dist)
prop(cam,'CoordinateFrame','CFrame',(*eye,*rot))
prop(cam,'CoordinateFrame','Focus',(*focus,*Y))
prop(cam,'token','CameraType',5)
floats(cam,FieldOfView=65)
prop(ws,'Ref','CurrentCamera',cam)

raft = item(ws,'Model','Raft')
floor = part(raft,'Deck',(0,1.05,0),(16,0.6,16),'714929',solid=True,alpha=1)
prop(raft,'Ref','PrimaryPart',floor)
part(raft,'Spawn',(0,1.26,0),(8,0.18,8),'FFFFFF',spawn=True,alpha=1)
hull = item(raft,'Model','Hull')
pivot = part(hull,'Waterline',(0,0,0),(0.2,0.2,0.2),'FFFFFF',alpha=1)
prop(hull,'Ref','PrimaryPart',pivot)
boards = item(hull,'Folder','Planks')
pontoons = item(hull,'Folder','Pontoons')
frame = item(hull,'Folder','Beams')
ropes = item(hull,'Folder','Lashings')
# Four bound sponsons sit under a hand-built plank deck. Collision geometry
# stays separate from the decorative joins, nailheads and ropes.
part(frame,'Backing',(0,0.65,0),(15.58,0.3,15.82),'512D23')
rng = random.Random(28)
woods = ['AA5D35','BD713B','DC934B','BE6937','C8793A','DF9044','BD753D','A95B34']
for i in range(8):
    z = -7 + 2*i
    split = [-1.5,2,0,-2.5,1,2.5,-1,1.5][i]
    cut = [8.05,7.94,8.19,7.96,8.12,7.92,8.16,8.05]
    for j,(start,end) in enumerate(((-cut[i],split),(split,cut[7-i]))):
        x = (start+end)*0.5
        top = 1.35 + rng.uniform(-0.009,0.009)
        col = woods[(i + j*(3 if i%2 else 2)) % len(woods)]
        part(boards,f'Plank_{i+1}{"AB"[j]}',(x,top-0.315,z),
             (end-start-0.083,0.63,1.915),col,studs=i not in (2,5))
        if i in (2,5):
            # Contrasting short chisel cuts on the smooth planks.
            for k in range(3):
                part(boards,'Grain',(x+rng.uniform(-1,1),top+0.005,z+0.45*(k-1)),
                     (rng.uniform(0.55,2.2),0.015,0.065),
                     'B36A34' if k!=1 else 'F5B562',shade=False)
        if i not in (0,7):
            side = j*2-1
            part(boards,'Iron nail',(side*7.49,top+0.024,z+0.1),
                 (0.055,0.23,0.23),'47383A',rot=rz(90),cyl=True,shade=False)
            if i in (1,4,6):
                part(boards,'Plug',(split+0.35*side,top+0.017,z-0.28),
                     (0.052,0.16,0.16),'804526',rot=rz(90),cyl=True,shade=False)
for sign in (-1,1):
    part(frame,'Keel',(sign*4.72,0.255,0),(1.02,0.88,16.49),'703829')
    part(frame,'Transom',(0,0.34,sign*7.46),(16.57,0.78,1.05),'864526')
    part(frame,'Teak trim',(0,0.585,sign*8.021),(15.42,0.115,0.101),'BE7535')
    for end in (-1,1):
        x,z = sign*7.68, end*3.65
        part(pontoons,'Barrel',(x,-0.27,z),(6.07,2.06,2.06),'EE5725',rot=yaw(90),cyl=True)
        for d in (-1,1):
            for name,offset,depth,width,col in (
                ('Rim',2.92,0.19,2.15,'443537'),
                ('Stripe',2.35,0.54,2.095,'FFE7AE'),
                ('Band',1.55,0.28,2.19,'323640')):
                part(pontoons,name,(x,-0.27,z+d*offset),(depth,width,width),col,
                     rot=yaw(90),cyl=True)
        # Square cleats show where the lower frame meets the deck.
        x,z=sign*7.03,end*7.04
        part(frame,'Cleat',(x,1.435,z),(1.59,0.245,1.61),'7D4228')
        part(frame,'Cleat top',(x,1.56,z),(1.45,0.045,1.47),'AC6633',shade=False)
        for d in (-1,1):
            part(ropes,'Cross tie',(x,1.67+0.065*d,z),
                 (2.21,0.248,0.248),'FFE19A' if d==1 else 'D59446',
                 rot=yaw(d*45),cyl=True)
            part(ropes,'Side tie',(sign*8.315,0.84,z+0.24*d),
                 (1.69,0.228,0.228),'EDB55E',rot=rz(90),cyl=True)
            part(ropes,'End tie',(x+0.24*d,0.84,end*8.126),
                 (1.69,0.228,0.228),'EDB55E',rot=rz(90),cyl=True)
            for width,depth,angle in ((0.84,0,0),(0,0.75,90)):
                part(ropes,'Wrap',(x+sign*width+d*0.24*(depth>0),1.63,z+end*depth+d*0.24*(width>0)),
                     (1.02,0.23,0.23),'FFCF79',rot=yaw(angle),cyl=True)
        part(ropes,'Knot',(x,1.735,z),(0.36,0.39,0.39),'F3B455',rot=yaw(-45),cyl=True)
        # Narrow copper guards sit on the two projecting keel ends.
        part(frame,'Guard',(4.72*sign,0.28,8.16*end),(1.065,0.91,0.24),'473536')
        part(frame,'Rivet',(4.72*sign,0.355,8.295*end),(0.083,0.225,0.225),'E0A055',
             rot=yaw(90),cyl=True,shade=False)

# A closed, unlit panoramic backdrop. Each panel has identical gradient
# coordinates. The sun is painted on just one panel. No texture uploads.
def rect(parent, name, color, x=0, y=0, w=1, h=1, layer=1, alpha=0):
    f=item(parent,'Frame',name)
    prop(f,'Color3','BackgroundColor3',color)
    prop(f,'int','BorderSizePixel',0)
    prop(f,'int','ZIndex',layer)
    floats(f,BackgroundTransparency=alpha)
    for key,a,b in (('Size',w,h),('Position',x,y)):
        field=ET.SubElement(f[0],'UDim2',name=key)
        for k,v in zip(('XS','XO','YS','YO'),(a,0,b,0)):
            ET.SubElement(field,k).text=number(v)
    return f

def surface(p,face):
    ui=item(p,'SurfaceGui','Paint')
    flags(ui,AlwaysOnTop=False,Active=False,ClipsDescendants=True)
    prop(ui,'token','Face',face)
    prop(ui,'token','SizingMode',0)
    canvas=ET.SubElement(ui[0],'Vector2',name='CanvasSize')
    for k in 'XY':
        ET.SubElement(canvas,k).text='512'
    floats(ui,LightInfluence=0,MaxDistance=1100,Brightness=1)
    return ui

skybox = item(ws,'Model','BlueHour')
radius = 324
width = 2*radius*math.tan(math.pi/8)+0.32
for n in range(8):
    angle = math.pi*n/4
    panel=part(skybox,'Sky panel '+str(n),(radius*math.sin(angle),110,radius*math.cos(angle)),
               (width,320,0.2),'62C1FF',rot=yaw(45*n),shade=False)
    ui=surface(panel,5)
    fill=rect(ui,'Clear sky','FFFFFF')
    gradient=item(fill,'UIGradient','Sky tones')
    floats(gradient,Rotation=90)
    colors=((0,'2572D9'),(0.12,'2572D9'),(0.45,'339CF2'),(0.66,'56C3FA'),
            (0.807,'9CE5FF'),(0.84375,'D1F5FC'),(1,'D1F5FC'))
    prop(gradient,'ColorSequence','Color',' '.join(
        number(t)+' '+' '.join(number(k/255) for k in bytes.fromhex(col))+' 0'
        for t,col in colors)+' ')
    if n==4:
        # Stacked square edges instead of a photographic lens flare.
        for i,(edge,alpha,tint) in enumerate(((91,0.936,'FFF4AC'),(68,0.88,'FFF3B4'),
                (53,0.75,'FFEE9F'),(43,0.50,'FFF7AB'),(37,0,'FFE290'),(33,0,'FFFCDA'))):
            w,h=edge/width,edge/320
            rect(ui,'Sun '+str(i),tint,0.265-w/2,0.594-h/2,w,h,2+i,alpha)
cap=part(skybox,'Zenith',(0,269,0),(720,0.2,720),'2572D9',shade=False)
rect(surface(cap,4),'Top','2572D9')
prop(skybox,'Ref','PrimaryPart',cap)

# An edit-mode surface so opening the place doesn't show a raft in the void.
# The server swaps this whole model for real, swimmable water at startup.
preview = item(ws,'Model','StudioSea')
part(preview,'Preview',(0,-1,0),(1280,2,1280),'147EB8',shade=False)
light = item(root,'Lighting')
prop(light,'string','TimeOfDay','15:00:00')
prop(light,'token','LightingStyle',1)
flags(light, GlobalShadows=True,PrioritizeLightingQuality=False)
floats(light, Brightness=2.03, GeographicLatitude=24, ExposureCompensation=-0.09,
       EnvironmentDiffuseScale=0.15, EnvironmentSpecularScale=0.055,
       ShadowSoftness=0.17, FogStart=540, FogEnd=605)
for key, color in [('Ambient','505E7A'),('OutdoorAmbient','8193AA'),
                   ('ColorShift_Top','24140A'),('FogColor','B6E2FC')]:
    prop(light,'Color3',key,color)
sky = item(light,'Sky','Cloudless')
flags(sky,CelestialBodiesShown=False)
prop(sky,'int','StarCount',0)
for face in ('Bk','Dn','Ft','Lf','Rt','Up'):
    field = ET.SubElement(sky[0],'Content',name='Skybox'+face)
    ET.SubElement(field,'null')
starter = item(root,'StarterPlayer')
prop(starter,'token','GameSettingsAvatar',0)
flags(starter,LoadCharacterAppearance=True)
floats(starter,CameraMaxZoomDistance=38,CameraMinZoomDistance=0.5)
scripts = item(starter,'StarterPlayerScripts')
script(scripts,'Sailing','LocalScript','Sailing.client.luau')
script(scripts,'Ambience','LocalScript','Ambience.client.luau')
script(item(root,'ServerScriptService'),'Ocean','Script','Ocean.server.luau')
script(item(root,'ReplicatedStorage'),'Motion','ModuleScript','Motion.luau')
if __name__ == '__main__':
    file = Path(sys.argv[1]) if len(sys.argv)>1 else DEFAULT
    ET.ElementTree(root).write(file,encoding='utf-8',xml_declaration=False)
    print(f'{file}: {len(items)} instances, {file.stat().st_size:,} bytes')
