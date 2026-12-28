"""blender -b -t 3 --python-exit-code 1 -P art/structures.py
Build a reusable parts kit in Blender and export evaluated transforms for Roblox.
"""
import bpy, math, json
from pathlib import Path
from mathutils import Matrix, Vector
out=Path(__file__).resolve().parents[1]
bpy.ops.wm.read_factory_settings(use_empty=True)
scene=bpy.context.scene
axes=Matrix(((1,0,0),(0,0,-1),(0,1,0)))
palette=['AE5831','C8723A','E49648','BF6634','D8833F','E5A052']
timber,shadow,iron,sun,cord,white,teal,red='844228','542F28','353847','FFB936','FFCF79','FFE7AE','159998','EE5725'
materials={}
meshes={}
groups={}
def group(name):
    global parent
    parent=bpy.data.collections.new(name)
    scene.collection.children.link(parent)
    groups[name]=parent
    parent.instance_offset=Vector(((len(groups)-1)%4*12,(len(groups)-1)//4*13,0))
def part(name,x,y,z,w,h,d,c,rx=0,ry=0,rz=0,shape='box'):
    if c not in materials:
        mat=bpy.data.materials.new(c)
        mat.diffuse_color=tuple((int(c[i:i+2],16)/255)**2.2 for i in (0,2,4))+(1,)
        materials[c]=mat
    if shape not in meshes:
        if shape=='tube':
            bpy.ops.mesh.primitive_cylinder_add(vertices=12,radius=.5,depth=1)
            bpy.context.object.data.transform(Matrix.Rotation(math.pi/2,4,'Y'))
        else: bpy.ops.mesh.primitive_cube_add(size=1)
        obj=bpy.context.object
        meshes[shape]=obj.data
        obj.data.materials.append(materials[c])
        bpy.data.objects.remove(obj,do_unlink=True)
    o=bpy.data.objects.new(name,meshes[shape])
    parent.objects.link(o)
    o.material_slots[0].link='OBJECT'
    o.material_slots[0].material=materials[c]
    o['part']=name
    o['form']=shape
    r=axes@Matrix.Rotation(math.radians(rx),3,'X')@Matrix.Rotation(math.radians(ry),3,'Y')@Matrix.Rotation(math.radians(rz),3,'Z')
    o.rotation_mode='QUATERNION'
    o.rotation_quaternion=r.to_quaternion()
    o.scale=(w,h,d)
    o.location=parent.instance_offset+axes@Vector((x,y,z))
for name in ['Foundation','Floor','Flat']:
    group(name)
    for i in range(4):
        part('Board',0,-.28,2*i-3,7.98,.56,1.96,palette[(i*5+(name=='Floor'))%6] if name!='Flat' else ['319C91','208C8B'][i%2],shape='stud')
    for s in (-1,1):
        part('Beam',s*3.21,-.63,0,.66,.44,7.96,timber)
        if name=='Foundation':
            part('Buoy',s*2.22,-1.37,0,6.8,1.64,1.64,red,ry=90,shape='tube')
            for t in (-1,1):
                part('Band',s*2.22,-1.37,t*2.8,.48,1.71,1.71,white,ry=90,shape='tube')
                part('Join',s*3.21,.016,t*3,.07,.26,.26,iron,rz=90,shape='tube')
for name,height in [('Wall',8),('Half',4),('Fence',2.9)]:
    group(name)
    for s in (-1,1):
        part('Stud',s*3.44,height/2,0,.58,height,.62,timber)
        if name=='Fence': part('Knot',s*3.44,2.42,0,.67,.42,.71,cord)
    n=2 if name=='Fence' else int(height/2)
    for i in range(n):
        part('Slat',0,(i+.5)*height/n,0,7.45,.56 if name=='Fence' else height/n-.036,.38,palette[i+1])
    if name!='Fence':
        part('Brace',0,height*.5,.247,math.hypot(height-1.1,6),.44,.13,timber,rz=math.degrees(math.atan((height-1.1)/6)))
    part('Cap',0,height-.15,0,7.48,.3,.68,palette[5])
group('Frame')
for s in (-1,1):
    part('Side',s*3.27,3.44,0,1.46,6.88,.48,palette[1])
    part('Trim',s*2.7,3.44,0,.34,6.88,.64,timber)
    part('Boot',s*3.16,.42,0,1.22,.84,.7,shadow)
part('Lintel',0,7.44,0,7.6,1.12,.66,palette[4])
part('Header',0,7.03,0,5.56,.35,.78,timber)
group('Door')
for i in range(4): part('Panel',(i-1.5)*1.24,3.4,0,1.218,6.78,.32,['209A94','27AFA3'][i%2])
for s in (-1,1):
    part('Batten',0,3.4+2.28*s,0,4.94,.55,.46,timber)
    part('Hinge',-1.98,3.4+2.28*s,0,1,.33,.54,iron)
    part('Handle',1.74,3.18,.33*s,.43,.55,.55,sun,ry=90,shape='tube')
part('Latch',1.74,3.18,0,.66,1,.42,iron)
group('Post')
part('Spar',0,4,0,.76,8,.76,palette[1])
for s in (-1,1):
    part('Collar',0,4+3.6*s,0,.96,.72,.96,timber)
    part('Lashing',0,4+3.02*s,0,.58,1.12,1.12,cord,rz=90,shape='tube')
group('Stairs')
for i in range(10):
    part('Tread',0,.8*i+.55,3.6-i*.8,5.9,.46,.91,palette[(i*5)%6],shape='stud')
for s in (-1,1):
    part('Rail',s*2.46,3.65,0,.53,.63,11.13,timber,rx=45)
    part('Rope rail',s*2.83,5.68,0,.2,.2,10.45,cord,rx=45)
    for t in (-1,1): part('Support',s*2.83,4.77+t*3.57,-3.57*t,.33,2.2,.33,shadow)
group('Roof')
for i in range(5):
    part('Shingle',0,.4+i*.8,3.2-i*1.6,8,.39,1.84,['158891','21A59E','38B3A2'][i%3],rx=26.565)
for s in (-1,1):
    part('Trim',s*3.7,1.78,0,.48,.6,8.91,timber,rx=26.565)
    part('Fascia',0,2+1.89*s,-3.82*s,8,.46,.38,cord)
group('Chest')
part('Base',0,1.03,0,4.38,2.06,3.15,palette[1])
part('Rim',0,2.03,0,4.49,.26,3.25,shadow)
part('Lid',0,2.52,0,4.48,.78,3.24,palette[5],shape='stud')
for s in (-1,1):
    part('Strap',s*1.55,1.5,0,.45,3,3.33,iron)
    part('Rivet',s*1.55,1.3,1.69,.1,.21,.21,sun,ry=90,shape='tube')
    part('Handle',s*2.28,1.33,0,.22,.39,1.1,iron)
part('Lock',0,1.93,1.71,.87,.88,.23,sun)
part('Keyhole',0,1.93,1.84,.22,.38,.07,shadow)
group('Net')
for s in (-1,1):
    part('Rail',s*3.56,-.32,0,.87,.62,8,palette[3])
    part('Rail',0,-.32,s*3.56,6.24,.62,.87,palette[5])
    for t in (-1,1): part('Wrap',s*3.56,-.32,t*3.5,.96,.75,.43,cord)
for i in range(-2,3):
    part('Weft',i*1.18,-.53,0,.115,.15,6.47,white)
    part('Warp',0,-.6,i*1.18,6.47,.15,.115,cord)
group('Grill')
for s in (-1,1):
    for t in (-1,1):
        part('Leg',s*1.28,.84,t*.9,.29,1.78,.3,timber,rz=s*8)
        part('Shoe',s*1.36,.14,t*.9,.4,.28,.4,iron)
    part('Handle',s*1.89,1.92,0,.53,.22,.85,cord)
    part('Rim',0,2.21,s*1.17,3.56,.24,.18,iron)
part('Kiln',0,1.78,0,3.55,.8,2.39,'C64529')
part('Embers',0,2.19,0,3.31,.09,2.08,'542F28')
for i in range(-4,5):
    part('Rack',i*.375,2.34,0,.14,.14,2.42,'777481')
for i in (-1,0,1):
    part('Vent',i*.48,1.78,1.21,.26,.33,.07,iron)
part('Meal',0,2.54,0,1.94,.32,.92,'FFAC53',ry=-12)
part('Fin',1.03,2.54,.23,.55,.28,.78,'E85940',ry=24)
for i in (-1,0,1):
    part('Sear',i*.43,2.715,i*.094,.085,.04,.66,'A34425',ry=-25)
group('Purifier')
part('Sled',0,.22,0,3.86,.44,2.44,timber,shape='stud')
for s in (-1,1):
    part('Foot',s*1.63,.46,0,.22,.24,2.51,cord)
part('Stove',-.77,.88,0,1.75,.86,1.8,iron)
part('Embers',-.77,.89,.91,1.14,.45,.07,shadow)
def upright(name,x,y,z,height,diameter,c):
    part(name,x,y,z,height,diameter,diameter,c,rz=90,shape='tube')
upright('Tank',-.77,2,0,1.48,1.94,teal)
for h in (1.39,2.69): upright('Band',-.77,h,0,.15,2.03,white)
upright('Hood',-.77,2.88,0,.24,1.69,sun)
upright('Riser',-.77,3.16,0,.44,.28,palette[4])
part('Pipe',.2,3.34,0,2.2,.29,.29,palette[4],shape='tube')
upright('Spout',1.18,3.03,0,.69,.28,palette[4])
upright('Nozzle',1.18,2.73,0,.25,.44,cord)
upright('Cup',1.12,.99,0,1.1,1.03,'2997C5')
upright('Lip',1.12,1.53,0,.12,1.12,white)
upright('Meal',1.12,1.61,0,.05,.94,'48F8FA')
part('Gauge',-.77,2,.986,.45,.85,.08,iron)
part('Meter',-.77,1.95,1.04,.22,.52,.065,'54EAF0')
group('Rod')
upright('Handle',0,0,0,1.42,.27,shadow)
upright('Wrap',0,0,0,.85,.29,cord)
upright('Pole',0,2,0,2.81,.18,'E28B39')
upright('Reed',0,4.42,0,2.14,.115,white)
for h in (.66,1.35,3.39,4.88):
    upright('Tie',0,h,0,.16,.23,red)
part('Spool',0,.56,.27,.45,.58,.58,teal,shape='tube')
part('Crank',.28,.56,.27,.21,.2,.2,iron,shape='tube')
upright('Tip',0,5.45,0,.21,.21,iron)
group('Bobber')
upright('Float',0,.03,0,.64,.56,white)
upright('BobTop',0,.31,0,.39,.58,red)
upright('Pin',0,.64,0,.35,.105,sun)
group('Coconut')
upright('Fruit',0,.58,0,1.08,1.32,'945025')
upright('Rind',0,.97,0,.32,1.27,'BC7538')
upright('Crown',0,1.16,0,.15,1.04,'D39956')
for x,z in ((-.2,0),(.14,-.2),(.14,.21)):
    upright('Eye',x,1.25,z,.055,.22,shadow)
part('Sprout',.48,1.22,-.23,.89,.14,.35,'8BBF35',ry=19,rz=18)
group('Mango')
part('Fruit',0,.56,0,1.12,1.16,.92,'FF9F22',rz=22)
part('Blush',-.19,.89,0,.87,.66,.86,'F46925',rz=22)
part('Stalk',-.29,1.27,0,.16,.42,.16,timber,rz=19)
part('Leaf',.18,1.39,0,.99,.19,.55,'48B535',rz=-8,ry=12)

bpy.context.view_layer.update()
rows=['-- Generated from the Blender kit in art/structures.py.','return {']
for name,g in groups.items():
    rows.append('    '+name+'={')
    for o in g.objects:
        loc,rot,size=o.matrix_world.decompose()
        xyz=axes.transposed()@(loc-g.instance_offset)
        mat=axes.transposed()@rot.to_matrix()
        data=[o['part'],o['form'],o.material_slots[0].material.name]+[round(n,5) if abs(n)>1e-5 else 0 for n in [*xyz,*size,*sum([list(r) for r in mat],[])]]
        rows.append('        {'+json.dumps(data,separators=(',',':'))[1:-1]+'},')
    rows.append('    },')
rows.append('}')
(out/'src'/'Structures.luau').write_text('\n'.join(rows)+'\n')
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(out/'art'/'Structures.blend'),compress=True)
print('Exported',len(groups),'models',len(bpy.data.objects),'parts')
