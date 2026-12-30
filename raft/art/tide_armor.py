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
 ('Iron',('IronHelm','Vest','IronLegs'),'18253B','416184','9DCADF','FFB13A','96371F','FFF1B9','Metal'),
 ('Coral',('CoralHelm','CoralMail','CoralLegs'),'0B2139','0D696F','25C7AA','FF6554','822451','C5FFE2','Slate'),
 ('Apex',('ApexHelm','ApexMail','ApexLegs'),'100F27','24203F','6955AB','FFC673','B42137','FF4C23','Metal')]
parts,prints={},{}
for i,(name,keys,ink,body,light,trim,belt,gem,mat) in enumerate(sets):
    collection=bpy.data.collections.new(name)
    sc.collection.children.link(collection)
    base=Vector(((i-1)*5.5,3,0))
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
    add(helm,H,'Basin',(0,.44,.04),(1.36,.46,1.37),body)
    add(helm,H,'Brow',(0,.26,-.04),(1.46,.12,1.56),trim)
    add(helm,H,'Crest',(0,.54,-.69),(.36,.36,.1),ink,angle=(0,0,45))
    add(helm,H,'Stone',(0,.54,-.76),(.23,.23,.09),gem,'Neon',angle=(0,0,45))
    add(helm,H,'Neck guard',(0,-.04,.59),(1.38,.57,.21),ink)
    add(helm,H,'Neck rim',(0,-.28,.69),(1.4,.08,.06),light)
    add(helm,H,'Neck clasp',(0,-.02,.705),(.22,.22,.06),trim,angle=(0,0,45))
    if i==2:
        add(helm,H,'Crown fin',(0,.95,.17),(.23,.93,1.07),light,angle=(16,0,0),form='wedge')
        add(helm,H,'Fin edge',(0,.84,.22),(.25,.17,1.19),belt,angle=(-26,0,0))
    elif i==0:
        add(helm,H,'Keel',(0,.69,.02),(.19,.16,1.31),light)
        add(helm,H,'Visor',(0,.22,-.71),(1.62,.12,.46),body,angle=(-9,0,0))
        add(helm,H,'Visor edge',(0,.184,-.936),(1.64,.073,.056),trim)

    add(chest,T,'Gambeson',(0,0,0),(2.018,1.95,1.075),ink,'Fabric')
    add(chest,T,'Engraved cuirass',(0,.34,0),(2.08,1.04,1.23),body,paint=True)
    add(chest,T,'Collar',(0,.9,0),(1.89,.18,1.26),light)
    add(chest,T,'Waistplate',(0,-.34,0),(2.04,.29,1.17),body if i==2 else light)
    if i==0:
        for j in range(2):
            add(chest,T,'Leather baldric',(-.64+j*1.28,.25,-.648),(.16,1.36,.085),belt,'Fabric',angle=(0,0,(-1 if j else 1)*22))
            add(chest,T,'Loop',(-.63+j*1.26,.23,-.701),(.234,.128,.083),trim,angle=(0,0,(-1 if j else 1)*22))
    if i==2:
        add(chest,T,'Storm collar',(0,.83,0),(2.11,.24,1.4),belt,'Fabric',angle=(0,0,-5))
        add(chest,T,'Scarf knot',(.76,.67,-.711),(.31,.45,.22),belt,'Fabric',angle=(0,0,33))
    add(chest,T,'Sash',(0,-.71,0),(2.12,.35,1.23),belt,'Fabric')
    add(chest,T,'Buckle',(0,-.7,-.65),(.46,.32,.13),trim,'Metal')
    add(chest,T,'Lock',(0,-.7,-.73),(.26,.15,.08),ink)
    for side in (-1,1):
        for j,(d,c,m) in enumerate([(.61,ink,mat),(.49,trim,'Metal'),(.34,light,mat),(.19,gem,'Neon')]):
            if i and side==1 and j==2: continue
            add(chest,T,'Rose',(0,.4,side*(.63+j*.044)),(d*(1.28 if i==1 else .7 if i==2 else 1),d,.085),c,m,angle=(0,0,45 if i!=2 else 21))
    for a,l in [(-1,'Left'),(1,'Right')]:
        arm,leg=l+' Arm',l+' Leg'
        add(helm,H,'Cheek',(a*.62,-.045,.04),(.18,.63,1.23),body,angle=(0,0,-a*5))
        add(helm,H,'Temple',(a*.67,-.045,-.51),(.13,.56,.17),light)
        add(chest,arm,'Lames',(a*.09,.53,0),(1.16,.63,1.22),ink,angle=(0,0,-a*10))
        add(chest,arm,'Braid',(a*.15,.62,0),(1.25,.13,1.31),trim,angle=(0,0,-a*12))
        add(chest,arm,'Pauldron',(a*.12,.88,0),(1.24,.41,1.34),body,angle=(0,0,-a*12))
        add(chest,arm,'Wing',(a*.15,1.09,0),(1.17,.19,1.29),light,angle=(0,0,-a*(8+6*i)))
        if i==0:
            add(chest,arm,'Vambrace',(a*.25,-.36,-.546),(.42,.46,.115),light,angle=(0,0,-12*a))
            add(boots,leg,'Sabaton',(a*.03,-.81,-.61),(.95,.101,.3),trim,angle=(0,0,a*6))
        elif i==1:
            add(chest,T,'Conch fan',(a*.36,.47,-.664),(.2,.75,.11),light,angle=(0,0,-a*58),form='wedge')
            add(boots,leg,'Flipper',(a*.48,-.31,0),(.215,.79,.71),light,angle=(-28,0,-a*22),form='wedge')
        else:
            add(helm,H,'Gill',(a*.676,.51,.32),(.34,.52,.85),belt,angle=(-19,0,-a*35),form='wedge')
        add(chest,arm,'Bracer',(0,-.43,0),(1.058,.63,1.071),body)
        add(chest,arm,'Wrist braid',(0,-.72,0),(1.078,.12,1.09),trim)
        add(boots,leg,'Boot',(a*.022,-.36,0),(1.022,1.23,1.1),ink,'Fabric')
        add(boots,leg,'Greave',(a*.04,-.31,-.521),(.88,.92,.19),body)
        add(boots,leg,'Toe',(a*.03,-.79,-.19),(.99,.34,.96),light)
        add(boots,leg,'Knee',(a*.04,.14,-.56),(.71,.61,.22),body if i==0 else light,angle=(0,0,27 if i==1 else 45))
        add(boots,leg,'Seal',(a*.04,.14,-.69),(.37,.37,.09),trim,angle=(0,0,45))
        add(boots,leg,'Anklet',(a*.026,-.54,0),(1.047,.105,1.29),trim)
        add(boots,leg,'Heel guard',(a*.045,-.12,.563),(.8,.31,.078),body,angle=(0,0,a*11))
        add(boots,leg,'Heel pin',(a*.05,-.12,.61),(.14,.14,.05),trim,angle=(0,0,45))
        if i:
            add(boots,leg,'Hip scale',(a*.566,.42,0),(.153,.84,1.19),body,angle=(0,0,a*12))
            add(boots,leg,'Hip braid',(a*.644,.064,0),(.17,.117,1.201),trim,angle=(0,0,a*12))
        if i==0:
            for j in [-1,1]:
                add(chest,arm,'Rivet',(a*.15+j*.3,.88-a*j*.06,-.69),(.114,.114,.07),trim,angle=(0,0,45))
            add(helm,H,'Band',(a*.33,.47,-.66),(.28,.063,.092),light)
        elif i==1:
            for bone,k,x,y in [(H,helm,.55,.78),(arm,chest,.4,1.25)]:
                add(k,bone,'Coral branch',(a*x,y,0),(.19,.82,.26),trim,'Slate',angle=(0,0,-a*26))
                add(k,bone,'Coral bud',(a*(x+.26),y+.08,0),(.17,.44,.23),trim,'Slate',angle=(0,0,-a*64))
                add(k,bone,'Coral tip',(a*(x+.48),y+.23,0),(.14,.25,.19),gem,'Neon',angle=(0,0,-a*13))
            add(chest,arm,'Pearl',(.13*a,.8,-.68),(.29,.29,.12),gem,'Neon',angle=(0,0,45))
        else:
            add(chest,arm,'Shark fin',(a*.48,1.32,0),(.84,.82,.63),light,angle=(0,90*a,0),form='wedge')
            for j in range(3):
                add(chest,arm,'Fang',(a*(.51-j*.35),.58+j*.07,-.69),(.27,.51,.2),'FFEAC2','Slate',angle=(180,90,0),form='wedge')
            add(helm,H,'Fang',(a*.47,.056,-.715),(.23,.55,.23),'FFEAC2','Slate',angle=(180,90,0),form='wedge')
            add(boots,leg,'Spur',(a*.52,.08,.16),(.13,.52,.76),light,form='wedge')
    print(name,sum(len(parts[k]) for k in keys),'parts')
def lua(v):
    if isinstance(v,list): return '{'+','.join(lua(x) for x in v)+'}'
    if isinstance(v,dict): return '{\n'+',\n'.join(k+'='+lua(x) for k,x in v.items())+'\n}'
    return json.dumps(v)
(root.parent/'src'/'ArmorKit.luau').write_text('-- Generated from raft/art/tide_armor.py\nreturn '+lua({'parts':parts,'prints':prints}).replace('},{','},\n{')+'\n')
collection=sc.collection
mesh('Ground',Vector((0,-.21,0)),(200,.4,200),Matrix.Identity(3),'244768','Rig')
for x in (-5.5,0,5.5):
    bpy.ops.mesh.primitive_cylinder_add(vertices=12,radius=2.44,depth=.18,location=(x,0,-.09))
    bpy.context.object.data.materials.append(material('376080','Rig'))
def aim(o,p):
    o.rotation_euler=(Vector(p)-o.location).to_track_quat('-Z','Y').to_euler()
bpy.ops.object.camera_add(location=(0,29,9.1))
sc.camera=bpy.context.object
sc.camera.data.type='ORTHO'
sc.camera.data.ortho_scale=17.75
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
sc.cycles.samples=38
sc.cycles.use_denoising=False
sc.render.resolution_x,sc.render.resolution_y=1440,690
sc.render.image_settings.file_format='JPEG'
sc.render.filepath=str(root/'TideArmor.jpg')
bpy.ops.wm.save_as_mainfile(filepath=str(root/'TideArmor.blend'),compress=True)
bpy.ops.render.render(write_still=True)
