"""blender -b -P raft/art/angler.py. Blender axes X right, Y forward, Z up.
Editable armature, keys, named timeline ranges and a compact Roblox bake.
Use blender -b raft/art/Angler.blend -P raft/art/bake.py after editing."""
import bpy,math,os,runpy
from mathutils import Vector as V, Quaternion as Q, Matrix
from math import sin,cos,pi,radians as r
from pathlib import Path
base=Path(__file__).resolve().parent
bpy.ops.wm.read_factory_settings(use_empty=True)
scene=bpy.context.scene
scene.render.fps=60
rig=bpy.data.objects.new('Angler',bpy.data.armatures.new('R6 • Fishing'))
scene.collection.objects.link(rig)
bpy.context.view_layer.objects.active=rig
rig.select_set(True)
rig.show_in_front=True
rig.data.display_type='STICK'
pivots={'RootJoint':(0,0,0),'Neck':(0,0,1),'Right Shoulder':(1,0,.5),'Left Shoulder':(-1,0,.5),
        'Right Hip':(1,0,-1),'Left Hip':(-1,0,-1),'Rod':(0,0,0),'Bend':(0,0,0),'Reel':(0,0,0),'Catch':(0,0,0),'Tail':(0,0,0)}
bpy.ops.object.mode_set(mode='EDIT')
for n,v in pivots.items():
    b=rig.data.edit_bones.new(n)
    b.head=V(v)
    b.tail=V(v)+V((0,.65,0))
    if n not in ('RootJoint','Rod','Bend','Reel','Catch','Tail'):b.parent=rig.data.edit_bones['RootJoint']
bpy.ops.object.mode_set(mode='OBJECT')
def turn(x=0,y=0,z=0):
    return Q((0,0,1),r(z))@Q((0,1,0),r(y))@Q((1,0,0),r(x))
# Torso lean/twist, grip lateral/forward/lift, rod pitch from vertical, rod sweep,
# hand crank, flex degrees, stance, head look. All angles in degrees.
rest=(0,-4,.55,.95,-.44,32,-4,0,2,2,-6)
wait=(-5,-6,.39,1.13,-.29,57,-5,0,5,4,-5)
wind=(12,-24,.98,.39,1.81,-57,-21,-30,-10,13,3)
brace=(13,-16,.46,1.02,.18,35,-11,0,39,17,-9)
strike=(19,-15,.59,.8,.71,9,-16,0,49,17,0)
low=(-13,3,.37,1.22,-.36,73,3,0,28,12,-7)
trophy=(3,16,1.2,.52,.82,19,-49,0,3,6,-12)
miss=(-9,2,.43,.94,-.62,76,2,0,1,4,-18)
def variation(pose,**args):
    return tuple(args.get(k,x) for k,x in zip("abxyzpqrflh",pose))
clips={
 'equip':[(0,(0,0,1.55,0,-.88,77,-35,0,0,0,0)),(14,variation(rest,z=.06,p=14,q=-14,b=-10)),(27,rest)],
 'idle':[(0,rest),(57,variation(rest,a=2,z=-.37,p=28,h=1)),(104,variation(rest,b=-8,q=-9)),(150,rest)],
 'windup':[(0,rest),(8,variation(wait,a=-8,p=64)),(23,(3,-12,.69,.9,.9,4,-14,0,11,9,1)),(39,wind)],
 'cast':[(0,wind),(4,variation(wind,p=-68,f=-16,b=-27)),(11,(-6,1,.52,1.19,.38,37,-7,0,-31,12,-1)),(16,(-17,8,.39,1.37,-.25,78,1,0,22,14,-4)),(23,variation(wait,p=48,f=-9)),(33,wait)],
 'wait':[(0,wait),(43,variation(wait,z=-.21,p=53)),(82,variation(wait,b=-3,p=62,q=1,h=-11)),(138,variation(wait,z=-.24,p=55,b=-7,h=0)),(180,wait)],
 'bite':[(0,wait),(7,variation(low,f=43)),(14,variation(low,p=65,f=30)),(24,low)],
 'strike':[(0,low),(4,variation(low,a=-19,f=56,b=6)),(13,strike),(21,brace)],
 'fight':[(0,brace),(16,variation(brace,p=42,q=-21,f=50,z=.05)),(34,variation(brace,a=4,q=-7,p=55,f=44,z=-.11)),(45,variation(brace,p=39,f=30)),(60,brace)],
 'reel':[(0,brace),(12,variation(brace,r=90,p=42,z=.08,f=33)),(24,variation(brace,r=180,z=-.17,p=51,a=3,b=-10,f=32)),(36,variation(brace,r=270,p=43,z=.09,f=40)),(48,variation(brace,r=360))],
 'land':[(0,brace),(9,variation(low,q=-13)),(21,variation(strike,p=-16,f=28,z=1.1)),(31,variation(strike,p=-27,f=-18,z=1.45,b=-22,a=16)),(42,variation(trophy,p=23,f=7)),(51,trophy)],
 'show':[(0,trophy),(31,variation(trophy,a=7,z=1.03,b=8,h=-6)),(71,variation(trophy,q=-52,a=2,h=-13)),(90,trophy)],
 'stow':[(0,trophy),(13,variation(wait,b=12,h=-20)),(27,rest)],
 'escape':[(0,low),(8,variation(strike,a=10,f=-14)),(23,miss),(31,variation(miss,a=-12)),(42,rest)],
 'cancel':[(0,wait),(12,variation(rest,p=20,f=14)),(26,rest)],
 'collect':[(0,rest),(17,(3,-7,1.03,1.09,1.18,0,0,0,0,3,18)),(31,(7,-10,1.26,.8,1.64,0,0,0,0,4,24)),(99,(8,-9,1.2,.93,1.6,0,0,0,0,4,21)),(210,(7,-10,1.26,.8,1.64,0,0,0,0,4,24)),(240,rest)]
}
from json import dumps
start=1
ranges={}
def hand(side,goal):
    # Fixed-length R6 arms. Use the shoulder-to-grip vector and preserve the upper seam.
    vec=V(goal)-V((side,0,.5))
    return V((side*.5,0,-1.34)).rotation_difference(vec.normalized())
def poses(clip,f,p):
    a,b,x,y,z,pitch,yaw,spin,flex,legs,head=p
    torso=turn(a,-.18*b,b)
    right=hand(1,(x,y,z))
    grip=V((1,0,.5))+right@V((.5,0,-1.34))
    rod=turn(-pitch,0,yaw)
    handle=grip+rod@V((-.47,-.21-.21*sin(r(spin)),.34+.21*cos(r(spin))))
    if clip=='collect' or (clip=='equip' and f==0): handle=V((-1.48,.15,-.8))
    if clip=='show' or (clip=='land' and f>=42) or (clip=='stow' and f==0):
        handle=V((-.72,1.19,.27+.12*sin(f*.08)))
    return {'RootJoint':torso,'Neck':turn(head-.62*a,0,-b*.66),
      'Right Shoulder':right,'Left Shoulder':hand(-1,handle),
      'Right Hip':torso.inverted()@turn(legs*.62,-legs*.34,-6),
      'Left Hip':torso.inverted()@turn(-legs*.67,legs*.34,7),
      'Rod':torso@rod,'Bend':turn(-flex),'Reel':turn(spin)}
for clip,keys in clips.items():
    ranges[clip]=[start,keys[-1][0]]
    scene.timeline_markers.new(clip,frame=start)
    last={}
    for f,p in keys:
        for name,q in poses(clip,f,p).items():
            if name in last and q.dot(last[name])<0:q.negate()
            last[name]=q
            bone=rig.pose.bones[name]
            bone.rotation_mode='QUATERNION'
            bone.rotation_quaternion=q
            bone.keyframe_insert(data_path="rotation_quaternion",frame=start+f,group=name)
            if name=='RootJoint':
                bone.location=q@V((0,0,1))-V((0,0,1.0+p[9]*.003))
                bone.keyframe_insert(data_path="location",frame=start+f,group=name)
    start+=keys[-1][0]+3
# Kicks are keyed independently of the angler. Tail motion follows the body with a delay.
fish_keys={
 'land':[(0,0,0,0,0),(12,-22,-32,16,28),(20,26,19,-23,-35),(27,-13,-22,27,34),
         (34,24,16,-14,-28),(41,-8,-19,16,29),(47,9,11,-4,-21),(51,0,-7,6,0)],
 'show':[(0,0,-7,6,0),(7,-14,9,-13,22),(13,7,-9,7,-28),(20,-5,3,2,17),(34,0,-7,5,0),
         (47,0,-7,7,0),(52,9,6,-17,-32),(58,-12,-14,12,28),(66,4,-5,4,-12),(75,0,-7,6,0),(90,0,-7,6,0)],
 'stow':[(0,0,-7,6,0),(12,-6,19,-21,-22),(27,16,23,16,21)]}
for clip,(start,dur) in ranges.items():
    for f,roll,nod,yaw,swish in fish_keys.get(clip,[(0,0,0,0,0),(dur,0,0,0,0)]):
        for name,q in [('Catch',turn(roll,nod,yaw)),('Tail',turn(0,0,swish))]:
            bone=rig.pose.bones[name]
            bone.rotation_mode='QUATERNION'
            bone.rotation_quaternion=q
            bone.keyframe_insert(data_path="rotation_quaternion",frame=start+f,group=name)
rig['clips']=dumps(ranges)
rig.animation_data.action.name='Tide • R6 | Fishing and rain'
for curve in rig.animation_data.action.fcurves:
    for pt in curve.keyframe_points:
        pt.interpolation='BEZIER'
        pt.handle_left_type=pt.handle_right_type='AUTO_CLAMPED'
scene.frame_end=start-3
scene.frame_set(1)
# The mannequin is attached to the exact bone pivots used in the game.
def piece(name,parent,loc,size,c,sphere=False):
    if sphere:bpy.ops.mesh.primitive_uv_sphere_add(segments=16,ring_count=8,radius=.5)
    else:bpy.ops.mesh.primitive_cube_add(size=1)
    o=bpy.context.object
    o.name=name
    o.scale=size
    mat=bpy.data.materials.get(c) or bpy.data.materials.new(c)
    mat.diffuse_color=tuple((i/255)**2.2 for i in bytes.fromhex(c))+(1,)
    o.data.materials.append(mat)
    if parent:
        o.parent=rig
        o.parent_type='BONE'
        o.parent_bone=parent
        o.location=V(loc)-V(pivots[parent])-V((0,.65,0))
    else:o.location=loc
    return o
skin='FFCF72'
piece('Vest','RootJoint',(0,0,0),(2,1,2),'0F7C89')
piece('Belt','RootJoint',(0,0,-.77),(2.03,1.02,.31),'12334B')
piece('Collar','RootJoint',(0,0,.77),(2.03,1.02,.23),'F0F5DB')
piece('Head','Neck',(0,0,1.56),(1.21,1.17,1.12),skin)
piece('Cap','Neck',(0,0,2.1),(1.29,1.22,.32),'ED5A38')
piece('Visor','Neck',(0,.54,2),(1.34,.83,.11),'FF7041')
piece('Smile','Neck',(0,.593,1.32),(.3,.04,.05),'132238')
for s,n in [(1,'Right'),(-1,'Left')]:
    piece('Eye','Neck',(.23*s,.596,1.6),(.085,.047,.16),'132238')
    piece(n+' Arm',n+' Shoulder',(1.5*s,0,0),(1,2*.5,2),skin)
    piece('Sleeve',n+' Shoulder',(1.5*s,0,.63),(1.015,1.015,.75),'137481')
    piece(n+' Leg',n+' Hip',(.5*s,0,-2),(.99,1,2),'174261')
    piece('Shoe',n+' Hip',(.5*s,.035,-2.8),(.995,1.09,.41),'132338')
# Bake the preview prop from the same grip, flex and crank channels exported below.
poles=[]
for i in range(9):
    poles.append(piece('Reed %02d'%i,None,(0,0,0),(.16-i*.009,.16-i*.009,.62),'FFBC4D' if i%3 else 'D35527'))
handle=piece('Grip',None,(0,0,0),(.23,.23,1.4),'563128')
spool=piece('Reel',None,(0,0,0),(.52,.57,.57),'16747B')
cup=piece('Cup',None,(0,0,0),(.78,.78,.99),'32BADA')
# Reference snapper. The game scales these channels to the length of each species.
catch=bpy.data.objects.new('Catch pivot',None)
scene.collection.objects.link(catch)
tail=bpy.data.objects.new('Tail joint',None)
scene.collection.objects.link(tail)
tail.parent=catch
tail.location=(-.7,0,0)
def fishpart(name,color,x,y,z,w,d,h,angle=0,fin=False):
    o=piece(name,None,(x+(.7 if fin else 0),y,z),(w,d,h),color)
    o.rotation_euler.y=r(angle)
    o.parent=tail if fin else catch
red,coral='B3354F','FC7968'
fishpart('Flank',coral,0,0,0,1.46,.53,.65)
fishpart('Belly','FFF2CF',.04,0,-.25,1.3,.55,.18)
fishpart('Nose',coral,.73,0,.01,.32,.44,.44)
fishpart('Dorsal',red,-.18,0,.41,.48,.19,.2,14)
fishpart('Tailbone',coral,-.82,0,0,.36,.34,.33,0,True)
fishpart('Stripe','FFEDC2',-.12,0,.075,1.18,.56,.062)
for side in [-1,1]:
    fishpart('Fork',red,-1.08,0,.14*side,.48,.21,.2,33*side,True)
    fishpart('Fin',red,-.1,.29*side,-.07,.38,.1,.16,-22)
    fishpart('Eye','142740',.55,.29*side,.074,.19,.05,.18)
    fishpart('Spark','FFFFFF',.59,.32*side,.11,.065,.035,.061)
float_base=piece('Float',None,(0,0,0),(.42,.42,.6),'FFF7C2')
float_top=piece('Cap of float',None,(0,0,.25),(.44,.44,.28),'F65023')
float_top.parent=float_base
float_top.location.z=.55
float_top.scale=(1.04,1.04,.52)
line=[piece('Fishing line',None,(0,0,0),(.027,.027,1),'F1F6D9') for _ in range(9)]
for start,length in ranges.values():
    for f in sorted(set(list(range(start,start+length+1,4))+[start+length])):
        scene.frame_set(f)
        bones=rig.pose.bones
        pt=bones['Right Shoulder'].matrix@V((.5,0,-1.34))
        q=bones['Rod'].matrix.to_quaternion()
        bend=bones['Bend'].matrix.to_quaternion()
        def put(o,pt,q):
            o.location=pt
            o.rotation_mode='QUATERNION'
            o.rotation_quaternion=q
            o.keyframe_insert(data_path='location',frame=f)
            o.keyframe_insert(data_path='rotation_quaternion',frame=f)
        put(handle,pt,q)
        put(spool,pt+q@V((-.22,-.28,.5)),q@bones['Reel'].matrix.to_quaternion())
        put(cup,pt,Q())
        for i,o in enumerate(poles):
            a=q@Q().slerp(bend,(i/8)**1.7)
            step=a@V((0,0,.605))
            put(o,pt+step*.5,a)
            pt=pt+step
        name=next(n for n,val in ranges.items() if val[0]==start)
        age=(f-start)/60
        u=min(1,max(0,(age-.21)/.64))
        if name in ('show','stow'):u=1
        s=min(1,max(.001,(1-age/.45) if name=='stow' else 1)) if name in fish_keys else .001
        catch.scale=(s,s,s)
        catch.keyframe_insert(data_path='scale',frame=f)
        palm=bones['Left Shoulder'].matrix@V((-.5,0,-1.34))+V((0,0,.52))
        point=V((0,6.9,-3.68)).lerp(palm,u)+V((0,0,15*u*(1-u)))
        put(catch,point,bones['Catch'].matrix_basis.to_quaternion())
        put(tail,V((-.7,0,0)),bones['Tail'].matrix_basis.to_quaternion())
        bob=pt+V((0,0,-.95))
        water=V((0,6.9,-3.62+.09*sin(f*.15)))
        if name=='cast':
            alpha=max(0,min(1,(age-.18)/.37))
            bob=bob.lerp(water,alpha)+V((0,0,8*alpha*(1-alpha)))
        if name in ('wait','bite','strike','reel','fight'):bob=water
        if name=='land':bob=point.lerp(bob,max(0,min(1,(age-.75)*9)))
        put(float_base,bob,Q())
        edge=bob+V((0,0,.33))
        def knot(u):return pt.lerp(edge,u)-V((0,0,u*(1-u)*(pt-edge).length*.18))
        for i,link in enumerate(line):
            a,b=knot(i/len(line)),knot((i+1)/len(line))
            link.scale.z=(b-a).length+.009
            link.keyframe_insert(data_path='scale',frame=f)
            put(link,(a+b)*.5,(b-a).to_track_quat('Z','Y'))
for o in [handle,spool,cup,float_base,float_top]+poles+line:
    for f in (1,ranges['collect'][0]):
        o.hide_render=o.hide_viewport=(o==cup)==(f==1)
        o.keyframe_insert(data_path='hide_render',frame=f)
        o.keyframe_insert(data_path='hide_viewport',frame=f)
for i in range(7):
    piece('Deck',None,(0,-4.2+i*1.4,-3.18),(7,1.38,.34),'D3884A' if i%2 else 'E99B58')
piece('Sea',None,(0,0,-3.8),(200,200,.1),'169EBD')
for j in range(32):
    piece('Foam',None,(6*cos(j*1.6)+3,(j*5.7)%14-7,-3.72),(.86+j%3*.31,.095,.03),'74DAE2')
scene.world=bpy.data.worlds.new("Day")
scene.world.color=(.72,.82,.97)
sun=bpy.data.lights.new('Sun','SUN')
sun.energy=2.1
sun.angle=.16
o=bpy.data.objects.new('Sun',sun)
scene.collection.objects.link(o)
o.rotation_euler=(.42,-.35,.15)
cam=bpy.data.objects.new('Camera',bpy.data.cameras.new('Lens'))
scene.collection.objects.link(cam)
scene.camera=cam
cam.location=(13,14,4.25)
cam.rotation_euler=(V((0,1.2,1.02))-cam.location).to_track_quat('-Z','Y').to_euler()
cam.data.type='ORTHO'
cam.data.ortho_scale=23.8
scene.render.engine='CYCLES'
scene.cycles.samples=6
scene.cycles.max_bounces=2
scene.cycles.use_denoising=False
scene.view_settings.view_transform='Standard'
scene.render.resolution_x=960
scene.render.resolution_y=540
scene.render.resolution_percentage=100
scene.frame_set(ranges["wait"][0])
bpy.ops.object.select_all(action="DESELECT")
rig.select_set(True)
bpy.context.view_layer.objects.active=rig
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(base/'Angler.blend'),compress=True)
runpy.run_path(str(base/'bake.py'))
