"""blender -b -t 3 --python-exit-code 1 -P art/islands.py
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
    parent.instance_offset=Vector(((len(groups)-1)%4*115,(len(groups)-1)//4*120,0))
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
# Authored contours in shoreline coordinates. Each row is (z,left,right).
# The beach is on the western side. A low lip lets swimmers step onto sand.
def layer(name,y,base,c,rows):
    for (z,l,r),(end,a,b) in zip(rows,rows[1:]):
        x1,x2=max(l,a),min(r,b)
        assert x2>x1
        cy,cz,h,d=(base+y)/2,(end+z)/2,y-base,end-z
        part(name,(x1+x2)/2,cy,cz,x2-x1,h,d,c)
        for side,u,v in [(-1,l,a),(1,r,b)]:
            if u==v: continue
            # Roblox wedges have the full edge on local +Z.
            back=1 if (v-u)*side>0 else -1
            part(name,(u+v)/2,cy,cz,h,abs(v-u),d,c,shape='wedge')
            obj=parent.objects[-1]
            obj.rotation_quaternion=(axes@Matrix(((0,side,0),(-side*back,0,0),(0,0,back)))).to_quaternion()
sand,green='FFD580','79C838'
group('PalmCove')
layer('Shore',.57,-4,sand,[(-35,16,24),(-30,6,38),(-23,0,47),(-16,2,50),(-11,12,53),(-3,15,54),(5,14,51),(14,8,55),(21,1,51),(27,4,44),(32,19,41),(35,27,32)])
layer('Turf',1.53,.43,green,[(-29,17,27),(-23,9,38),(-17,12,45),(-12,19,48),(-2,23,49),(7,20,46),(19,9,48),(25,13,39),(30,26,32)])
layer('Rise',2.56,1.43,'64BA37',[(-17,31,36),(-10,25,43),(0,29,46),(11,24,42),(16,31,38)])
layer('Crown',3.46,2.45,'8AD342',[(-8,32,39),(-1,31,42),(9,33,39)])
group('RockyHaven')
layer('Shore',.55,-4,sand,[(-42,24,34),(-37,16,45),(-29,4,54),(-22,0,53),(-13,3,61),(-6,13,64),(2,9,60),(9,4,62),(19,1,65),(27,9,62),(31,20,53),(39,25,50),(43,36,43)])
layer('Turf',1.58,.42,'80C842',[(-36,22,35),(-25,13,47),(-17,16,51),(-8,21,57),(0,16,54),(11,15,56),(16,10,61),(24,16,55),(35,30,49),(38,38,43)])
layer('Rise',2.65,1.47,'66B43B',[(-29,28,37),(-21,24,45),(-10,28,53),(2,23,51),(12,24,55),(24,31,53),(32,39,44)])
layer('Plateau',3.68,2.5,'9AC64E',[(-24,32,38),(-16,29,42),(-6,33,49),(4,30,47),(19,34,48),(25,39,43)])
layer('Crown',4.73,3.54,'89BD46',[(-15,34,40),(-4,36,46),(10,35,43),(16,38,41)])
group('EmeraldIsle')
layer('Shore',.58,-4,sand,[(-50,21,32),(-46,11,39),(-36,4,51),(-29,7,64),(-17,2,68),(-9,0,75),(3,6,73),(13,4,64),(19,13,61),(29,17,67),(39,23,57),(44,33,59),(50,44,51)])
layer('Turf',1.6,.43,'71CA3E',[(-45,20,31),(-36,10,45),(-26,16,58),(-13,11,62),(-4,15,70),(4,13,65),(10,17,59),(19,21,55),(29,23,60),(36,32,54),(45,44,49)])
layer('Grove',2.58,1.47,'52B744',[(-37,23,32),(-28,18,45),(-18,21,56),(-9,17,50),(-3,27,47)])
layer('Glade',2.63,1.46,'83D348',[(4,25,52),(12,20,54),(21,29,51),(29,28,55),(39,44,49)])
layer('Crown',3.57,2.55,'6CC534',[(18,37,46),(26,32,50),(34,42,47)])
# Shared meshes. Replace Blender box placeholder with actual unit right prism.
m=meshes['wedge']
m.clear_geometry()
m.from_pydata([(x,y,z) for x in (-.5,.5) for y,z in [(-.5,-.5),(-.5,.5),(.5,.5)]],[],[(0,1,2),(5,4,3),(0,3,4,1),(1,4,5,2),(2,5,3,0)])
m.update()
group('Palm')
for i,(x,y,tilt) in enumerate([(0,1.7,-8),(.77,5.16,-17),(1.53,8.6,-8)]):
    part('Trunk',x,y,0,1.7-i*.2,3.85,1.75-i*.2,['9A542A','B46834','C37C3C'][i],rz=tilt)
    part('Ring',x+.21,y+1.16,0,1.86-i*.2,.38,1.88-i*.2,'82452C',rz=tilt)
def frond(name,i,n,length,width,y,drop,c,x=0):
    a=i*360/n
    part(name,x+length*.42*math.cos(math.radians(a)),y,-length*.42*math.sin(math.radians(a)),length,.56,width,c,ry=a,rz=drop)
for i in range(7):
    frond('Fan',i,7,7+(i%3)*.65,2.53,10.04+i%2*.52,-15+7*(i%3),['31A044','58C939','89D831'][i%3],1.75)
for i in range(3): frond('New growth',i+.29,3,4.65,1.86,11.51,28,'A1DE38',1.75)
for x,z in [(.85,1.06),(2.28,1.1),(2.71,-.78)]: part('Coconut',x,9.37,z,1.45,1.62,1.45,'8E472A',ry=x*28,rz=16)
group('Breadfruit')
part('Trunk',0,3,0,2.2,6.6,2,'87412C',rz=6)
part('Fork',1.2,5,0,1.48,4,1.42,'A75C2E',rz=-39)
for i,(x,y,z,w,h,col) in enumerate([(-2,7,0,6.4,4.75,'2C964B'),(2.5,7.9,1,6,5,'52BC3A'),(-.3,10,-1,7.4,4.8,'69CC32'),(-1,12,-1,5,2,'8CDC39')]):
    part('Crown',x,y,z,w,h,w*.92,col,ry=17*i,rz=4-3*i,shape='stud')
for x,y in [(-2,5),(3,5.8),(.3,6)]: part('Fruit',x,y,2.5,1.1,1.34,1.16,'FF9C25',rz=12)
group('FanFern')
for i in range(5): frond('Leaf',i,5,3.25,1.46,.82+i%2*.35,29+i%2*19,['329C48','91DC30','4FBA3D'][i%3])
part('Bud',0,1.68,0,.84,1.55,.95,'FF6243',rz=-14)
group('BeachGrass')
for i in range(-1,2): part('Tuft',.52*i,.68,i%2*.45,.56,1.97-abs(i)*.38,.48,['8BDB39','A9E642','65B435'][i],rz=-32*i)
for name,colors in [('Basalt',['566078','767F91','9DA4AA']),('Slate',['62627B','858295','B5ADAF'])]:
    group(name)
    part('Rock',0,1.42,0,5.84,4.15,4.2,colors[0],ry=9,rz=-8)
    part('Rock',.33,3.34,.18,4.48,2.81,3.92,colors[1],ry=-9,rz=8)
    part('Cap',.36,4.48,.23,3.87,.85,3.19,colors[2],ry=-9,rz=8)
group('Kindling')
for i in range(3):
    part('Branch',0,.28+i*.19,.42*(i-1),3.55-i*.2,.42,.43,['AE5B28','DC823A','F4A348'][i],ry=i*19-22,rz=3)
part('Binding',0,.49,0,.51,1,1.66,white)
group('Flax')
for i in range(5): frond('Fibre',i,5,2.46,.91,.77,36+i%2*17,['C2F044','86DC29'][i%2])
part('Stem',0,1,0,.42,2,.4,'F5D344')
part('Flower',0,2,0,1,.83,.95,'FFF7CC',ry=35)
group('TideChest')
part('Coffer',0,.81,0,3.92,1.62,2.63,'14677B',shape='stud')
part('Treasure',0,1.61,0,3.4,.22,2.3,'FFD85F')
part('Lid',0,1.94,0,4.06,.64,2.76,'16BFAB')
part('LidTop',0,2.35,0,3.86,.32,2.43,'37D8AD')
for s in (-1,1):
    part('Gilt',1.5*s,.83,0,.44,1.69,2.8,sun)
    part('LidBand',1.5*s,2,0,.45,1.06,2.84,'FFCC46')
part('LidLock',0,1.61,1.45,.9,.9,.22,sun,rz=45)
part('LidJewel',0,1.61,1.6,.5,.5,.14,'C63249',rz=45)
for idx,col in enumerate(['E85F2F','158593']):
    group('Crate'+str(idx+1))
    part('Cargo',0,-.1,0,2.86,2.32,2.75,'AC592F')
    part('Lid',0,1.18,0,3.02,.33,2.94,'FFA948',shape='stud')
    for s in (-1,1):
        part('Brace',0,0,s*1.42,3.51,.47,.16,'FFC459',rz=36*s)
        part('Rim',s*1.28,-.14,0,.4,2.4,3,'DC8636')
        part('Band',s*1.46,-.16,0,.19,2.38,.57,col)
        part('LidStrap',s*.95,1.2,0,.44,.41,3.02,col)
bpy.context.view_layer.update()
rows=['-- Generated from the Blender kit in art/islands.py.','return {']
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
(out/'src'/'IslandForms.luau').write_text('\n'.join(rows)+'\n')
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(out/'art'/'IslandForms.blend'),compress=True)
print('Exported',len(groups),'models',len(bpy.data.objects),'parts')
