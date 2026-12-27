"""blender -b -t 3 -P art/kit.py. Roblox coordinates are Y up, cylinders run along X."""
import bpy, math, json
from mathutils import Matrix,Vector
from pathlib import Path
from math import sin,cos,pi
here=Path(__file__).resolve().parent
bpy.ops.wm.read_factory_settings(use_empty=True)
scene=bpy.context.scene
basis=Matrix(((1,0,0),(0,0,-1),(0,1,0)))
groups={}
def model(name):
    global group,origin
    i=len(groups)
    group=bpy.data.collections.new(name)
    scene.collection.children.link(group)
    origin=Vector(((i%4-1.5)*4.6,0,(i//4-1)*3.9))
    groups[name]=(group,origin)

def color(hexcode):
    mat=bpy.data.materials.get(hexcode)
    if mat is None:
        mat=bpy.data.materials.new(hexcode)
        mat.diffuse_color=tuple((n/255)**2.2 for n in bytes.fromhex(hexcode))+(1,)
        mat.roughness=.74
    return mat

def piece(label,col,pos,size,kind='box',rotation=None):
    if kind=='tube':
        bpy.ops.mesh.primitive_cylinder_add(vertices=12,radius=.5,depth=1)
        bpy.context.object.data.transform(Matrix.Rotation(pi/2,4,'Y'))
    else:
        bpy.ops.mesh.primitive_cube_add(size=1)
    obj=bpy.context.object
    obj.name=label
    obj['form']=kind
    obj.data.materials.append(color(col))
    for c in list(obj.users_collection): c.objects.unlink(obj)
    group.objects.link(obj)
    obj.rotation_mode='QUATERNION'
    obj.rotation_quaternion=(basis@(rotation or Matrix.Identity(3))).to_quaternion()
    obj.location=basis@(origin+Vector(pos))
    obj.scale=size
    return obj

def bar(label,col,a,b,width,depth=0,kind='tube',extend=0):
    a,b=Vector(a),Vector(b)
    rot=Vector((1,0,0)).rotation_difference((b-a).normalized()).to_matrix()
    return piece(label,col,(a+b)/2,((b-a).length+extend,width,depth or width),kind,rot)

def band(label,col,y,r,h,x=0,z=0):
    return bar(label,col,(x,y-h/2,z),(x,y+h/2,z),r*2)

iron='39465A'
silver='BAD6DC'
oak='B56831'
rope='FFD689'
red='EF5532'
model('Grip')
band('Handle','884120',0,.16,1.23)
for i in range(5):
    band('Hemp',rope if i%2==0 else 'E9A653',-.44+.12*i,.214,.105)
band('Heel',iron,-.60,.205,.11)
band('Collar',red,.38,.204,.17)
band('Socket',iron,.55,.19,.17)
# A separate bundle stays with the player during a cast.
for i in range(4):
    a=.18+i*.087
    bar('Spool',rope if i%2 else 'E9A653',(a,-.26,.05),(a+.077,-.26,.05),.68)
bar('Axle',iron,(.14,-.26,.05),(.57,-.26,.05),.23)
model('Hook')
band('Shank',silver,.245,.108,.55)
band('Ferrule','FCAD36',.11,.145,.15)
path=[(0,.5,0),(.08,.72,0),(.28,.85,0),(.56,.85,0),(.75,.67,0),(.77,.43,0),(.7,.23,0),(.6,.11,0)]
for i,(a,b) in enumerate(zip(path,path[1:])):
    bar('Bend',silver if i<5 else 'E2F6FF',a,b,[.21,.21,.21,.20,.18,.135,.074][i],extend=.055)
bar('Barb',silver,(.724,.3,0),(.54,.37,0),.106)
for n in (1,2):
    model('Wood'+str(n))
    length=3.35 if n==1 else 2.83
    piece('Board','CD7D3D' if n==1 else 'E49C55',(0,0,0),(length,.34,1.07),'stud')
    piece('Splinter','AA592E',(-length/2-.1,-.016,.2),(.38,.29,.56),'box',Matrix.Rotation(.16,3,'Y'))
    piece('Paint',red if n==1 else '37A5A5',(.29*length,0,0),(.46,.37,1.08))
    for z in (-.34,.34): band('Nail',iron,.205,.066,.062,.29*length,z)
    piece('Grain','8D4929',(-.53,.176,-.14),(1.03,.019,.052))
    if n==2: piece('Batten',oak,(-.78,.24,0),(.26,.16,1.17),'box',Matrix.Rotation(-.18,3,'Y'))
for n in (1,2):
    model('Leaf'+str(n))
    def stem(t): return (-1.8+3.55*t,.12+.23*sin(t*pi)-.1*t,(n-.8)*.29*sin(t*pi))
    for i in range(4): bar('Rib','C0D746',stem(i/4),stem((i+1)/4),.102,extend=.034)
    for side in (-1,1):
        for i in range(5):
            t=.13+.165*i
            x,y,z=stem(t)
            f=sin((t+.04)*pi)**.63
            tip=(x+.5+.19*t,y-.22*f,z+side*f*(.92 if n==1 else .73))
            bar('Blade',(['499F42','69C43F','94D746'] if n==1 else ['358A4D','47B857','6ED74F'])[(i+(side==1))%3],
                (x,y-.02,z),tip,.113,.39 if i<4 else .29,'box')
for n in (1,2):
    model('Plastic'+str(n))
    if n==1:
        for name,x,length,r,c in [('Body',-.17,1.68,.44,'64DCE6'),('Base',-.99,.15,.46,'36B5CE'),('Label',-.23,.72,.45,'FFF1C5'),
                ('Stripe',-.43,.14,.465,red),('Shoulder',.74,.24,.34,'6CE2E4'),('Neck',.96,.24,.18,'8AE6E9'),('Cap',1.15,.2,.22,red)]:
            piece(name,c,(x,0,0),(length,2*r,2*r),'tube')
    else:
        piece('Can','F8B13E',(-.15,0,0),(1.56,.83,1.38))
        piece('Label','F9EAC0',(-.14,.42,0),(.76,.035,.83))
        piece('Stripe','338EA7',(-.15,.45,0),(.19,.035,.83))
        piece('Cap',red,(.78,0,-.41),(.32,.44,.44),'tube')
        for z in (.02,.57): piece('Handle','FFCD53',(.83,0,z),(.52,.27,.15))
        piece('Handle','FFCD53',(1.12,0,.3),(.16,.26,.71))
for n in (1,2):
    model('Scrap'+str(n))
    piece('Plate','657F97',(0,0,0),(2.06,.19,1.34))
    piece('Fold',silver,(-1.09,.18,0),(.46,.16,1.34),'box',Matrix.Rotation(-.78,3,'Z'))
    for z in (-.48,.48):
        band('Bolt',iron,.15,.11,.12,.73,z)
        band('Bolt','98C8D5',.21,.06,.04,.73,z)
    if n==1:
        piece('Rust','CE652E',(-.21,.104,0),(.38,.025,1.34))
        piece('Ridge',silver,(-.67,.15,0),(.125,.14,1.34))
    else:
        piece('Pipe',silver,(.04,.32,0),(2.34,.5,.5),'tube')
        for x in (-.98,1.1): piece('Band',iron,(x,.32,0),(.18,.58,.58),'tube')
        piece('Bore','243145',(1.22,.32,0),(.035,.38,.38),'tube')
for n in (1,2):
    model('Barrel'+str(n))
    for i in range(12):
        a=pi*i/6
        piece('Stave',[oak,'D98B43','BA662F','E09D53'][i%4],(.86*cos(a),0,-.86*sin(a)),(.18,2.26,.45),'box',Matrix.Rotation(a,3,'Y'))
    for y in (-.82,.82):
        band('Hoop',iron,y,1,.21)
        band('Edge',silver,y+.073,1.01,.04)
    band('Mark',red if n==1 else '3EBBB6',.21,.99,.23)
    band('Lid','EFAE62',1.13,.86,.14)
    for x in (-.35,.29): piece('LidSeam',oak,(x,1.205,0),(.036,.022,1.5))
    band('LidPlug',iron,1.224,.14,.053,.48,.23)
bpy.context.view_layer.update()
# Read actual mesh transforms from the scene. Preserve orientations, names and palette.
def numeric(n): return float(round(n,5)) if abs(n)>.000005 else 0
lines=['-- Generated from the Blender kit. Position, size and rotation in studs.','return {']
for name,(collection,center) in groups.items():
    lines.append('    '+name+'={')
    for o in collection.objects:
        pos,rot,size=o.matrix_world.decompose()
        pos=basis.transposed()@pos-center
        r=basis.transposed()@rot.to_matrix()
        vals=[*pos,*size,*(x for row in r for x in row)]
        assert min(size)>.009 and abs(r.determinant()-1)<.001
        fields=[o.name.split('.')[0],o['form'],o.data.materials[0].name,*map(numeric,vals)]
        lines.append('        {'+json.dumps(fields,separators=(',',':'))[1:-1]+'},')
    lines.append('    },')
lines.append('}')
(here.parent/'src'/'Forms.luau').write_text('\n'.join(lines)+'\n')
bpy.ops.object.select_all(action='DESELECT')
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(here/'Scavenging.blend'),compress=True)
bpy.ops.export_scene.gltf(filepath=str(here/'Scavenging.glb'),export_format='GLB',export_yup=True)
