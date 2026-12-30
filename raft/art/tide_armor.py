"""Run with blender -b -t 4 -P raft/art/tide_armor.py.
One R6-local part list and one surface print per set, shared by the rig and renderer.
"""
import bpy, math, random, json
from pathlib import Path
from mathutils import Matrix, Vector
root=Path(__file__).resolve().parent
bpy.ops.wm.read_factory_settings(use_empty=True)
sc=bpy.context.scene
bpy.context.preferences.filepaths.save_version=0
mats={}
def material(color,kind):
    if (color,kind) in mats: return mats[color,kind]
    m=bpy.data.materials.new(kind+' '+color)
    m.use_nodes=True
    nodes=m.node_tree.nodes
    bs=nodes['Principled BSDF']
    rgb=[(v/255)**2.2 for v in bytes.fromhex(color)]+[1]
    bs.inputs['Base Color'].default_value=rgb
    bs.inputs['Metallic'].default_value=.42 if kind=='Metal' else .06
    bs.inputs['Roughness'].default_value=.46 if kind=='Metal' else .72
    if kind=='Neon':
        bs.inputs['Emission Color'].default_value=rgb
        bs.inputs['Emission Strength'].default_value=.8
    elif kind not in ('Ink','Rig'):
        tex=nodes.new('ShaderNodeTexNoise')
        tex.inputs['Scale'].default_value={'Metal':54,'Fabric':95,'Slate':27}.get(kind,42)
        coords=nodes.new('ShaderNodeTexCoord')
        m.node_tree.links.new(coords.outputs['UV'],tex.inputs['Vector'])
        bump=nodes.new('ShaderNodeBump')
        bump.inputs['Strength'].default_value=.28
        bump.inputs['Distance'].default_value=.021
        m.node_tree.links.new(tex.outputs['Fac'],bump.inputs['Height'])
        m.node_tree.links.new(bump.outputs['Normal'],bs.inputs['Normal'])
    mats[color,kind]=m
    return m
axes=Matrix(((1,0,0),(0,0,-1),(0,1,0)))
def rotation(x,y,z):
    return Matrix.Rotation(math.radians(x),3,'X') @ Matrix.Rotation(math.radians(y),3,'Y') @ Matrix.Rotation(math.radians(z),3,'Z')
def mesh(name,point,size,angle,color,kind,shape='box'):
    if shape=='wedge':
        verts=[(-1,-1,-1),(1,-1,-1),(-1,-1,1),(1,-1,1),(-1,1,1),(1,1,1)]
        faces=[(0,1,3,2),(0,2,4),(1,5,3),(2,3,5,4),(0,4,5,1)]
    else:
        verts=[(-1,-1,-1),(1,-1,-1),(-1,-1,1),(1,-1,1),(-1,1,-1),(1,1,-1),(-1,1,1),(1,1,1)]
        faces=[(0,1,3,2),(4,6,7,5),(0,2,6,4),(1,5,7,3),(2,3,7,6),(0,4,5,1)]
    data=bpy.data.meshes.new(name)
    data.from_pydata([axes@Vector([a*b/2 for a,b in zip(v,size)]) for v in verts],[],faces)
    # Match SurfaceGui's front and back UV convention. Side walls use
    # their own box projection so metal grain continues over the bevel.
    uv=data.uv_layers.new(name='Plate')
    for poly in data.polygons:
        normal=axes.transposed()@poly.normal
        axis=max(range(3),key=lambda i:abs(normal[i]))
        for n in poly.loop_indices:
            x,y,z=verts[data.loops[n].vertex_index]
            u,w=[(z,y),(x,z),(x,y)][axis]
            if axis==2 and normal[2]>0: u=-u
            uv.data[n].uv=((u+1)*.5,(w+1)*.5)
    obj=bpy.data.objects.new(name,data)
    collection.objects.link(obj)
    obj.location=axes@point
    obj.rotation_euler=(axes@angle@axes.transposed()).to_euler()
    data.materials.append(material(color,kind))
    if kind!='Ink':
        bevel=obj.modifiers.new('Edge','BEVEL')
        bevel.width=min(.023,min(size)*.14)
        bevel.segments=2
    return obj
rig={'Head':(0,1.5,0),'Torso':(0,0,0),'Left Arm':(-1.5,0,0),'Right Arm':(1.5,0,0),'Left Leg':(-.5,-2,0),'Right Leg':(.5,-2,0)}
sets=[
 ('Iron',('IronHelm','Vest','IronLegs'),'101E30','345274','88ABC2','F5B54D','99331F','FFE184','Metal'),
 ('Coral',('CoralHelm','CoralMail','CoralLegs'),'0A2032','086263','1BCFA8','FFB76D','DD4053','A3FFDA','Slate'),
 ('Apex',('ApexHelm','ApexMail','ApexLegs'),'100D25','2D2257','7552D1','FFC266','92264F','44E4FF','Metal')]
parts,prints={},{}
for i,(name,keys,ink,body,light,trim,belt,gem,mat) in enumerate(sets):
    collection=bpy.data.collections.new(name)
    sc.collection.children.link(collection)
    base=Vector(((i-1)*6.25,3,0))
    yaw=rotation(0,-13,0)
    helm,chest,boots=keys
    for k in keys: parts[k]=[]
    for limb,loc in rig.items():
        size=(2,2,1) if limb=='Torso' else (1.16,1.12,1.12) if limb=='Head' else (1,2,1)
        mesh(limb,base+yaw@Vector(loc),size,yaw,'E9A469' if limb=='Head' or 'Arm' in limb else ink,'Rig')
    for a in [-1,1]:
        mesh('Eye',base+yaw@Vector((a*.19,1.48,-.57)),(.068,.143,.024),yaw,'271831','Rig')
    mesh('Mouth',base+yaw@Vector((0,1.26,-.57)),(.23,.045,.022),yaw,'271831','Rig')
    # Tangent-space marks in thousandths of each plate. Printed on both sides.
    pattern=[]
    for s in [-1,1]:
        def mark(x,y,w,h,tilt,col): pattern.append([500+s*x,y,w,h,s*tilt,col])
        for j in range(3):
            if i==0:
                mark(332,270+j*168,169,29,-18,ink)
                mark(332,287+j*168,165,12,-18,light)
                mark(449,173+j*323,27,48,0,trim)
            elif i==1:
                for x,y in [(390,184+j*197),(258,274+j*197)]:
                    mark(x-35,y,88,27,28,light)
                    mark(x+35,y,88,27,-28,gem if j==0 else light)
            else:
                mark(265+j*72,431+j*32,34,430-j*66,17,belt)
                mark(275+j*72,440+j*32,13,403-j*66,17,gem)
        # A double hem, fish-scale brocade and cut brass hawser motifs.
        if i==0:
            mark(399,725,116,29,0,light)
            mark(340,725,19,51,0,trim)
        elif i==1:
            mark(172,176,86,22,-42,gem)
            mark(215,252,86,23,42,trim)
        else:
            mark(428,212,64,115,27,trim)
            mark(389,203,26,128,28,ink)
        mark(224,815,414,42,-10,trim)
        mark(220,869,394,19,-10,ink)
    prints[name]=pattern
    # Narrow repeat for visor and greaves.
    prints[name+'Band']=[]
    for j in range(6):
        x=90+j*164
        prints[name+'Band'].append([x,480,75,315,(-12 if j%2 else 12) if i==1 else 15,light if i!=2 else belt])
        prints[name+'Band'].append([x-15,324,43,82,0,trim])
    def add(k,bone,tag,pos,size,col,kind=mat,angle=(0,0,0),form='box',paint=False):
        rot=rotation(*angle)
        p=base+yaw@(Vector(rig[bone])+Vector(pos))
        mesh(tag,p,size,yaw@rot,col,kind,form)
        if tag in ('Basin','Greave'): paint=name+'Band'
        elif paint: paint=name
        parts[k].append([bone,tag,form,kind,col,*pos,*size,*angle,paint or ''])
        if paint:
            for side in (-1,1):
                for j,(x,y,w,h,deg,c) in enumerate(prints[paint]):
                    o=Vector(((x/1000-.5)*size[0],(.5-y/1000)*size[1],side*(size[2]/2+.002+j*.0001)))
                    mesh('Inlay',p+yaw@rot@o,(w/1000*size[0],h/1000*size[1],.002),yaw@rot@rotation(0,0,-deg),c,'Ink')
    H,T='Head','Torso'
    # The three lineages use separate crowns and shoulder profiles.
    # Keep the face open and bind the waist scales to the corresponding leg.
    add(helm,H,'Basin',(0,.45,.04),(1.38,.45,1.37),body)
    add(helm,H,'Brow',(0,.25,-.035),(1.5,.09,1.52),trim)
    add(helm,H,'Nape',(0,-.04,.6),(1.36,.59,.19),ink)
    add(helm,H,'Nape trim',(0,-.3,.67),(1.45,.086,.22),trim)
    if i==0:
        add(helm,H,'Keel',(0,.71,.05),(.2,.14,1.38),trim)
        add(helm,H,'Peak',(0,.25,-.77),(1.56,.13,.54),light,angle=(-8,0,0))
        add(helm,H,'Horsehair',(0,.94,.34),(.19,.54,.96),belt,'Fabric',angle=(13,0,0),form='wedge')
    elif i==1:
        add(helm,H,'Shell',(0,.73,.13),(.55,.32,.81),light,angle=(0,0,45))
        add(helm,H,'Pearl',(0,.52,-.737),(.34,.34,.18),gem,'Neon',angle=(0,0,45))
    else:
        add(helm,H,'Dorsal',(0,1.015,.26),(.16,1.04,1.25),light,angle=(9,0,0),form='wedge')
        add(helm,H,'Dorsal ridge',(0,.97,.148),(.19,.085,1.65),trim,angle=(-31,0,0))
        add(helm,H,'Snout',(0,.405,-.67),(1.42,.41,.74),body,angle=(4,0,0),form='wedge')
        add(helm,H,'Nose',(0,.25,-.984),(1.44,.09,.2),trim)
    add(chest,T,'Gambeson',(0,0,0),(2.03,1.97,1.09),ink,'Fabric')
    add(chest,T,'Engraved cuirass',(0,.31,0),(2.08,1.06,1.23),body,paint=True)
    add(chest,T,'Collar',(0,.902,0),(1.93,.19,1.28),belt,'Fabric')
    add(chest,T,'Underplate',(0,-.295,0),(2.08,.19,1.156),body)
    add(chest,T,'Belt',(0,-.689,0),(2.16,.417,1.22),ink,'Fabric')
    for j in range(2):
        add(chest,T,'Wrapped sash',(0,-.54-.201*j,0),(2.19,.184,1.29+j*.04),belt,'Fabric',angle=(0,0,4-6*j))
    add(chest,T,'Knot',(.68,-.71,-.695),(.34,.34,.17),trim,angle=(0,0,45))
    add(chest,T,'Cord',(.68,-.71,-.79),(.18,.18,.07),ink,angle=(0,0,45))
    for side in [-1,1]:
        for j,(d,c,m) in enumerate([(.594,ink,mat),(.452,trim,'Metal'),(.27,gem,'Neon')]):
            add(chest,T,'Compass',(0,.345,side*(.666+j*.058)),(d*(1 if i==0 else .74),d,.086),c,m,angle=(0,0,45 if i!=2 else 28))
    for a,l in [(-1,'Left'),(1,'Right')]:
        arm,leg=l+' Arm',l+' Leg'
        add(helm,H,'Cheek',(a*.64,-.045,.08),(.185,.68,1.23),body,angle=(0,0,-a*9))
        add(helm,H,'Temple',(a*.632,-.04,-.57),(.132,.59,.16),trim,angle=(0,0,-a*9))
        add(chest,T,'Gorget',(a*.62,.725,-.659),(.97,.208,.142),light,angle=(0,0,a*18))
        add(chest,T,'Fillet',(a*.62,.614,-.732),(1.01,.059,.091),trim,angle=(0,0,a*18))
        add(chest,T,'Back scale',(a*.576,.5,.65),(.88,.53,.123),light,angle=(0,0,a*28),form='wedge')
        add(chest,T,'Fauld',(a*.535,-.128,-.636),(1.072,.104,.112),trim,angle=(0,0,a*11))
        add(chest,arm,'Sleeve',(0,.12,0),(1.024,1.795,1.024),ink,'Fabric')
        # Staggered lamellae and a flared cap instead of a straight box sleeve.
        tilt=[-8,16,23][i]
        add(chest,arm,'Lames',(a*.135,.39,0),(1.27,.275,1.23),ink,angle=(0,0,-a*10))
        add(chest,arm,'Braid',(a*.143,.515,0),(1.326,.09,1.31),trim,angle=(0,0,-a*10))
        add(chest,arm,'Shell',(a*.166,.746,0),(1.342,.421,1.349),body,angle=(0,0,-a*8))
        add(chest,arm,'Mantle',(a*.22,.994,0),(1.404,.376,1.438),light,angle=(0,0,a*tilt))
        add(chest,arm,'Mantle hem',(a*.227,.835,-.005),(1.45,.094,1.48),trim,angle=(0,0,a*tilt))
        add(chest,arm,'Bracer',(0,-.452,0),(1.086,.645,1.132),body)
        add(chest,arm,'Wrist braid',(0,-.73,0),(1.109,.116,1.166),trim)
        add(chest,arm,'Wrist scale',(a*.16,-.335,-.61),(.57,.488,.105),light,angle=(0,0,-a*32),form='wedge')
        add(boots,leg,'Boot',(a*.022,-.012,0),(1.023,1.94,1.083),ink,'Fabric')
        add(boots,leg,'Greave',(a*.037,-.359,-.537),(.91,.835,.19),body)
        add(boots,leg,'Toe',(a*.035,-.814,-.186),(.98,.32,.985),body)
        add(boots,leg,'Sabaton',(a*.036,-.883,-.14),(1.006,.098,1.128),trim)
        add(boots,leg,'Knee',(a*.038,.083,-.573),(.647,.573,.234),light,angle=(0,0,a*41))
        add(boots,leg,'Knee crest',(a*.038,.088,-.712),(.28,.292,.077),trim,angle=(0,0,45))
        add(boots,leg,'Anklet',(a*.016,-.55,0),(1.071,.088,1.287),trim)
        add(boots,leg,'Side plate',(a*.597,.595,0),(.2,.979,1.232),body,angle=(0,0,a*18))
        add(boots,leg,'Side hem',(a*.737,.16,0),(.228,.116,1.267),trim,angle=(0,0,a*18))
        add(boots,leg,'Tasset',(a*.28,.641,-.621),(.794,.55,.153),body,angle=(0,0,a*17))
        add(boots,leg,'Tasset hem',(a*.356,.4,-.644),(.823,.085,.174),trim,angle=(0,0,a*17))
        if i==0:
            add(helm,H,'Visor screw',(a*.708,.29,-.35),(.128,.3,.3),trim,angle=(45,0,0))
            add(chest,arm,'Edge',(a*.857,.971,0),(.104,.487,1.5),ink,angle=(0,0,-a*8))
            for j in [-1,1]:
                add(chest,arm,'Rivet',(a*.215+j*.35,.999-a*j*.055,-.74),(.136,.136,.09),trim,angle=(0,0,45))
            add(chest,arm,'Shield',(a*.569,-.275,.014),(.171,.862,.86),light,angle=(0,0,-a*13))
            add(boots,leg,'Sollerets',(a*.04,-.719,-.599),(.817,.121,.27),light)
        elif i==1:
            for bone,k,x,y in [(H,helm,.57,.674),(arm,chest,.444,1.28)]:
                add(k,bone,'Reef growth',(a*x,y,.109),(.212,.941,.262),belt,'Slate',angle=(0,0,-a*29))
                add(k,bone,'Branch',(a*(x+.263),y+.14,.109),(.176,.501,.226),'FF7856','Slate',angle=(0,0,-a*64))
                add(k,bone,'Tip',(a*(x+.47),y+.315,.109),(.141,.293,.184),trim,angle=(0,0,-a*12))
            add(chest,arm,'Pearl',(.14*a,.89,-.783),(.333,.333,.117),gem,'Neon',angle=(0,0,45))
            add(boots,leg,'Flipper',(a*.521,-.18,0),(.175,.828,.833),light,angle=(-24,0,-a*19),form='wedge')
            for j in range(2):
                add(chest,arm,'Fan',(a*(.69-.19*j),.91+j*.198,-.256),(.33,.48,.74),body if j else light,angle=(0,90*a,0),form='wedge')
        else:
            add(helm,H,'Predator eye',(a*.4,.435,-.817),(.426,.089,.151),gem,'Neon',angle=(0,0,a*17))
            add(helm,H,'Ivory',(a*.554,.056,-.931),(.132,.412,.224),'FFF0C5','Slate',angle=(180,90*a,0),form='wedge')
            add(helm,H,'Horn',(a*.704,.564,.314),(.34,.88,.67),trim,angle=(-27,0,-a*39),form='wedge')
            add(chest,arm,'Fin',(a*.628,1.338,0),(.846,.955,.641),body,angle=(0,90*a,0),form='wedge')
            add(chest,arm,'Fin ridge',(a*.936,1.365,0),(.09,1.01,.872),trim,angle=(0,0,-a*6))
            for j in range(3):
                add(chest,arm,'Serration',(a*(.65-j*.379),.818-j*.136,-.705),(.163,.429-j*.04,.32),'FFF1CB','Slate',angle=(180,90*a,0),form='wedge')
            add(chest,arm,'Predator eye',(a*.384,1.063,-.768),(.414,.089,.098),gem,'Neon',angle=(0,0,a*23))
            add(boots,leg,'Spur',(a*.519,-.11,.13),(.166,.611,.868),light,angle=(-12,0,-a*16),form='wedge')
    print(name,sum(len(parts[k]) for k in keys),'parts')
def lua(v):
    if isinstance(v,list): return '{'+','.join(lua(x) for x in v)+'}'
    if isinstance(v,dict): return '{\n'+',\n'.join(k+'='+lua(x) for k,x in v.items())+'\n}'
    return json.dumps(v)
(root.parent/'src'/'ArmorKit.luau').write_text('-- Generated from raft/art/tide_armor.py\nreturn '+lua({'parts':parts,'prints':prints}).replace('},{','},\n{')+'\n')
collection=sc.collection
mesh('Ground',Vector((0,-.21,0)),(200,.4,200),Matrix.Identity(3),'244768','Rig')
for x in (-6.25,0,6.25):
    bpy.ops.mesh.primitive_cylinder_add(vertices=12,radius=2.44,depth=.18,location=(x,0,-.09))
    bpy.context.object.data.materials.append(material('376080','Rig'))
def aim(o,p):
    o.rotation_euler=(Vector(p)-o.location).to_track_quat('-Z','Y').to_euler()
bpy.ops.object.camera_add(location=(0,29,9.1))
sc.camera=bpy.context.object
sc.camera.data.type='ORTHO'
sc.camera.data.ortho_scale=19.4
aim(sc.camera,(0,0,3))
for loc,power,size,rgb in [((-6,7,11),1700,7,(1,.92,.81)),((7,4,8),1150,6,(.72,.91,1)),((1,-4,9),2450,5,(.61,.92,1))]:
    bpy.ops.object.light_add(type='AREA',location=loc)
    light=bpy.context.object
    light.data.energy,light.data.size,light.data.color=power,size,rgb
    aim(light,(0,0,3))
sc.world=bpy.data.worlds.new('Studio')
sc.world.color=(.32,.42,.55)
sc.view_settings.view_transform='AgX'
sc.view_settings.look='AgX - Medium High Contrast'
sc.render.engine='CYCLES'
sc.cycles.samples=22
sc.cycles.use_denoising=False
sc.render.resolution_x,sc.render.resolution_y=1440,690
sc.render.image_settings.file_format='JPEG'
sc.render.filepath=str(root/'TideArmor.jpg')
bpy.ops.wm.save_as_mainfile(filepath=str(root/'TideArmor.blend'),compress=True)
bpy.ops.render.render(write_still=True)
