"""blender -b -t 6 --python-exit-code 1 -P raft/art/deep.py
Blender Y points toward the snout. Each exported segment lives in its bone's frame.
"""
import bpy,math,json,runpy
from mathutils import Vector as V,Quaternion as Q,Matrix
from pathlib import Path
from math import sin,cos,pi,radians as rad
base=Path(__file__).resolve().parent
bpy.ops.wm.read_factory_settings(use_empty=True)
scene=bpy.context.scene
scene.render.fps=30
scene.frame_end=221
megalodon=runpy.run_path(str(base/'megalodon.py'))['sculpt']
def lua(v):
    if isinstance(v,list):return '{'+','.join(map(lua,v))+'}'
    if isinstance(v,dict):return '{'+','.join(k+'='+lua(x) for k,x in v.items())+'}'
    return json.dumps(round(v,5) if isinstance(v,float) else v)
def rot(x=0,y=0,z=0):return Q((0,0,1),rad(z))@Q((0,1,0),rad(y))@Q((1,0,0),rad(x))
def vec(p):return [p[0],p[2],-p[1]]
def quat(q):return [q.x,q.z,-q.y,q.w]
def geometry(kind,color):
    if kind=='oval':bpy.ops.mesh.primitive_uv_sphere_add(segments=16,ring_count=10,radius=.5)
    elif kind=='wedge':
        mesh=bpy.data.meshes.new('Prism')
        mesh.from_pydata([(x*.5,y*.5,z*.5) for x in (-1,1) for y,z in ((-1,-1),(1,-1),(-1,1))],[],[(0,2,1),(3,4,5),(0,1,4,3),(0,3,5,2),(1,2,5,4)])
        o=bpy.data.objects.new('Fin',mesh);scene.collection.objects.link(o)
    else:bpy.ops.mesh.primitive_cube_add(size=1)
    if kind!='wedge':o=bpy.context.object
    m=bpy.data.materials.get(color) or bpy.data.materials.new(color)
    m.diffuse_color=tuple((v/255)**2.2 for v in bytes.fromhex(color))+(1,)
    o.data.materials.append(m)
    return o
def rig(name,index):
    shark=name in ('Meg','Hammerhead')
    mega=name=='Meg'
    hammer=name=='Hammerhead'
    eel=name=='Volt'
    scale=[1,.41,.255,.235][index]
    ob=bpy.data.objects.new(name,bpy.data.armatures.new(name))
    scene.collection.objects.link(ob);ob.location=(0,0,-index*20)
    bpy.context.view_layer.objects.active=ob;ob.select_set(True)
    joints=[('Body',0,(0,0,0)),('Skull',1,(0,4,0)),('Jaw',2,(0,6,-.45)),('Loin',1,(0,-2,0)),('Peduncle',4,(0,-7,0)),('Tail',5,(0,-11,0)),('Port',1,(-2.6,1,-.6)),('Starboard',1,(2.6,1,-.6))]
    if mega:joints.append(('Gape',2,(0,6,-.45)))
    shapes=[];offsets=[]
    bpy.ops.object.mode_set(mode='EDIT')
    for n,parent,p in joints:
        pivot=V(p)*scale
        b=ob.data.edit_bones.new(n);b.head=pivot;b.tail=pivot+V((0,.6,0))
        if parent:b.parent=ob.data.edit_bones[joints[parent-1][0]]
        offsets.append([parent]+vec(pivot-(V(joints[parent-1][2])*scale if parent else V())))
    bpy.ops.object.mode_set(mode='OBJECT')
    def part(j,p,size,color,kind='oval',angles=(0,0,0),tag='Skin'):
        o=geometry(kind,color);o.name=tag
        o.parent=ob;o.parent_type='BONE';o.parent_bone=joints[j-1][0]
        d=(V(p)-V(joints[j-1][2]))*scale
        o.location=d-V((0,.6,0));o.scale=V(size)*scale
        q=angles if isinstance(angles,Q) else rot(*angles);o.rotation_mode='QUATERNION';o.rotation_quaternion=q
        shapes.append([j,kind,color]+vec(d)+[abs(v) for v in vec(o.scale)]+quat(q)+[tag])
    back=['203B57','386579','20594E','392765'][index]
    side=['426989','6799A4','5FA35F','7057B6'][index]
    belly=['C5E3DA','D0EECD','D8CA60','4AF5F1'][index]
    if mega:
        megalodon(part)
    elif shark:
        part(1,(0,1,.12),(8.2,16.3,7.6),side)
        part(1,(0,1,1.08),(8.12,15.35,6.36),back)
        part(1,(0,1,-1.25),(7.96,15,5.17),belly)
        part(4,(0,-5,.14),(6.58,10.6,5.92),back)
        part(4,(0,-5,-.86),(6.38,10.3,4.15),side)
        part(5,(0,-9,.2),(3.82,8,3.4),back)
        part(6,(0,-12,0),(1.86,4.3,2.1),side)
        part(6,(0,-14,2.64),(.92,4.5,6.8),back,'wedge',(0,0,180))
        part(6,(0,-13.8,-2.01),(.91,4.4,4.7),side,'wedge',(180,0,0))
        part(6,(0,-13.7,2.8),(.94,1,8),side,'box',(31,0,0))
        part(1,(0,-.15,6.3),(.89,5.8,6.3),back,'wedge')
        part(1,(0,-2.86,6.25),(.77,.67,6.37),back,'box',(3,0,0))
        part(4,(0,-7.6,2.92),(.5,2.1,2),side,'wedge')
        part(2,(0,6.9,1),(7.16,8.8,4.46),side)
        part(2,(0,6.4,1.78),(6.9,8.15,3.62),back)
        part(2,(0,8.87,.59),(6.03,5.28,2.53),side)
        part(2,(0,8.86,-.36),(6.13,4.95,.65),'6C2230')
        part(2,(0,7.2,-1.3),(5.86,2.72,4.42),'401D2B')
        part(3,(0,8.22,-1.72),(6.37,6.59,1.93),belly)
        part(3,(0,8.62,-1.02),(5.95,5.47,.89),'A03141')
        part(3,(0,8.96,-.68),(4.62,4,.42),'EF675D')
        if hammer:part(2,(0,9.63,1.46),(15.44,3.8,2.77),back)
        for s in (-1,1):
            j=7 if s<0 else 8
            part(j,(6.05*s,-.56,-1.18),(8.75,3.64,.69),side,'oval',(0,7*s,-24*s))
            part(j,(7.78*s,-1.49,-1.41),(6.04,1.66,.5),back,'oval',(0,7*s,-32*s))
            for i in range(4):
                part(1,(s*(3.97-.095*i),2.15+i*.61,.01),(.2,.23,2.23-i*.16),'112539','oval',(-13,0,0))
            for i in range(7):
                j=4 if i>4 else 1
                part(j,(s*[3.7,3.99,4,3.88,3.61,3.27,2.95][i],4.1-i*1.67,-.79+.36*sin(i*3)),(.21,.67+.3*sin(i),.29),'8EB5B8')
            x,y=(7,10.25) if hammer else (2.82,8.52)
            part(2,(x*s,y,1.36),(1.11,1.32,1.1),'07131F')
            part(2,((x+.29)*s,y+.32,1.36),(.65,.75,.78),'FF8C26',tag='Glow')
            part(2,((x+.42)*s,y+.48,1.39),(.45,.49,.53),'1C1822')
            part(2,((x+.5)*s,y+.58,1.57),(.21,.28,.22),'FFF4CE')
            part(2,(s*1.69,10.91,.87),(.68,.26,.34),'172D42')
        for i in range(-6,7):
            a=i*.211
            x=2.86*sin(a);y=8.34+2.63*cos(a)
            part(2,(x,y,-.76),(.43,.51,1.09 if i%2 else 1.37),'FFF3CF','wedge',(180,0,90-math.degrees(a)),'Fang')
            part(3,(x*.94,y,-.59),(.37,.44,.85),'EEE9CF','wedge',(0,0,-90-math.degrees(a)),'Fang')
    else:
        for j,y,l,w in [(1,1.9,11,4.7),(4,-4,8,4.1),(5,-8.6,7.1,3.49),(6,-13,7.2,2.83)]:
            part(j,(0,y,0),(w,l,w),back)
            part(j,(0,y,-.39),(w*.94,l*.98,w*.86),side)
            part(j,(0,y,1.36),(w*.16,l,2.55),side)
            for s in (-1,1):
                for i in range(3):part(j,(s*w*.46,y+(i-1)*l*.2,.35*sin(i)),(.6,1.12,.69),belly,tag='Glow' if eel else 'Spot')
        part(2,(0,6.45,.61),(4.98,7.98,3.74),side)
        part(3,(0,7,-1.1),(4.1,6.83,1.7),belly)
        part(2,(0,8,-.33),(4,4.6,.72),'481D47')
        for s in (-1,1):
            part(2,(2*s,8.09,1.04),(1,1.08,1.07),'FFDF4D',tag='Glow')
            part(2,(2.25*s,8.36,1.06),(.65,.63,.72),'17172B')
            for i in range(3):part(2,(s*1.5,8.66-i,.01),(.6,.55,1.78),'FFFFCD','wedge',(180,0,0))
    starts={};clips={}
    def key(f,sway,jaw,up,bank,fan,lag):
        bend=1 if shark else 2.4
        angles=[(up,bank,sway*.28),(up*.38,0,-sway*.32),(-jaw,0,0),(0,0,-sway*bend),(0,0,-lag*bend),(0,0,(sway-lag)*1.5*bend),(0,-fan,0),(0,fan,0)]
        if mega:
            # Lift the rostrum as the lower jaw drops, keeping the bite on the old clock.
            lift=max(0,jaw-9)*.235
            angles[1]=(up*.38+lift,0,-sway*.32)
            angles[2]=(-jaw-lift,0,0)
            angles.append((-(jaw+lift)*.5,0,0))
        for (n,_,_),a in zip(joints,angles):
            b=ob.pose.bones[n];b.rotation_mode='QUATERNION';b.rotation_quaternion=rot(*a)
            b.keyframe_insert(data_path='rotation_quaternion',frame=f,group=n)
    # Swing, gape, rise, bank, fin spread, trailing wave.
    tracks={'swim':[(0,-10,6,1,-4,6,1),(10,0,10,-2,0,12,-15),(20,10,5,1,4,6,0),(30,0,3,2,0,2,15),(40,-10,6,1,-4,6,1)],
      'snap':[(0,-10,6,1,-4,6,1),(8,9,22,-11,7,19,2),(15,2,49,9,2,-14,15),(20,0,3,0,0,12,-4),(27,-11,8,-6,-12,17,13),(36,-10,6,1,-4,6,1)],
      'leap':[(0,-10,6,1,-4,6,1),(8,5,13,-11,10,11,-16),(18,0,45,23,-17,-18,12),(27,-4,51,3,-28,7,-10),(38,7,15,-29,-10,23,13),(48,-10,6,1,-4,6,1)],
      'sink':[(0,0,7,0,0,0,6),(10,17,29,12,39,-12,10),(25,-17,43,-5,103,23,-14),(40,0,17,-14,152,34,3),(60,0,17,-17,169,38,0)],
      'recoil':[(0,0,9,0,0,0,0),(4,11,23,8,-16,14,3),(12,-10,6,1,-4,6,1)]}
    start=1
    for k,keys in tracks.items():
        for f,*values in keys:key(start+f,*values)
        starts[k]=[start,keys[-1][0]];start+=keys[-1][0]+6
    for k,(a,d) in starts.items():
        clips[k]=[]
        for f in range(a,a+d+1,2):
            scene.frame_set(f)
            clips[k].append([round(x*10000) for n,_,_ in joints for x in quat(ob.pose.bones[n].matrix_basis.to_quaternion())])
    ob['ranges']=json.dumps(starts)
    if index==0:
        for k,(t,d) in starts.items():scene.timeline_markers.new(k,frame=t)
    return dict(shapes=shapes,joints=offsets,clips=clips)
data={n:rig(n,i) for i,n in enumerate(['Meg','Hammerhead','Moray','Volt'])}
(base.parent/'src'/'ApexRig.luau').write_text('-- Generated by Blender from art/deep.py\nreturn '+lua(data).replace('},{','},\n{')+'\n')
# Only the preview uses these lights. Gameplay inherits the ocean lighting.
scene.frame_set(114)
scene.world=bpy.data.worlds.new('Shelf')
scene.world.use_nodes=True
scene.world.cycles.sampling_method='NONE'
nodes=scene.world.node_tree.nodes
links=scene.world.node_tree.links
def node(kind,*inputs):
    n=nodes.new('ShaderNode'+kind)
    for i,value in enumerate(inputs):
        if isinstance(value,bpy.types.NodeSocket):links.new(value,n.inputs[i])
        elif value is not None:n.inputs[i].default_value=value
    return n
def calc(op,*args):
    n=node('Math',*args);n.operation=op
    return n.outputs[0]
x,y,_=node('SeparateXYZ',node('TexCoord').outputs['Window']).outputs
# Light shafts over a vertical water gradient.
ray=calc('DIVIDE',calc('SUBTRACT',x,.34),calc('SUBTRACT',2.2,y))
bands=node('TexNoise',node('CombineXYZ',ray,0,0).outputs[0],9.,2.).outputs[0]
height=calc('ADD',y,calc('MULTIPLY',.36,calc('SUBTRACT',bands,.5)))
ramp=node('ValToRGB',height)
ramp.color_ramp.elements[0].color=(.003,.023,.063,1)
ramp.color_ramp.elements[1].color=(.105,.73,.83,1)
ramp.color_ramp.elements.new(.52).color=(.012,.196,.367,1)
color=node('MixRGB',node('LightPath').outputs['Is Camera Ray'],(.30,.41,.57,1),ramp.outputs[0])
links.new(color.outputs[0],nodes['Background'].inputs[0])
def softbox(name,power,size,location,tint):
    light=bpy.data.lights.new(name,'AREA')
    light.energy=power;light.shape='DISK';light.size=size;light.color=tint
    lamp=bpy.data.objects.new(name,light)
    scene.collection.objects.link(lamp)
    lamp.location=location
    lamp.rotation_euler=(V((0,1,0))-lamp.location).to_track_quat('-Z','Y').to_euler()
softbox('Surface',4200,12,(12,10,20),(1,.95,.84))
softbox('Rim',6250,9,(-7,-11,11),(.25,.93,1))
softbox('Reef',1000,12,(6,3,-13),(.30,.81,1))
softbox('Bow',1650,11,(-2,22,5),(.97,.88,.77))
bpy.ops.object.camera_add(location=(37,29,6))
cam=bpy.context.object;scene.camera=cam
cam.data.lens=52
cam.rotation_euler=(V((0,.38,1.55))-cam.location).to_track_quat('-Z','Y').to_euler()
scene.render.engine='CYCLES';scene.cycles.samples=12;scene.cycles.max_bounces=2
scene.cycles.use_denoising=False
scene.view_settings.view_transform='Standard'
scene.render.resolution_x=1280;scene.render.resolution_y=720;scene.render.resolution_percentage=100
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(base/'Apex.blend'),compress=True)
scene.cycles.samples=64
scene.render.filepath=str(base/'Apex.png')
bpy.ops.render.render(write_still=True)
