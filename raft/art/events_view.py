"""Render the original sites from actual game poses. Set FRAMES to a scratch directory for an eruption sequence."""
import os,sys
import bpy, math, subprocess
from mathutils import Matrix,Vector
from pathlib import Path
root=Path(__file__).resolve().parent
sys.path.insert(0,str(root))
from capture_events import replay
from collections import defaultdict
data=defaultdict(list)
for line in replay():
    n,j,a,tag,k,col,*rest=line.split('\t')
    if n=="frame": n=int(j)
    f=list(map(float,rest))
    data[n].append((tag,k,col,Vector(f[:3]),Vector(f[3:6]),Matrix([f[6:9],f[9:12],f[12:15]]),float(a)))
frames=os.getenv("FRAMES")
axes=Matrix(((1,0,0),(0,0,-1),(0,1,0)))
for name in ([os.environ['SITE']] if 'SITE' in os.environ else ['volcano'] if frames else ['ghost','supply','sabre','volcano']):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc=bpy.context.scene
    display=name=='sabre'
    mats={}
    def color(c):return tuple((v/255)**2.2 for v in bytes.fromhex(c))+(1,)
    def material(c,tag,alpha=0):
        opacity=round(1-alpha,1)
        kind='metal' if tag in ('Gilt','Latch','LidBand','LidWing','Bolt') else 'glow' if tag in ('Glow','Crystal','CutStone') else 'sea' if tag=='Sea' else 'matte'
        if (kind,c,opacity) in mats:return mats[kind,c,opacity]
        m=bpy.data.materials.new(c)
        m.use_nodes=True
        nodes=m.node_tree.nodes
        bs=nodes['Principled BSDF']
        bs.inputs['Base Color'].default_value=color(c)
        bs.inputs['Alpha'].default_value=opacity
        bs.inputs['Roughness'].default_value=.33 if kind=='metal' else .62
        if kind=='metal':bs.inputs['Metallic'].default_value=.53
        if kind=='glow':
            bs.inputs['Emission Color'].default_value=color(c)
            bs.inputs['Emission Strength'].default_value=1.8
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
        mats[kind,c,opacity]=m
        return m
    V=[]; F=[]; ids=[]
    def shape(tag,k,col,center,size,rot,alpha=0):
        if k=='sphere':
            verts=[(math.cos(u)*math.cos(j*math.pi/6),math.sin(u),math.cos(u)*math.sin(j*math.pi/6))
                   for u in [-math.pi/2+l*math.pi/8 for l in range(9)] for j in range(12)]
            faces=[(l*12+i,l*12+12+i,l*12+12+(i+1)%12,l*12+(i+1)%12) for l in range(8) for i in range(12)]
        elif k=='wedge':
            verts=[(x,y,z) for x in (-1,1) for y,z in [(-1,-1),(-1,1),(1,1)]]
            faces=[(0,1,2),(5,4,3),(0,3,4,1),(1,4,5,2),(2,5,3,0)]
        elif k=='tube':
            verts=[(x,math.cos(j*math.pi/6),math.sin(j*math.pi/6)) for x in (-1,1) for j in range(12)]
            faces=[tuple(reversed(range(12))),tuple(range(12,24))]+[(i,(i+1)%12,(i+1)%12+12,i+12) for i in range(12)]
        else:
            verts=[(x,y,z) for x in (-1,1) for y in (-1,1) for z in (-1,1)]
            faces=[(0,1,3,2),(4,6,7,5),(0,4,5,1),(2,3,7,6),(0,2,6,4),(1,5,7,3)]
        base=len(V)
        mat=material(col,tag,alpha)
        idx=list(mats.values()).index(mat)
        V.extend(axes@(center+rot@Vector([a*b/2 for a,b in zip(size,v)])) for v in verts)
        for face in faces:
            F.append([j+base for j in face]);ids.append(idx)
    for row in data[name]:shape(*row)
    if name=='volcano' and not frames:
        for row in data[89]:shape(*row)
    me=bpy.data.meshes.new(name)
    me.from_pydata(V,[],F)
    for m in mats.values():me.materials.append(m)
    me.polygons.foreach_set('material_index',ids)
    ob=bpy.data.objects.new(name,me)
    sc.collection.objects.link(ob)
    if display:
        b=ob.modifiers.new('Edges','BEVEL');b.width=.028;b.segments=2
    bpy.ops.mesh.primitive_plane_add(size=3500)
    bpy.context.object.data.materials.append(material('12213A' if display else ('0D4355' if name=='ghost' else '108EB2'),'Base' if display else 'Sea'))
    def aim(o,p):o.rotation_euler=(Vector(p)-o.location).to_track_quat('-Z','Y').to_euler()
    views={
        'volcano':((145,0,60),(-450,-155,315),398),
        'ghost':((11,0,15),(-64,-28,36),64),
        'supply':((0,0,5.4),(-26,10,9),23),
        'sabre':((0,0,1.65),(3,12,2),7.9)}
    focus,loc,zoom=views[name]
    bpy.ops.object.camera_add(location=loc)
    sc.camera=bpy.context.object
    sc.camera.data.type='ORTHO'
    sc.camera.data.clip_end=2500
    sc.camera.data.ortho_scale=zoom
    aim(sc.camera,focus)
    if display:
        sc.camera.rotation_euler.rotate_axis('Z',.78)
        bpy.data.objects['Plane'].hide_render=True
    sc.world=bpy.data.worlds.new('Sky')
    sc.world.color=(.035,.075,.12) if name=='ghost' else (.027,.042,.08) if display else (.32,.42,.66)
    bpy.ops.object.light_add(type='SUN',location=(-240,330,540))
    sun=bpy.context.object;sun.data.energy=1.94 if name=='ghost' else 3.2
    sun.data.angle=.16;sun.data.color=(1,.88,.71);aim(sun,(40,0,0))
    if name=='ghost':
        for pos in [(1,6,7),(0,-9,8),(3,-3,23)]:
            bpy.ops.object.light_add(type='POINT',location=pos)
            lt=bpy.context.object.data
            lt.color=(.15,1,.78);lt.energy=1900;lt.shadow_soft_size=3
    if name=='volcano':
        bpy.ops.object.light_add(type='POINT',location=(179,0,99))
        lt=bpy.context.object.data
        lt.color=(1,.14,.018);lt.energy=260000;lt.shadow_soft_size=12
    if display:
        for loc in [(1,-2,7),(-3,6,9)]:
            bpy.ops.object.light_add(type='AREA',location=loc)
            light=bpy.context.object
            light.data.energy=1400;light.data.size=13;aim(light,focus)
    sc.view_settings.view_transform='AgX'
    sc.view_settings.look='AgX - Medium High Contrast'
    sc.render.engine='CYCLES'
    sc.cycles.samples=3 if frames else 12
    sc.cycles.max_bounces=3
    sc.cycles.use_denoising=False
    sc.render.resolution_x,sc.render.resolution_y=(864,540) if frames else (1440,1024 if name in ('sabre','ghost') else 924)
    sc.render.image_settings.file_format='JPEG'
    sc.render.image_settings.quality=93
    sc.use_nodes=True
    nt=sc.node_tree
    glare=nt.nodes.new('CompositorNodeGlare')
    glare.glare_type='FOG_GLOW';glare.quality='HIGH';glare.size=7;glare.mix=-.8;glare.threshold=1
    nt.links.new(nt.nodes.get('Render Layers').outputs['Image'],glare.inputs['Image'])
    nt.links.new(glare.outputs['Image'],nt.nodes.get('Composite').inputs['Image'])
    if frames:
        sc.render.use_persistent_data=True
        sc.render.fps=16
        current=None
        for j in range(241):
            if current:
                old=current.data
                bpy.data.objects.remove(current,do_unlink=True)
                bpy.data.meshes.remove(old)
            V=[]; F=[]; ids=[]
            for row in data[j]:shape(*row)
            me=bpy.data.meshes.new('Blast')
            me.from_pydata(V,[],F)
            for m in mats.values():me.materials.append(m)
            me.polygons.foreach_set('material_index',ids)
            current=bpy.data.objects.new("Blast",me)
            sc.collection.objects.link(current)
            q=j/240
            sc.camera.location=(-450,-278+q*230,315+q*68)
            sc.camera.data.ortho_scale=396-46*math.sin(q*math.pi)
            aim(sc.camera,(146,0,51+10*math.sin(q*math.pi)))
            lt.energy=52000+350000*min(1,(j+10)/54,(260-j)/80)
            sc.render.filepath=str(Path(frames)/('%04d.jpg'%j))
            bpy.ops.render.render(write_still=True)
    else:
        sc.render.filepath=str(root/({'volcano':'Brasa','supply':'Market','ghost':'Eclipse','sabre':'Sunbrand'}[name]+'.jpg'))
        bpy.ops.render.render(write_still=True)
