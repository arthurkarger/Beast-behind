"""Run with blender -b --python-exit-code 1 -P raft/art/shark.py.
Articulated, hard-edged reef shark. Positions are in studs, nose facing -Z.
The armature is the animation source. The kit needs no external asset IDs."""
import bpy, json, runpy
from math import sin,cos,pi,radians
from mathutils import Vector as V, Matrix as Mat
from pathlib import Path
base=Path(__file__).resolve().parent
bpy.ops.wm.read_factory_settings(use_empty=True)
scene=bpy.context.scene
scene.render.fps=30
A=Mat(((1,0,0),(0,0,-1),(0,1,0)))
bones=[
    ('Spine',0,(0,0,0)),
    ('Head',1,(0,0,-1.25)),
    ('Jaw',2,(0,-.22,-2.03)),
    ('Waist',1,(0,0,1.0)),
    ('Peduncle',4,(0,0,2.23)),
    ('Fluke',5,(0,0,3.34)),
    ('LeftFin',1,(-1.03,-.29,-.63)),
    ('RightFin',1,(1.03,-.29,-.63)),
]
rig=bpy.data.objects.new('Breakwater',bpy.data.armatures.new('Reef shark'))
scene.collection.objects.link(rig)
bpy.context.view_layer.objects.active=rig
rig.select_set(True)
rig.show_in_front=True
rig.data.display_type='STICK'
rig['order']=json.dumps([b[0] for b in bones])
bpy.ops.object.mode_set(mode='EDIT')
for name,parent,location in bones:
    bone=rig.data.edit_bones.new(name)
    bone.head=A@V(location)
    bone.tail=bone.head+V((0,.5,0))
    if parent:bone.parent=rig.data.edit_bones[bones[parent-1][0]]
bpy.ops.object.mode_set(mode='OBJECT')
def turn(x=0,y=0,z=0):
    return Mat.Rotation(radians(x),3,'X')@Mat.Rotation(radians(y),3,'Y')@Mat.Rotation(radians(z),3,'Z')
palette={}
def material(c):
    if c not in palette:
        m=bpy.data.materials.new(c)
        m.diffuse_color=tuple((i/255)**2.2 for i in bytes.fromhex(c))+(1,)
        palette[c]=m
    return palette[c]
meshes={}
def shape(kind):
    if kind not in meshes:
        if kind=='wedge':
            m=bpy.data.meshes.new(kind)
            m.from_pydata([(x,y,z) for x in (-.5,.5) for y,z in [(-.5,-.5),(-.5,.5),(.5,.5)]],[],
                          [(0,1,2),(5,4,3),(0,3,4,1),(1,4,5,2),(2,5,3,0)])
            m.update()
        else:
            if kind=='tube':
                bpy.ops.mesh.primitive_cylinder_add(vertices=16,radius=.5,depth=1)
                bpy.context.object.data.transform(Mat.Rotation(pi/2,4,'Y'))
            else:bpy.ops.mesh.primitive_cube_add(size=1)
            o=bpy.context.object
            m=o.data
            bpy.data.objects.remove(o,do_unlink=True)
        m.materials.append(material('FFFFFF'))
        meshes[kind]=m
    return meshes[kind]
def part(n,name,c,pos,size,rot=None,kind='box'):
    o=bpy.data.objects.new(name,shape(kind))
    scene.collection.objects.link(o)
    o['part'],o['kind']=name,kind
    o.material_slots[0].link='OBJECT'
    o.material_slots[0].material=material(c)
    o.parent=rig
    o.parent_type='BONE'
    o.parent_bone=bones[n-1][0]
    o.location=A@(V(pos)-V(bones[n-1][2]))-V((0,.5,0))
    o.rotation_mode='QUATERNION'
    o.rotation_quaternion=(A@(rot if rot is not None else Mat.Identity(3))).to_quaternion()
    o.scale=size
def tri(n,name,c,a,b,d,thick):
    # Split on the altitude so the silhouette survives export to WedgeParts.
    pts=list(map(V,(a,b,d)))
    i=max(range(3),key=lambda i:(pts[i-1]-pts[(i+1)%3]).length)
    tip,left,right=pts[i],pts[i-1],pts[(i+1)%3]
    axis=(right-left).normalized()
    foot=left+axis*(tip-left).dot(axis)
    y=(tip-foot).normalized()
    for corner in [left,right]:
        if (foot-corner).length<.012: continue
        z=(foot-corner).normalized()
        part(n,name,c,(tip+corner)*.5,(thick,(tip-foot).length,(foot-corner).length),
             Mat((y.cross(z),y,z)).transposed(),'wedge')
navy,back,blue,edge,side,foam='193653','295685','3A76A5','72BED5','60A3C6','FFF2D4'
teeth,ink,belly,lip,red='FFFFF1','0C213A','D3ECE2','411F37','AD4245'
part(1,'Flank',blue,(0,.04,-.18),(2.45,1.35,2.85))
part(1,'Back',back,(0,.75,-.24),(1.76,.56,2.76))
part(1,'Main stripe',side,(0,-.28,-.2),(2.5,.55,2.81))
part(1,'Ventral',belly,(0,-.73,-.24),(2.09,.52,2.71))
part(1,'Keel',foam,(0,-.97,-.36),(1.36,.21,2.12))
for s in [-1,1]:
    part(1,'Shoulder',back,(s*.96,.68,-.22),(.62,.36,2.78),turn(z=-s*34))
    part(1,'Countershade',belly,(s*1.029,-.59,-.25),(.49,.28,2.68),turn(z=s*41))
    for j in range(3):
        part(1,'Gill',navy,(s*1.26,.06,-1.2+.236*j),(.078,.79-j*.12,.078),turn(x=13))
    part(1,'Wake',edge,(s*1.253,-.19,.51),(.054,.109,1.13),turn(x=-8))
    n=7 if s<0 else 8
    tri(n,'Pectoral',back,(s*.88,-.24,-1.07),(s*1.05,-.33,.57),(s*3.24,-.86,1.49),.225)
    tri(n,'White tip',belly,(s*2.64,-.71,.79),(s*2.61,-.72,1.22),(s*3.28,-.87,1.54),.231)
    tri(n,'Leading edge',blue,(s*1.04,-.22,-.9),(s*1.15,-.23,-.61),(s*2.77,-.65,.98),.24)
tri(1,'Dorsal',navy,(0,.93,-.96),(0,.94,1.11),(0,2.58,.69),.26)
tri(1,'Fin light',back,(0,1.04,-.88),(0,1.04,.12),(0,2.53,.68),.273)
tri(1,'Dorsal tip',edge,(0,2.15,.24),(0,2.15,.8),(0,2.62,.69),.281)
part(2,'Crown',back,(0,.52,-1.79),(1.81,.8,1.33),turn(x=9))
part(2,'Cheeks',blue,(0,.2,-1.98),(2.31,1.03,1.51),turn(x=4))
part(2,'Bridge',blue,(0,.26,-2.81),(1.93,.81,1.51),turn(x=10))
part(2,'Snout',side,(0,.023,-3.5),(1.51,.45,.55),turn(x=10))
part(2,'Lip',foam,(0,-.165,-3.13),(1.89,.22,1.09))
part(2,'Palate',lip,(0,-.307,-2.89),(1.82,.17,1.47))
part(3,'Mouth',red,(0,-.44,-2.87),(1.75,.13,1.45))
part(3,'Chin',foam,(0,-.66,-2.79),(1.82,.34,1.6),turn(x=-8))
part(3,'Jaw base',belly,(0,-.76,-2.19),(1.91,.41,1.02))
part(2,'Throat',belly,(0,-.61,-1.72),(2.11,.6,1.05))
for s in [-1,1]:
    part(2,'Mask',navy,(s*1.131,.217,-2.32),(.14,.6,.72),turn(x=9))
    for name,x,y,z,d,c in [('Eye',1.215,.19,-2.32,.515,foam),('Iris',1.25,.19,-2.36,.414,'FFAC39'),
                           ('Pupil',1.282,.191,-2.395,.305,ink),('Glint',1.314,.249,-2.465,.111,teeth)]:
        part(2,name,c,(s*x,y,z),(.067,d,d),kind='tube')
    part(2,'Brow',navy,(s*1.236,.43,-2.32),(.179,.14,.8),turn(x=14))
    part(2,'Nostril',ink,(s*.46,.018,-3.771),(.18,.08,.068))
    part(2,'Cheek stripe',edge,(s*1.16,-.182,-1.99),(.07,.14,1.34),turn(x=5))
    part(3,'Gum',lip,(s*.88,-.47,-2.84),(.086,.15,1.5))
    for j in range(4):
        z=-2.43-.306*j
        part(2,'Tooth',teeth,(s*.917,-.34,z),(.106,.208,.208),turn(x=45))
    for j in range(3):
        part(3,'Fang',teeth,(s*.879,-.399,-2.588-.306*j),(.093,.171,.171),turn(x=45))
for j in range(-2,3):
    part(2,'Incisor',teeth,(.328*j,-.336,-3.615),(.213,.213,.131),turn(z=45))
for j in range(-2,2):
    part(3,'Incisor',teeth,(.335*j+.17,-.408,-3.584),(.16,.16,.096),turn(z=45))
part(4,'Haunch',blue,(0,.04,1.7),(1.82,1.31,1.61))
part(4,'Saddle',back,(0,.666,1.52),(1.4,.42,1.18),turn(x=14))
part(4,'Belly',belly,(0,-.51,1.61),(1.72,.48,1.39),turn(x=-12))
for s in [-1,1]:
    part(4,'Stripe',edge,(.922*s,-.148,1.75),(.06,.155,1.49),turn(x=-6))
    tri(4,'Pelvic',blue,(.69*s,-.4,1.34),(.69*s,-.54,2.11),(1.38*s,-.69,2.29),.13)
part(5,'Stem',blue,(0,.033,2.83),(1.07,.99,1.5))
part(5,'Lower',belly,(0,-.39,2.75),(.92,.26,1.39),turn(x=-9))
tri(5,'Second dorsal',back,(0,.42,2.49),(0,.49,3.19),(0,.97,3.19),.21)
part(6,'Hinge',blue,(0,.03,3.58),(.71,.77,.73))
tri(6,'Upper',back,(0,0,3.28),(0,.02,4.01),(0,1.98,4.83),.31)
tri(6,'Lobe',blue,(0,.03,3.24),(0,.53,3.48),(0,1.85,4.73),.32)
tri(6,'Lower lobe',blue,(0,.06,3.25),(0,0,3.96),(0,-1.36,4.59),.28)
tri(6,'Top tip',edge,(0,1.47,4.28),(0,1.51,4.67),(0,2,4.86),.35)
tri(6,'Bottom tip',belly,(0,-1.01,4.24),(0,-1.03,4.46),(0,-1.37,4.6),.29)
# Stagger the tail beat down the chain. The attack and latch use independent
# anticipation, extension and jaw keys. All offsets are local to the bone pivot.
clips={}
start=1
for clip,dur,amp,cycles in [('cruise',44,1,1),('pursuit',24,1.37,1),('port',32,1.19,1),
    ('starboard',32,1.19,1),('dive',36,1,1),('rise',30,1.2,1),('load',24,.8,1),
    ('lunge',18,1.36,1),('chew',24,.75,1),('recoil',16,.97,1),('escape',36,1.72,2)]:
    clips[clip]=[start,dur]
    scene.timeline_markers.new(clip,frame=start)
    for frame in range(0,dur+1,2):
        u=frame/dur
        t=2*pi*u*cycles
        pulse=sin(u*pi)
        yaw=amp*3*sin(t)
        roll=amp*2.6*sin(t-.85)
        jaw=-2.6-1.8*sin(t-.64)
        pitch=1.3*cos(t)
        nod,bank,spread,surge,heave=0,0,0,0,0
        if clip in ['port','starboard']:
            bank=1 if clip=='port' else -1
        if clip in ['rise','dive']:
            pitch+=(16 if clip=='rise' else -17)*(.63+.37*pulse)
            spread=9 if clip=='rise' else -11
        if clip=='load':
            jaw-=24*u*u
            pitch+=6*u
            spread=16*u
            nod=5*u
        if clip=='lunge':
            jaw=-31+25*max(0,min(1,(u-.22)*2.6))
            pitch+=6-11*u
            spread=15-26*u
            nod=8*cos(u*pi)
            surge=.34*pulse
        if clip=='chew':
            # Jaw closes at 60% of the cycle, synchronized with server damage.
            clamp=(1+cos(2*pi*(u-.60)))*.5
            jaw=-33+32*clamp
            pitch+=7+4*clamp
            nod=6-9*clamp
            surge=.92+.59*clamp
            heave=.19*clamp
            spread=6
            yaw*=.33
        if clip=='recoil':
            pitch-=11*pulse
            yaw+=11*sin(t)*pulse
            roll-=23*pulse
            jaw-=16*pulse
            surge=-.3*pulse
        if clip=='escape':
            pitch-=15*pulse
            spread=9*pulse
        for i,r in enumerate([
            turn(pitch,yaw,roll-14*bank),
            turn(nod,-yaw*.57+bank*8,1.3*sin(t)),
            turn(jaw),
            turn(.7*cos(t),amp*8.4*sin(t-.92)-bank*11),
            turn(2*cos(t-1),amp*12*sin(t-1.85)-bank*7),
            turn(2*cos(t-1.5),amp*20.5*sin(t-2.84)-bank*3),
            turn(2*cos(t),-spread*.45,-4*sin(t-.95)-spread+bank*8),
            turn(2*cos(t),spread*.45,4*sin(t-.95)+spread+bank*8)]):
            bone=rig.pose.bones[bones[i][0]]
            bone.rotation_mode='QUATERNION'
            bone.rotation_quaternion=(A@r@A.transposed()).to_quaternion()
            bone.keyframe_insert(data_path='rotation_quaternion',frame=start+frame,group=bone.name)
            if not i:
                bone.location=V((0,surge,heave+.033*sin(t)))
                bone.keyframe_insert(data_path='location',frame=start+frame,group=bone.name)
    start+=dur+3
rig['clips']=json.dumps(clips)
rig.animation_data.action.name='Breakwater • reef shark'
for curve in rig.animation_data.action.fcurves:
    for pt in curve.keyframe_points:
        pt.interpolation='BEZIER'
        pt.handle_left_type=pt.handle_right_type='AUTO_CLAMPED'
scene.frame_end=start-3
scene.frame_set(1)
scene.world=bpy.data.worlds.new('Lagoon')
scene.world.color=(.105,.49,.68)
for n,loc,power,color in [('Key',(4,5,9),1250,(1,.91,.77)),('Rim',(-3,-4,7),1400,(.56,.94,1)),('Bounce',(4,4,-3),270,(.47,.88,1))]:
    l=bpy.data.lights.new(n,'AREA')
    l.energy,l.size,l.color=power,6,color
    obj=bpy.data.objects.new(n,l)
    scene.collection.objects.link(obj)
    obj.location=loc
    obj.rotation_euler=(-V(loc)).to_track_quat('-Z','Y').to_euler()
cam=bpy.data.objects.new('Reef camera',bpy.data.cameras.new('Lens'))
scene.collection.objects.link(cam)
scene.camera=cam
cam.location=(14,9,3.6)
cam.rotation_euler=(V((0,0,.4))-cam.location).to_track_quat('-Z','Y').to_euler()
cam.data.type='ORTHO'
cam.data.ortho_scale=11.9
scene.render.engine='CYCLES'
scene.cycles.samples=6
scene.cycles.max_bounces=2
scene.cycles.use_denoising=False
scene.view_settings.view_transform='Standard'
scene.render.resolution_x=960
scene.render.resolution_y=540
scene.render.resolution_percentage=100
bpy.ops.object.select_all(action='DESELECT')
rig.select_set(True)
bpy.context.view_layer.objects.active=rig
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(base/'ReefShark.blend'),compress=True)
runpy.run_path(str(base/'bake_shark.py'))
