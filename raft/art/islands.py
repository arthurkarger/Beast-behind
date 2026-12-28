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
# Split each hand-modelled triangle into two right prisms for native Roblox
# collision. Top faces stay on the original plane even on a tilted ridge.
import runpy
maps=runpy.run_path(str(out/'art/shores.py'))['maps']
def face(kind,verts):
    a,b,c=verts
    a,b,c=max(((a,b,c),(b,c,a),(c,a,b)),key=lambda t:(t[0]-t[1]).length)
    base=(b-a).normalized()
    foot=a+base*(c-a).dot(base)
    high=(c-foot).normalized()
    color={'sand':'F3D69A','dune':'C8CE79','grass':'8CC659','grove':'6BAD50','stone':'8B9294','moss':'92B46A'}[kind]
    for endpoint in [a,b]:
        back=foot-endpoint
        if back.length<.002: continue
        nz=back.normalized()
        side=high.cross(nz).normalized()
        # The top surface is the side whose normal points toward the sky.
        loc=(endpoint+c)*.5-side*(1 if side.y>0 else -1)*1.6
        part(kind,*loc,3.2,(c-foot).length,back.length,color,shape='wedge')
        parent.objects[-1].rotation_quaternion=(axes@Matrix((side,high,nz)).transposed()).to_quaternion()
for name,(points,faces) in maps.items():
    group(name)
    coords=[Vector((1.55*x,y*(1.25 if y>0 else 1),1.55*z)) for x,z,y in points]
    for kind,polys in faces.items():
        for ids in polys:
            face(kind,[coords[j] for j in ids[:3]])
            if len(ids)==4: face(kind,[coords[j] for j in (ids[0],ids[2],ids[3])])
m=meshes['wedge']
m.clear_geometry()
m.from_pydata([(x,y,z) for x in (-.5,.5) for y,z in [(-.5,-.5),(-.5,.5),(.5,.5)]],[],[(0,1,2),(5,4,3),(0,3,4,1),(1,4,5,2),(2,5,3,0)])
m.update()
group('Palm')
for x,y,w,h,angle,c in [(0,.8,1.46,2.45,-4,'935335'),(.44,2.91,1.22,2.23,-17,'AE6535'),(1.15,5.02,1.08,2.39,-20,'C78047'),(1.61,7.23,.91,2.4,-4,'CF9257')]:
    part('Trunk',x,y,0,h,w,w,c,rz=90+angle,shape='tube')
    part('Ring',x+.14,y+.77,0,.16,w+.085,w+.085,'945C3A',rz=90+angle,shape='tube')
def frond(name,i,n,length,width,y,drop,c,x=0):
    a=i*360/n
    part(name,x+length*.42*math.cos(math.radians(a)),y,-length*.42*math.sin(math.radians(a)),length,.34,width,c,ry=a,rz=drop)
for a,r,angle,tilt,c in [(0,3,6,-35,'519F47'),(48,3.6,22,-22,'77B844'),(103,3.4,9,-28,'489D47'),(151,3.1,24,-14,'91C84E'),(198,3.8,10,-35,'499849'),(248,3,30,-20,'83C344'),(299,3.7,18,-27,'63AD43')]:
    u,v=math.cos(math.radians(a)),-math.sin(math.radians(a))
    reach=0
    h=8.34
    for length,width,bank in [(r,1.77,angle),(r*.87,1.3,tilt)]:
        dr=length*math.cos(math.radians(bank))
        dh=length*math.sin(math.radians(bank))
        part('Frond',1.68+u*(reach+dr/2),h+dh/2,v*(reach+dr/2),length+.12,.34,width,c,ry=a,rz=bank)
        reach+=dr
        h+=dh
for x,z in [(1,.68),(2.1,.75),(2.26,-.45)]: part('Coconut',x,7.88,z,.9,1.12,1,'874831',ry=x*28,rz=16)
group('Breadfruit')
part('Trunk',0,2.55,0,1.57,6.22,1.6,'894E34',rz=6,ry=23)
part('Fork',.94,4.25,.3,.98,3.9,1.04,'AD6F42',rz=-46)
for x,y,z,w,h,angle,col in [(-2,6.2,.5,5,3.14,27,'388854'),(1.94,6.93,1,4.91,3.8,-8,'519F48'),(-.2,7.84,-1.66,6.47,4.6,38,'68B644'),(-1,9.53,-.42,4.85,2.8,67,'91C94E'),(-3.25,7.5,1.92,3.34,2.51,5,'7BB84B')]:
    part('Crown',x,y,z,w,h,w*.81,col,ry=angle,rz=angle/6,shape='stud')
for x,y in [(-2,5),(3,5.8),(.3,6)]: part('Fruit',x,y,2.5,.78,.99,.8,'FFAC37',rz=12)
group('FanFern')
for i in [.1,1.16,2,3.23,4]: frond('Leaf',i,5,2.24,1.06,.53+i%2*.18,32+i%2*16,['328C50','87C64C','53A94C'][int(i)%3])
part('Bud',0,1.22,0,.52,1.13,.61,'F7794C',rz=-14)
group('BeachGrass')
for i in range(-1,2): part('Tuft',.36*i,.46,i%2*.26,.28,1.32-abs(i)*.15,.27,['95C343','B8CE56','6FB050'][i],rz=-32*i)
for name,colors in [('Basalt',['576072','727F89','929FA4']),('Slate',['767484','908F99','AAA8AA'])]:
    group(name)
    part('Rock',0,.64,0,4.52,2.84,3.76,colors[0],ry=11,rz=-8)
    part('Cap',.18,1.99,.18,3.89,1.14,3.31,colors[1],ry=12,rz=9,rx=-9)
    part('Facet',-1.49,1.03,-.18,3.1,1.55,2.37,colors[2],ry=105,rz=6,shape='wedge')
    part('Pebble',2,.34,1.29,1.76,1.41,1.97,colors[1],ry=23,rz=15)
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
exec(compile((out/'art/headlands.py').read_text(),'headlands.py','exec'))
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
