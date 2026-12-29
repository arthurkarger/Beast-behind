"""Blender 4.3. Author in studs, bake bone deformation matrices for native Roblox parts."""
import bpy, math, random, json, sys
from mathutils import Vector as V, Matrix as M, Euler
from pathlib import Path
from math import sin,cos,pi,radians as rad
root=Path(__file__).resolve().parent
bpy.ops.wm.read_factory_settings(use_empty=True)
sc=bpy.context.scene
sc.render.fps=24
sc.frame_end=24
C=M.Rotation(pi/2,4,'X')
models={}; rigs={}; parts={}; materials={}; rng=random.Random(722)
def color(c): return tuple((n/255)**2.2 for n in bytes.fromhex(c))+(1,)
# Small seamless, painted mottling atlas shared between the Blender UVs and
# the close-range Roblox mesh templates. Values are stored as sRGB bytes.
atlas=bpy.data.images.new('Lagoon | colour wash',width=64,height=64)
texels=[]
for y in range(64):
    for x in range(64):
        u,w=x*pi/32,y*pi/32
        band=sin(4*w+1.32*sin(u*2)+.92*cos(4*u+w))
        spot=cos(8*u+2*sin(3*w))*sin(6*w+.65*sin(u))
        b=round(231+8*band+6*spot+2*sin(19*w+11*u)+(11 if spot>.83 else 0)-14*(band<-.8))
        texels.append(min(b,255))
atlas.pixels=[f for b in texels for f in (b/255,b/255,b/255,1)]
atlas.pack()
unit={}
def mat(c,m):
    if (c,m) in materials:return materials[c,m]
    a=bpy.data.materials.new(m+' '+c);materials[c,m]=a
    a.use_nodes=True;a.diffuse_color=color(c)
    tree=a.node_tree;bs=tree.nodes.get('Principled BSDF')
    bs.inputs['Roughness'].default_value=.72
    uv=tree.nodes.new('ShaderNodeTexCoord')
    n=tree.nodes.new('ShaderNodeTexImage');n.image=atlas
    tree.links.new(uv.outputs['UV'],n.inputs[0])
    ramp=tree.nodes.new('ShaderNodeValToRGB')
    for el,f in zip(ramp.color_ramp.elements,(.24,1.08)):el.color=tuple(v*f for v in color(c)[:3])+(1,)
    tree.links.new(n.outputs[0],ramp.inputs[0]);tree.links.new(ramp.outputs[0],bs.inputs['Base Color'])
    if m=='Neon':
        bs.inputs['Emission Color'].default_value=color(c);bs.inputs['Emission Strength'].default_value=.72
    return a
def begin(name,bones=()):
    global key,rig
    key=name;parts[key]=[];models[key]=dict(parts=[],poses=[])
    arm=bpy.data.armatures.new(name)
    rig=bpy.data.objects.new(name,arm);sc.collection.objects.link(rig);rigs[key]=rig
    bpy.context.view_layer.objects.active=rig
    bpy.ops.object.mode_set(mode='EDIT')
    for tag,parent,p in [('Spine',None,(0,0,0))]+list(bones):
        b=arm.edit_bones.new(tag);b.head=C@V(p);b.tail=b.head+V((0,.4,0))
        if parent:b.parent=arm.edit_bones[parent]
    bpy.ops.object.mode_set(mode='OBJECT')
    for i in range(13):
        t=i*pi/6
        for b in rig.pose.bones:
            s=1 if b.name.endswith('R') else -1
            a,beta,g=0,0,0
            if b.name=='Spine':beta=2*sin(t-.65) if key in ('Dolphin','Whale','Turtle','Gull','Ray') else 0
            elif b.name=='Tail':a=15*sin(t)
            elif b.name=='Fluke':a=22*sin(t-.85)
            elif b.name=='Rudder':beta=32*sin(t-.52)
            elif b.name.startswith('Wing'):g=s*(8+31*sin(t));a=7*cos(t)
            elif b.name.startswith('Tip'):g=s*(-15+19*sin(t-.96));beta=s*(6+8*cos(t))
            elif b.name.startswith('Fin'):g=s*(12*sin(t-.33)-7);beta=9*s*cos(t)
            elif b.name=='Neck':a=5*sin(t-.42);beta=7*cos(t)
            elif b.name=='Stem':g=6*sin(t);a=4*cos(t)
            elif b.name=='Crown':g=9*sin(t-.8);a=7*cos(t-.9)
            b.rotation_mode='QUATERNION'
            b.rotation_quaternion=(C@Euler(tuple(map(rad,(a,beta,g)))).to_matrix().to_4x4()@C.inverted()).to_quaternion()
            b.keyframe_insert('rotation_quaternion',frame=1+2*i)
    for f in range(1,25,2):
        sc.frame_set(f);pose=[]
        for b in rig.pose.bones:
            m=C.inverted()@b.matrix@b.bone.matrix_local.inverted()@C
            q=m.to_quaternion()
            pose.append([*m.translation,q.x,q.y,q.z,q.w])
        models[key]['poses'].append(pose)
    if not bones:models[key]['poses']=[]
    sc.frame_set(1)
def piece(shape,p,size,c,ang=(0,0,0),joint='Spine',material='Marble',lod=1,name=None):
    # Rotation and dimensions remain in the part's own right-handed frame.
    R=ang if isinstance(ang,M) else Euler(tuple(map(rad,ang)),'XYZ').to_matrix()
    if shape=='oval': bpy.ops.mesh.primitive_uv_sphere_add(segments=16,ring_count=10,radius=.5)
    elif shape=='tube':
        bpy.ops.mesh.primitive_cylinder_add(vertices=14,radius=.5,depth=1)
        bpy.context.object.data.transform(M.Rotation(pi/2,4,'Y'))
    elif shape=='wedge':
        mesh=bpy.data.meshes.new('Keel')
        mesh.from_pydata([(x,y,z) for x in (-.5,.5) for y,z in [(-.5,-.5),(-.5,.5),(.5,.5)]],[],[(0,1,2),(5,4,3),(0,3,4,1),(1,4,5,2),(2,5,3,0)])
        obj=bpy.data.objects.new('Keel',mesh);sc.collection.objects.link(obj);bpy.context.view_layer.objects.active=obj
        uv=mesh.uv_layers.new()
        for face in mesh.polygons:
            drop=max(range(3),key=lambda i:abs(face.normal[i]))
            for l in face.loop_indices:uv.data[l].uv=[.5+x for i,x in enumerate(mesh.vertices[mesh.loops[l].vertex_index].co) if i!=drop]
    else:bpy.ops.mesh.primitive_cube_add(size=1)
    o=bpy.context.object;o.name=key+' '+joint+' '+c
    if shape not in unit:
        o.data.calc_loop_triangles()
        uv=o.data.uv_layers.active
        vertices=[list(v.co) for v in o.data.vertices]
        faces=[]
        for tri in o.data.loop_triangles:
            faces.append([j+1 for j in tri.vertices]+[n for l in tri.loops for n in (uv.data[l].uv.x,1-uv.data[l].uv.y)])
        unit[shape]=[vertices,faces]
    o.data.materials.append(mat(c,material))
    o.data.transform(C@M.Translation(V(p))@R.to_4x4()@M.Diagonal((*size,1)))
    o.parent=rig
    o.vertex_groups.new(name=joint).add(list(range(len(o.data.vertices))),1,'REPLACE')
    o.modifiers.new('Skin','ARMATURE').object=rig
    if shape=='box':
        bevel=o.modifiers.new('Edge wear','BEVEL');bevel.width=min(.036,min(size)*.13);bevel.segments=1
    parts[key].append(o)
    row=[name or material,shape,c,*p,*size,*[v for r in R for v in r]]
    if key!='Bed':row.extend([list(rig.pose.bones.keys()).index(joint)+1,lod])
    models[key]['parts'].append(row)
def oval(*args,**kwargs):piece('oval',*args,**kwargs)
def box(*args,**kwargs):piece('box',*args,**kwargs)
def wedge(*args,**kwargs):piece('wedge',*args,**kwargs)
def stem(a,b,r,c,joint='Spine',material='LeafyGrass',lod=1):
    a,b=V(a),V(b);d=b-a
    piece('tube',(a+b)*.5,(d.length+r*.4,r,r),c,d.to_track_quat('X','Z').to_matrix(),joint,material,lod)
def eye(x,y,z,r):
    for s in (-1,1):
        oval((s*x,y,z),(r*.76,r,r),'102339')
        oval((s*(x+r*.29),y+r*.16,z-r*.17),(r*.26,)*3,'FFFEE1',lod=2)
for whale in (False,True):
    begin('Whale' if whale else 'Dolphin',[('Tail','Spine',(0,0,1.02)),('Fluke','Tail',(0,-.14,2.61))]+[('Fin'+s,'Spine',(i*.59,-.29,-.62)) for s,i in [('L',-1),('R',1)]])
    back,side,foam=('263951','3C5570','ADCECA') if whale else ('32658D','58A2BE','D5F4E7')
    oval((0,.02,-.24),(1.92 if whale else 1.39,1.87 if whale else 1.39,4.59),back)
    oval((0,-.14,-.59),(1.97 if whale else 1.43,1.45 if whale else 1.07,4.1),side)
    oval((0,-.38,-.61),(1.85 if whale else 1.31,1.26 if whale else .94,4.03),foam)
    if whale:
        oval((0,.02,-1.76),(1.93,1.55,2.96),back)
        oval((0,-.42,-1.83),(1.89,1.17,2.91),foam)
        for i in range(-3,4):
            oval((.185*i,-.972+.015*i*i,-1.61),(.044,.081,2.06-.08*abs(i)),'55758B',(-3,0,0),lod=2)
        for s in [-1,1]:
            oval((s*.69,-.17,-2.37),(.071,.083,1.46),'172E47',(0,s*26,0))
            for i in range(5):oval((s*(.91-.036*i),.19+.07*sin(i*8),-2.04-i*.155),(.089,.1,.11),'7B97A3',lod=2)
        eye(.958,.009,-1.68,.124)
        for s in [-1,1]:oval((s*.083,.906,-.61),(.126,.06,.29),'122A3E',(0,13*s,0))
    else:
        oval((0,.046,-1.91),(1.09,.99,1.39),side)
        oval((0,-.242,-2.47),(.62,.406,1.35),foam)
        oval((0,-.154,-2.54),(.61,.27,1.24),side)
        for s in [-1,1]:
            oval((s*.257,-.248,-2.718),(.043,.044,.63),'264466',(0,s*9,0),lod=2)
            oval((s*.626,-.016,-1.1),(.128,.22,1.28),'B1E6DB',(-12,s*-8,0),lod=2)
        eye(.532,.034,-1.969,.155)
    wedge((0,.76,.167),(.15,.81,.885),back,(-12,0,0))
    oval((0,.945,.345),(.129,.49,.27),back,(-22,0,0),lod=2)
    oval((0,.004,1.49),(.91,1.04,2.16),back,(7,0,0),'Tail')
    oval((0,-.123,2.28),(.53,.64,1.34),side,(7,0,0),'Tail')
    for s,j in [(-1,'L'),(1,'R')]:
        oval((s*.626,-.18,2.966),(1.65,.167,.632),back,(0,-23*s,0),'Fluke')
        wedge((s*1.23,-.18,3.25),(.103,.593,.32),side,(0,0,90*s),'Fluke',lod=2)
        oval((s*1.12,-.579,-.29),(2.06 if whale else 1.54,.195,.587),foam if whale else back,(0,-33*s,-29*s),'Fin'+j)
        if whale:
            for i in range(3):oval((s*(1.25+i*.16),-.711-i*.09,-.51+i*.1),(.18,.156,.145),foam,joint='Fin'+j,lod=2)
begin('Gull',[('Wing'+l,'Spine',(s*.22,.12,0)) for s,l in [(-1,'L'),(1,'R')]]+[('Tip'+l,'Wing'+l,(s*1.14,.12,.08)) for s,l in [(-1,'L'),(1,'R')]])
oval((0,0,0),(.57,.55,1.34),'F3F1D9')
oval((0,.28,-.54),(.47,.49,.53),'FFFBE7')
eye(.21,.331,-.639,.079)
wedge((0,.244,-.929),(.15,.164,.39),'FFAB35')
oval((0,.031,.662),(.61,.104,.81),'CCD2DE',(-9,0,0))
for s,j in [(-1,'L'),(1,'R')]:
    oval((.717*s,.116,.02),(1.28,.179,.689),'CFDBE1',(0,-4*s,0),'Wing'+j)
    oval((1.54*s,.128,.19),(1.27,.121,.491),'465570',(0,-17*s,0),'Tip'+j)
    for i in range(3):
        oval((s*(1.19+i*.262),.114,.279+i*.105),(.35,.082,.469),'ABBACD' if i<2 else '2C3B57',(0,-s*33,0),'Tip'+j,lod=2)
    stem((.111*s,-.18,.1),(.13*s,-.394,.12),.064,'D97A31',material='Sand',lod=2)
    oval((.13*s,-.39,.032),(.16,.061,.245),'E49039',lod=2)
begin('Turtle',[('Neck','Spine',(0,0,-.88)),('FinL','Spine',(-.72,0,-.61)),('FinR','Spine',(.72,0,-.61))])
oval((0,.04,0),(2.06,.86,2.52),'305C4A')
oval((0,-.146,0),(2.13,.562,2.61),'EBBA5C')
oval((0,.032,0),(2.21,.272,2.64),'866339')
for i in range(-1,2):
    for j in range(-1,2):
        oval((i*.57,.461-.083*(i*i+j*j),j*.7),(.63,.159,.781),['589943','AABA46','789537'][(i+2*j)%3],(-j*18,0,-i*19),lod=2)
oval((0,0,-1.35),(.726,.655,1.19),'86AC53',joint='Neck')
oval((0,-.133,-1.59),(.631,.352,.758),'F6E1A2',joint='Neck')
for s,l in [(-1,'L'),(1,'R')]:
    oval((s*.315,.053,-1.62),(.114,.153,.161),'162932',joint='Neck')
    oval((s*1.31,-.137,-.656),(1.636,.225,.673),'74A84D',(0,21*s,0),'Fin'+l)
    oval((s*.823,-.132,1),(.842,.18,.465),'689847',(0,-47*s,0))
    for i in range(4):oval((s*(1.15+i*.192),-.034,-.6-i*.09),(.164,.047,.21),'314F42',joint='Fin'+l,lod=2)
for name,tone,tip in [('Tang','187FBD','FFCE55'),('Wrasse','F9763E','FFE9AC'),('Lanternfish','323963','76FCF0')]:
    begin(name,[('Rudder','Spine',(0,0,.43))])
    oval((0,0,0),(.356,.624,1.129),tone)
    wedge((0,.228,.061),(.096,.236,.619),tip)
    for s in [-1,1]:
        wedge((0,.107*s,.626),(.074,.249,.392),tip,(0 if s==1 else 180,0,0),'Rudder')
        oval((s*.136,.048,-.331),(.09,.105,.105),'1B2443')
        oval((s*.17,0,.01),(.04,.601,.155),tip,(-19,0,0),material='Neon' if name=='Lanternfish' else 'Marble',lod=2)
        oval((s*.153,-.121,.116),(.32,.061,.215),tone,(0,-29*s,0),lod=2)
begin('Ray',[('FinL','Spine',(-.19,0,0)),('FinR','Spine',(.19,0,0)),('Tail','Spine',(0,0,.65))])
oval((0,0,0),(.96,.532,2.24),'1E374E')
stem((0,0,.62),(0,0,3.49),.092,'436279','Tail','Marble')
for s,l in [(-1,'L'),(1,'R')]:
    oval((s*1.07,0,.03),(2.78,.226,1.354),'224766',(0,-19*s,0),'Fin'+l)
    oval((s*.321,.024,-.935),(.197,.235,.835),'A7F3DB')
    for i in range(6):oval((s*(.53+i*.292),.098,.14*sin(i*4)+.12*i-.34),(.131,.054,.118),'4EF7DE',joint='Fin'+l,material='Neon',lod=2)
for name in ('Kelp','Ribbon','Grass'):
    tall={'Kelp':8.4,'Ribbon':6.34,'Grass':1.4}[name]
    begin(name,[('Stem','Spine',(0,0,0)),('Crown','Stem',(0,tall*.49,0))])
    for i in range(3):
        x=(i-1)*.31;h=tall*[.73,1,.81][i];sg=-1 if i==0 else 1
        z=.18*cos(i*4)
        low,high=('137A64','77D74F') if name!='Ribbon' else ('176166','CEA539')
        stem((x,-.14,z),(x+.19*sg,h*.54,z),.134,low,'Stem')
        stem((x+.19*sg,h*.54,z),(x+.48*sg,h,z+.28),.107,high,'Crown')
        for j in range(7 if name!='Grass' else 3):
            a=j*2.39+i*1.86
            u=.18+.115*j
            d=.074*h
            # Start each blade on its own stalk, with a shared joint at the node.
            along=max(0,(u-.54)/.46)
            center=x+sg*(.19*min(1,u/.54)+.29*along)
            z0=z+.28*along
            oval((center+d*cos(a),h*u+.106*h,z0+d*sin(a)),(.38 if name=='Kelp' else .252,h*.33,.114),[low,high,'4AA756'][j%3],M.Rotation(-a,3,'Y')@M.Rotation(rad(-36),3,'Z'), 'Stem' if u<.54 else 'Crown','LeafyGrass',2 if j%2 else 1)
for name in ('Basalt','Shale'):
    begin(name)
    for j in range(4):
        a=j*2.38;w=2.63-.39*j
        h=w*(1.27 if name=='Basalt' else .53)
        p=(.29*j*cos(a),h*.34,.27*j*sin(a))
        box(p,(w,h,w*.837),['46566D','50677B','647584','748286'][j],(8+7*j,73*j,13-j*12),material='Slate')
        wedge((p[0],p[1]+.39*h,p[2]),(.82*w,.28*h,.9*w),'659080',(8+7*j,73*j,13-j*12),material='Sandstone',lod=2)
for name in ('Staghorn','Fan','Flute','Lantern'):
    begin(name)
    oval((0,.089,0),(1.68,.516,1.26),'535D69',material='Slate')
    for i in range(6):
        a=2.4*i;sg=(-1)**i;h=rng.uniform(1.16,2.52)
        lo,hi,cap={'Fan':('882F71','E25D9F','FFAF92'),'Staghorn':('D44749','FC7951','FFE3AF'),'Flute':('743B99','B966DF','FFAFEB'),'Lantern':('1D4772','217D9F','7BFBE8')}[name]
        if name in ('Flute','Lantern'):
            x,z=(.72*cos(a),.72*sin(a)) if i else (0,0)
            r=.32+.028*i
            stem((x,.07,z),(x,h*.678,z),r,hi,material='Limestone')
            piece('tube',(x,h*.69,z),(.144,r*1.19,r*1.19),cap,(0,0,90),material='Neon' if name=='Lantern' else 'Limestone')
            piece('tube',(x,h*.69+.07,z),(.031,r*.777,r*.777),lo,(0,0,90),material='Slate',lod=2)
        else:
            x,z=((i-2.5)*.57,.28*sin(a)) if name=='Fan' else (1.18*cos(a),1.18*sin(a))
            m=(x*.56,h*.52,z*.56)
            stem((x*.22,.106,z*.22),m,.228,lo,material='Limestone')
            stem(m,(x,h,z),.172,hi,material='Limestone')
            oval((x,h,z),(.18,.249,.18),cap,material='Limestone')
            for s in [-1,1]:
                pos=(x*.87+s*.352,h*(.77+.12*s),z+.186*s)
                stem((x*.68,h*.661,z*.68),pos,.113,hi,material='Limestone',lod=2)
                oval(pos,(.139,.201,.139),cap,material='Limestone',lod=2)
for name in ['Scallop','Pearl']:
    begin(name)
    for i in range(-4,5):
        a=i*.241
        oval((.43*sin(a),.064,-.43*cos(a)),(.182,.264,.96),'FED2A4' if i%2 else 'D67969',(0,-math.degrees(a),0),material='Limestone')
    if name=='Pearl':
        oval((0,.36,-.45),(.601,)*3,'C3FBFF',material='Glass')
        oval((-.093,.583,-.605),(.163,.116,.112),'FFFFFF',material='Neon')
        for i in range(-3,4):oval((.135*i,.48,.13),(.22,1.16,.192),'E3A78D' if i%2 else 'FFE7A8',(16,0,-i*11),material='Limestone')
for name,c in [('CopperOre','EC8948'),('IronOre','98BAC9')]:
    begin(name)
    oval((0,.16,0),(1.79,.83,1.56),'384B5E',material='Slate')
    for i in range(6):
        a=2.4*i
        box((.478*cos(a),.558,.43*sin(a)),(.48,.69+.235*sin(i*4),.43),c,(16,a*25,23*cos(a)),material='Metal')
begin('Bed')
for x in (-1.38,1.38):
    box((x,.726,0),(.24,.39,5.96),'86522C',name='Board')
    for z in (-2.78,2.78):
        box((x,.589,z),(.32,1.2,.32),'76452C',name='Post')
        box((x,1.198,z),(.35,.094,.35),'FFB446',name='Gilt')
for z in [-2.47,-1.5,-.5,.5,1.5,2.47]:box((0,.688,z),(2.77,.255,.943),'B57845',name='Board')
box((0,1.022,0),(2.62,.464,5.74),'F7DAA8',name='Pillow')
box((0,1.188,.678),(2.677,.288,4.43),'13788A',name='Canvas')
for z in [-1.41,-1.18,2.34,2.61]:box((0,1.203,z),(2.69,.29,.112),'66DBCC',name='Binding')
oval((0,1.333,-2.05),(2.3,.479,1.56),'FFF4D4',name='Pillow')
def lua(v):
    if isinstance(v,list):return '{'+','.join(lua(k) for k in v)+'}'
    if isinstance(v,dict):return '{'+',\n'.join(k+'='+lua(val) for k,val in v.items())+'}'
    if isinstance(v,str):return json.dumps(v)
    return str(round(v,6))
dest=root.parent/'src'
(dest/'Washes.luau').write_text('-- Exported UVs and painted atlas from pelagic.py\nreturn '+lua(dict(unit=unit,pixels=texels))+'\n')
(dest/'PelagicKit.luau').write_text('-- Generated by pelagic.py\nreturn '+lua(models)+'\n')
# Keep the ordinary building catalogue independent of the local wildlife loader.
p=dest/'Structures.luau'
s=p.read_text()
if '    Bed=' in s:s=s[:s.index('    Bed=')]+s[s.index('    Bench='):]
p.write_text(s.replace('    Bench=', '    Bed='+lua(models['Bed']['parts'])+',\n    Bench='))
sc.world=bpy.data.worlds.new('Shelf');sc.world.use_nodes=True
sc.world.node_tree.nodes['Background'].inputs[0].default_value=(.047,.179,.249,1)
sc.world.node_tree.nodes['Background'].inputs[1].default_value=.75
sc.render.engine='CYCLES';sc.cycles.samples=16;sc.cycles.use_denoising=False
sc.render.resolution_x=1280;sc.render.resolution_y=800;sc.render.resolution_percentage=100
sc.view_settings.view_transform='AgX';sc.view_settings.look='AgX - Medium High Contrast'
def light(p,energy,col,r):
    bpy.ops.object.light_add(type='AREA',location=p);o=bpy.context.object;o.data.energy=energy;o.data.size=r;o.data.color=col
    o.rotation_euler=(-V(p)).to_track_quat('-Z','Y').to_euler()
light((3,-8,13),2300,(1,.87,.71),12);light((-5,6,9),3100,(.53,.94,1),8)
bpy.ops.object.camera_add(location=(0,-27,12));cam=sc.camera=bpy.context.object
cam.rotation_euler=(-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.type='ORTHO';cam.data.ortho_scale=20
sc.frame_set(4)
show={'Whale':(-4.43,3.28,1.45),'Gull':(1.95,4.23,1.14),'Dolphin':(5.25,1.93,1.02),'Turtle':(-6.36,-.24,1.19),'Ray':(-.891,.05,.928),'Tang':(2.38,-.57,1.32),'Wrasse':(4.1,-.87,1.05),'Lanternfish':(5.66,-.32,.9),'Fan':(-6.63,-5.04,1.04),'Staghorn':(-3.24,-5.06,1.09),'Pearl':(-.67,-4.86,1.45),'Flute':(2.01,-5.13,1.32),'Lantern':(4.67,-4.81,.91),'Kelp':(7.65,-5.16,.68)}
for k,r in rigs.items():
    x,z,s=show.get(k,(30,0,1));r.scale=(s,)*3;r.location=(x,0,z*1.093);r.rotation_euler[2]=rad(64 if k in ('Whale','Ray','Turtle') else -75 if k in ('Dolphin','Tang','Wrasse','Lanternfish') else 151 if k=='Gull' else 14)
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(root/'Pelagic.blend'),compress=True)
sc.render.filepath=str(root/'Pelagic.jpg');sc.render.image_settings.file_format='JPEG';sc.render.image_settings.quality=92
bpy.ops.render.render(write_still=True)
