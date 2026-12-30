"""blender -b -t 5 --python-exit-code 1 -P raft/art/highlands_view.py (Luau CLI on PATH)."""
import bpy, math, subprocess
from mathutils import Matrix,Vector
from pathlib import Path
root=Path(__file__).resolve().parent
data=subprocess.check_output(['luau',str(root/'highlands_view.luau')],text=True).splitlines()
axes=Matrix(((1,0,0),(0,0,-1),(0,1,0)))
for name in ['Needles','Sundial','Coffers']:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc=bpy.context.scene
    display=name=='Coffers'
    mats={}
    def color(c):return tuple((v/255)**2.2 for v in bytes.fromhex(c))+(1,)
    def material(c,tag):
        kind='metal' if tag in ('Gilt','Latch','LidBand','LidWing','Bolt') else 'glow' if tag in ('Crystal','CutStone') else 'sea' if tag=='Sea' else 'matte'
        if (kind,c) in mats:return mats[kind,c]
        m=bpy.data.materials.new(c)
        m.use_nodes=True
        nodes=m.node_tree.nodes
        bs=nodes['Principled BSDF']
        bs.inputs['Base Color'].default_value=color(c)
        bs.inputs['Roughness'].default_value=.33 if kind=='metal' else .62
        if kind=='metal':bs.inputs['Metallic'].default_value=.53
        if kind=='glow':
            bs.inputs['Emission Color'].default_value=color(c)
            bs.inputs['Emission Strength'].default_value=1.3
        if kind=='sea':
            tex=nodes.new('ShaderNodeTexNoise')
            tex.inputs['Scale'].default_value=.27
            coords=nodes.new('ShaderNodeTexCoord')
            m.node_tree.links.new(coords.outputs['Object'],tex.inputs['Vector'])
            bump=nodes.new('ShaderNodeBump')
            bump.inputs['Strength'].default_value=.32
            bump.inputs['Distance'].default_value=.23
            bs.inputs['Roughness'].default_value=.36
            m.node_tree.links.new(tex.outputs['Fac'],bump.inputs['Height'])
            m.node_tree.links.new(bump.outputs['Normal'],bs.inputs['Normal'])
        mats[kind,c]=m
        return m
    V=[]; F=[]; ids=[]
    def shape(tag,k,col,center,size,rot):
        if k=='wedge':
            verts=[(x,y,z) for x in (-1,1) for y,z in [(-1,-1),(-1,1),(1,1)]]
            faces=[(0,1,2),(5,4,3),(0,3,4,1),(1,4,5,2),(2,5,3,0)]
        elif k=='tube':
            verts=[(x,math.cos(j*math.pi/6),math.sin(j*math.pi/6)) for x in (-1,1) for j in range(12)]
            faces=[tuple(reversed(range(12))),tuple(range(12,24))]+[(i,(i+1)%12,(i+1)%12+12,i+12) for i in range(12)]
        else:
            verts=[(x,y,z) for x in (-1,1) for y in (-1,1) for z in (-1,1)]
            faces=[(0,1,3,2),(4,6,7,5),(0,4,5,1),(2,3,7,6),(0,2,6,4),(1,5,7,3)]
        base=len(V)
        mat=material(col,tag)
        idx=list(mats.values()).index(mat)
        V.extend(axes@(center+rot@Vector([a*b/2 for a,b in zip(size,v)])) for v in verts)
        for face in faces:
            F.append([j+base for j in face]);ids.append(idx)
    for line in data:
        n,x,y,z,yaw,scale,tag,k,col,*rest=line.split('\t')
        if name!=n:continue
        r=list(map(float,rest))
        q=Matrix.Rotation(math.radians(float(yaw)),3,'Y')
        center=Vector(tuple(map(float,(x,y,z))))+q@Vector(r[:3])*float(scale)
        shape(tag,k,col,center,Vector(r[3:6])*float(scale),q@Matrix([r[6:9],r[9:12],r[12:15]]))
    me=bpy.data.meshes.new(name)
    me.from_pydata(V,[],F)
    for m in mats.values():me.materials.append(m)
    me.polygons.foreach_set('material_index',ids)
    ob=bpy.data.objects.new(name,me)
    sc.collection.objects.link(ob)
    if display:
        b=ob.modifiers.new('Edges','BEVEL');b.width=.028;b.segments=2
    bpy.ops.mesh.primitive_plane_add(size=3500)
    bpy.context.object.data.materials.append(material('1B3956' if display else '108EB2','Base' if display else 'Sea'))
    def aim(o,p):o.rotation_euler=(Vector(p)-o.location).to_track_quat('-Z','Y').to_euler()
    focus=(0,0,1.43) if display else (158 if name=='Needles' else 198,0,12)
    bpy.ops.object.camera_add(location=(0,33,13) if display else (-380,215,327))
    sc.camera=bpy.context.object
    sc.camera.data.type='ORTHO'
    sc.camera.data.clip_end=2500
    sc.camera.data.ortho_scale=28 if display else (419 if name=='Needles' else 458)
    aim(sc.camera,focus)
    sc.world=bpy.data.worlds.new('Sky')
    sc.world.color=(.49,.62,.91)
    bpy.ops.object.light_add(type='SUN',location=(-240,330,540))
    sun=bpy.context.object;sun.data.energy=3.5
    sun.data.angle=.16;sun.data.color=(1,.88,.71);aim(sun,(40,0,0))
    if display:
        for loc in [(1,-2,7),(-3,6,9)]:
            bpy.ops.object.light_add(type='AREA',location=loc)
            light=bpy.context.object
            light.data.energy=1400;light.data.size=13;aim(light,focus)
    sc.view_settings.view_transform='AgX'
    sc.view_settings.look='AgX - Medium High Contrast'
    sc.render.engine='CYCLES'
    sc.cycles.samples=18
    sc.cycles.use_denoising=False
    sc.render.resolution_x,sc.render.resolution_y=1440,360 if display else 878
    sc.render.image_settings.file_format='JPEG'
    sc.render.image_settings.quality=91
    sc.render.filepath=str(root/(name+'.jpg'))
    bpy.ops.render.render(write_still=True)
