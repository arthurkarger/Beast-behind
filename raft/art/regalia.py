"""Blender -b -P raft/art/regalia.py. Bake editable boxes into native Roblox parts."""
import bpy,math,json,sys
from pathlib import Path
from mathutils import Matrix
root=Path(__file__).resolve().parents[2]
bpy.ops.wm.read_factory_settings(use_empty=True)
axis=Matrix(((1,0,0),(0,0,-1),(0,1,0)))
colors=dict(Teak='844625',Oak='C78047',Brass='F9BC44',Line='E7B975',Ink='102A43',Ivory='FFF0CF',
            Coral='DF5444',Paint='169993',Highlight='52DFCA',Glass='BCFFFF',Thread='D6BC96')
mats={}
def group(name,offset):
    global col,origin
    col=bpy.data.collections.new(name)
    bpy.context.scene.collection.children.link(col)
    origin=offset
def part(t,x,y,z,w,h,d,deg=0):
    bpy.ops.mesh.primitive_cube_add(size=1)
    ob=bpy.context.object
    bpy.context.collection.objects.unlink(ob)
    col.objects.link(ob)
    ob.name=t
    ob.location=(x+origin,-z,y)
    ob.scale=(w,d,h)
    ob.rotation_euler[1]=-math.radians(deg)
    if t not in mats:
        mat=bpy.data.materials.new(t)
        mat.diffuse_color=tuple((v/255)**2.2 for v in bytes.fromhex(colors[t]))+(1,)
        mats[t]=mat
    ob.data.materials.append(mats[t])
def ring(t,x,y,z,r,width,count=12):
    for i in range(count):
        a=math.tau*i/count
        part(t,x+math.cos(a)*r,y+math.sin(a)*r,z,width,2*r*math.tan(math.pi/count)+.008,width,360*i/count)
group('Medal',-2)
for i in [-1,1]:
    part('Coral',i*.064,.106,0,.134,.23,.045,i*23)
    part('Brass',i*.088,.119,-.029,.023,.204,.017,i*23)
part('Ink',0,-.065,-.025,.243,.243,.05,45)
ring('Brass',0,-.065,-.062,.157,.049)
for i in [-1,1]:part('Coral',i*.043,-.052,-.09,.101,.151,.032,45*i)
group('Compass',-1)
part('Ink',0,0,0,.25,.25,.06,45)
ring('Brass',0,0,-.038,.16,.045)
for i in range(4):part('Ivory' if i%2 else 'Brass',0,0,-.07,.029,.30 if i%2==0 else .19,.024,45*i)
part('Paint',0,0,-.094,.083,.083,.027,45)
group('Rig',0)
part('Teak',0,4.9,0,.23,9.8,.23)
for y in [.14,.34,.55,5.4,8.56,9.72]:part('Brass',0,y,0,.32,.14,.32)
for y in [5.6,8.45]:
    part('Oak',-1.89,y,0,4.63,.15,.17)
    for x in [-4.04,-3.91,-.23,.17]:part('Line',x,y,0,.085,.2,.23)
for i in range(9):
    t=i/8
    z=.15+.42*math.sin(t*math.pi)
    w=4.03-.42*t
    y=5.78+i*.309
    part('Ivory' if i not in (0,7,8) else 'Paint',-2,y,z,w,.33,.18)
    for j in [-1,1]:part('Thread',-2+j*(w/2-.09),y,z+.1,.052,.31,.029)
    if i in (2,3,4,5,6):
        for j in [-1,1]:
            part('Paint',-2+j*(.57-.23*abs(i-4)),y,z+.1,.32,.32,.047)
part('Brass',-2,7.02,.71,.44,.44,.065,45)
for j in range(5):
    part('Paint',.28+j*.38,9.15,.13*math.sin(1.4*j),.39,.84-j*.105,.16)
    part('Highlight',.28+j*.38,9.39-.04*j,.13*math.sin(1.4*j)+.094,.39,.08,.03)
part('Brass',.63,9.1,.236,.32,.32,.052,45)
# Rope-bound life buoy, brass lamp and diagonal stays.
for i in range(12):
    a=math.pi*i/6
    part("Paint" if i%3 else "Ivory",math.cos(a)*.62,1.57+math.sin(a)*.62,.28,.333,.36,.29,30*i)
for i in [-1,1]:part('Teak',i*.28,.52,0,.15,1.22,.23,30*i)
part('Brass',0,3.32,0,1.91,.1,.19)
for i in [-1,1]:
    x=i*.77
    part('Glass',x,2.89,0,.32,.54,.32)
    for j in [-1,1]:
        part('Brass',x,2.89+.32*j,0,.48,.12,.48)
        part('Ink',x+.18*j,2.89,.17,.037,.54,.037)
bpy.context.view_layer.update()
data=['-- Generated with raft/art/regalia.py','return {']
for c in bpy.data.collections:
    data.append(c.name+'={')
    for o in c.objects:
        x,y,z=axis.transposed()@o.location
        angle=-o.rotation_euler.y
        vals=[x-{'Medal':-2,'Compass':-1,'Rig':0}[c.name],y,z,o.scale.x,o.scale.z,o.scale.y,angle]
        data.append('{"'+o.active_material.name+'",'+','.join(str(round(n,5)) for n in vals)+'},')
    data.append('},')
data.append('}')
(root/'harbor/RegaliaData.luau').write_text('\n'.join(data)+'\n')
bpy.ops.wm.save_as_mainfile(filepath=str(root.parent/'Regalia.blend'))
