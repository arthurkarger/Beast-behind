"""Blender 4.3 • regenerate the two open wreck hulls and deck equipment."""
import bpy,json,math
from pathlib import Path
from mathutils import Vector as V, Matrix, Euler
base=Path(__file__).resolve().parent
bpy.ops.wm.read_factory_settings(use_empty=True)
models={}
axis=Matrix(((1,0,0),(0,0,-1),(0,1,0)))
def begin(key):
    global rows,group
    rows=models[key]=[]
    group=bpy.data.objects.new(key,None)
    bpy.context.scene.collection.objects.link(group)
    group.location=((len(models)-1)*26,0,0)
def p(name,c,x,y,z,w,h,d,r=0,t=0,yaw=0):
    bpy.ops.mesh.primitive_cube_add(size=1)
    o=bpy.context.object;o.name=name;o.parent=group
    o.location=axis@V((x,y,z));o.scale=(w,d,h)
    rot=Euler([math.radians(a) for a in (t,yaw,r)]).to_matrix()
    o.rotation_euler=(axis@rot@axis.transposed()).to_euler()
    mat=bpy.data.materials.get(c) or bpy.data.materials.new(c)
    mat.diffuse_color=tuple((v/255)**2.2 for v in bytes.fromhex(c))+(1,)
    o.data.materials.append(mat)
    rows.append([name,'box',c,x,y,z,w,h,d]+[round(v,6) for row in rot for v in row])
wood='9A532F';gold='FFBA3B';iron='273849';edge='9BC8C9'
begin('Launcher')
for s in [-1,1]:
    p('Beam',wood,1.24*s,.26,0,.69,.52,4)
    p('Bolt',iron,1.24*s,.51,1.46,.48,.15,.45)
    p('Brace',wood,.85*s,1.3,0,.48,2.5,.61,-s*14)
    p('Arm','C36D32',1.51*s,2.62,-.76,3.25,.4,.56,0,0,-s*23)
    p('Binding',gold,2.92*s,2.62,-.19,.38,.49,.61)
    p('Rope','FFEDAB',1.47*s,2.62,.82,3.59,.085,.085,0,0,s*35)
    p('Barb',edge,.22*s,2.93,-2.38,.17,.29,1.36,0,0,-s*23)
p('Plank',wood,0,.55,0,3.1,.5,2.7)
p('Barrel',iron,0,2.34,0,1.16,.72,4.3)
p('Guide',gold,0,2.71,0,.73,.13,4.22)
p('Shaft',edge,0,2.92,-.62,.18,.24,4.65)
p('GripMetal',iron,0,2.17,2.19,1.9,.33,.34)
begin('Trophy')
for y,w,c in [(.22,4,wood),(.54,3.6,gold),(.83,3.25,iron)]:p('Beam',c,0,y,0,w,.35,2.3)
for s in [-1,1]:
    for i in range(5):
        a=math.radians(i*18)
        x=s*1.96*math.sin(a);y=2.84-1.88*math.cos(a)
        for sign in [1,-1]:
            p('Jaw','E2C599',x,2.84+(y-2.84)*sign,0,.79,.4,.72,s*i*18*sign)
            p('Tooth','FFFADE',x*.86,2.84+(y-2.84)*sign*.78,0,.28,.72,.48,s*i*18*sign)
begin('Spade')
p('Shaft',wood,0,.15,0,.17,3.61,.19)
for s in [-1,1]:p('GripMetal',iron,s*.23,2.1,0,.13,.64,.17,s*-28)
p('Grip',gold,0,2.4,0,.88,.18,.21)
p('Blade',edge,0,-2.02,.08,1.17,1.17,.18,0,-8)
p('Collar',iron,0,-1.55,0,.32,.68,.29)
p('Blade',iron,0,-2.59,.15,.88,.17,.22)
begin('Fang')
p('Shaft',wood,0,.52,0,.19,5.3,.2)
for i in range(4):p('Binding',gold,0,2.65-.17*i,0,.23,.08,.26)
for i in range(6):p('Fang','FFECB8',.035*i,2.93+.18*i,0,.62-.09*i,.22,.27)
begin('CoralBlade')
p('Grip',iron,0,-.22,0,.26,1.9,.24)
p('Crossbar',gold,0,.66,0,1.43,.34,.35)
for i in range(6):
    p('Blade','DE4057',.034*i,.98+.36*i,0,.69-.083*i,.42,.24)
    p('Edge','FF9D73',-.31+.076*i,.98+.36*i,0,.13,.41,.25)
    if i%2==0:p('Barb','E44145',.37,1.22+.36*i,0,.22,.63,.2,-23)
begin('Meat')
for i,w in enumerate([1.56,2.12,2.45,2.29,1.96,1.28]):
    p('Cut','DC5964',0,.2,(i-2.5)*.32,w,.74,.33)
    p('Rind','FFE9BB',w/2,.2,(i-2.5)*.32,.2,.8,.33)
p('Bone','FFDBA7',-.41,.24,-.16,.43,.84,.46)
begin('DepthGun')
p('Barrel',iron,0,.8,0,.48,3.56,.49)
p('Shaft',edge,0,1.95,0,.14,2.5,.2)
for s in (-1,1):p('Harpoon',gold,s*.14,2.85,0,.12,.81,.17,21*s)
for i in range(3):p('Binding','31C8C4',0,.3+i*.53,0,.54,.16,.53)
p('Grip',wood,0,-.24,.36,.33,.38,.76)
for i in range(2):
    begin('Bottle'+str(i+1))
    p('Pane','42E8DB',0,.31,0,.95,1.68,.95)
    p('Paper','FFE2A2',0,.34,0,.63,1.24,.66)
    p('Neck','2BBBBF',0,1.34,0,.5,.58,.51)
    p('Seal',wood,0,1.73,0,.43,.25,.45)
    p('Binding','FE5548',0,1.06,0,.85,.18,.86)
for i in range(2):
    begin('Brig' if i else 'Cutter')
    w=7 if i else 5.8
    for j in range(12):
        z=(j-5.5)*2.25
        width=w-max(0,j-8)*.87
        p('Plank',['875235','A16842','6E4835'][j%3],0,.28,z,width*2,.56,2.26)
        for s in [-1,1]:
            if j in (3,4,5) and s==1:continue
            if j in (6,7,8) and s==-1 and not i:continue
            h=5.6+math.sin(j*9+s)
            for k,c in enumerate(['674538','8C5343','673943','1A6773' if i else '9C6648']):
                p('Plank',c,s*(width+.17*k),.74+k*1.32,z,.42,1.38,2.29,-s*8)
            p('Ribs','493537',s*(width-.31),h/2,z,.46,h,.42,-s*7)
            if j%3==0:
                for k in range(4):p('Coral',['EA7558','EC9D60','C7486B'][k%3],s*width,5.94+.19*k,z+.4*k,.28,1+.37*k,.32,k*14-17)
                for k in range(4):p('Frond','39A982',s*(width+1),1.1,z+.27*k,.41,2.3+k*.53,.2,k*13-21)
    for s in [-1,1]:
        p('Beam',wood,s*(w-1),6,-6,.49,12,.5)
        p('Rail',gold,s*(w-1),8.5,-10,.3,.31,7)
    for k in range(6):p('Board','724030',0,7,-12.5+1.25*k,w*2,.48,1.26)
    p('Mast','6D4733',-2,6.7,-.5,1,13.4,1,-12)
    p('Spar',wood,-.73,11,0,13,.51,.58,-11)
    for k in range(5):p('Canvas','FFE2A8' if not i else '93B3A1',-4.5+k,10.1-.21*k,0,1.03,2+math.sin(k*5),.18,-11)
    if i:
        p('Mast',wood,1,6,8,1,12,1,8)
        p('Spar','886442',.2,9.4,8,12,.48,.58,8)
        p('Canvas','AB3333',.4,11,8,4.6,1.55,.21,8)
    for z in [-13.32,13.32]:p('Board','603828',0,1.55,z,2*w if z<0 else 6,3.2,.47)
    for j in range(5):p('Rubble','426477',w-j*2.8,.17,14.6,2.53,1+.42*(j%3),2.75,j*18)
# Craft and the hand prop share these local Y-up models. All stock, bindings,
# bolts and steel strips map to the same named materials in Kit.luau.
begin('IronSpear')
p('Shaft','804029',0,.3,0,.216,5.24,.215)
p('GripMetal',iron,0,0,0,.28,1.09,.28)
p('Collar',iron,0,-2.2,0,.31,.26,.31)
p('Gilt',gold,0,-2.08,0,.327,.062,.327)
for i in range(5):
    p('Binding','AF4C30',0,-.37+i*.19,0,.306,.098,.31,11)
for h,c in [(2.53,iron),(2.69,gold),(2.85,iron)]:
    p('Collar',c,0,h,0,.345,.156,.36)
for side in (-1,1):
    p('Blade','D9F6FF' if side==1 else '81B4CD',side*.164,3.48,0,.178,1.45,.19,side*12)
    p('Blade','537599',side*.226,2.997,0,.15,.48,.18,-side*47)
    p('Barb',edge,side*.277,2.77,0,.13,.58,.135,side*32)
p('Blade','527197',0,3.43,0,.31,1.03,.23)
p('Gilt','FFC256',0,3.08,0,.21,.21,.255,45)
p('GripMetal',iron,0,3.44,0,.055,.79,.252)
begin('Harpoon')
p('Shaft','B96635',0,.24,0,.48,2.98,.42)
p('Barrel',iron,0,1.05,-.07,.359,2.91,.49)
p('Grip','693427',0,-.27,.39,.365,.398,.91,0,11)
p('GripMetal',iron,0,-1.24,.06,.556,.22,.61)
p('Blade',edge,0,1.52,-.27,.13,3.65,.17)
p('Gilt',gold,0,2.41,0,.56,.17,.62)
for side in (-1,1):
    p('Barb',edge,side*.148,3.04,-.27,.126,.69,.161,side*23)
    p('GripMetal',iron,side*.412,2.09,-.06,.624,.23,.24,side*24)
    p('Rope','FFDA88',side*.37,1.18,-.28,.086,1.66,.085,-side*21)
    p('Bolt',gold,side*.258,1.05,.15,.11,.147,.149,45)
for j in range(4):
    p('Binding','C36A39',0,-.88+j*.16,0,.525,.12,.47)
for y in [.37,1.61,1.78]:
    p('Collar','168D9D',0,y,-.033,.536,.117,.59)
p('Reel',iron,.342,.794,.182,.285,.61,.61)
p('Reel',gold,.493,.794,.182,.108,.421,.421,0,0,35)
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(base/'Salvage.blend'),compress=True)
def lua(a):return json.dumps(a,separators=(',',':')).replace('[','{').replace(']','}')
(base.parent/'src'/'SalvageKit.luau').write_text('-- Baked by art/salvage10.py\nreturn {\n'+''.join(k+'={\n'+''.join(lua(row)+',\n' for row in model)+'},\n' for k,model in models.items())+'}\n')
