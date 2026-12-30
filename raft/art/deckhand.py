"""blender -b raft/art/Angler.blend -P raft/art/deckhand.py
Create a separate action library from the fishing mannequin. X right, Y forward.
Angles are pitch, spread and twist in degrees. The hips counter the torso.
"""
import bpy,json,math,runpy
from pathlib import Path
from mathutils import Vector as V, Quaternion as Q
base=Path(__file__).resolve().parent
scene=bpy.context.scene
rig=bpy.data.objects['Angler']
rig.name='Deckhand'
rig.animation_data_clear()
for obj in list(scene.objects):
    if obj.parent!=rig and obj!=rig and obj.type not in ('LIGHT','CAMERA') and not obj.name.startswith(('Deck','Foam','Sea')):
        bpy.data.objects.remove(obj,do_unlink=True)
scene.timeline_markers.clear()
for b in rig.pose.bones:b.matrix_basis.identity()
joints=['RootJoint','Neck','Right Shoulder','Left Shoulder','Right Hip','Left Hip','Rod']
rig['bones']=json.dumps(joints)
rig.data.bones['Rod']['purpose']='Handheld tool orientation in character space'
def angle(a):
    x,y,z=(a,0,0) if isinstance(a,(int,float)) else a
    return Q((0,0,1),math.radians(z)) @ Q((0,1,0),math.radians(y)) @ Q((1,0,0),math.radians(x))
def pose(t,lean=0,twist=0,right=4,left=1,step=0,lift=0,head=0,roll=0,advance=0,grip=-19):
    body=angle((lean,roll,twist))
    feet=(step,-step) if isinstance(step,(int,float)) else step
    def arm(a,s):return angle((a,-5*s,0) if isinstance(a,(int,float)) else a)
    angles=[body,angle((head-.6*lean,-roll*.58,-twist*.73)),arm(right,1),arm(left,-1),
            body.inverted()@angle(feet[0]),body.inverted()@angle(feet[1]),angle(grip)]
    # Rotate around the pelvis, keeping the feet close to the support plane.
    shift=body@V((0,0,1))-V((0,0,1))+V((0,advance,lift))
    return t,shift,angles
clips={}
def clip(name,impact,*keys):
    assert all(a[0]<b[0] for a,b in zip(keys,keys[1:]))
    clips[name]=(impact,keys)
P=pose
clip('idle',0,P(0),P(39,1,3,7,3,0,.027,2,-1),P(79,0,-2,3,-1,0,0,-2,1),P(116,1,-4,6,5,0,.022,1,0),P(150))
clip('walk',0,P(0,-4,-8,-25,29,28,-.12,1,2),P(5,-5,-5,-17,21,14,-.06,1,3),
     P(10,-3,1,6,1,(0,9),.025,0,0),P(15,-3,5,20,-15,-18,-.02,0,-2),
     P(19,-4,8,29,-25,-28,-.12,1,-2),P(24,-5,5,21,-17,-14,-.06,1,-3),
     P(29,-3,-1,1,6,(9,0),.025),P(34,-3,-5,-15,20,18,-.02,0,2),P(38,-4,-8,-25,29,28,-.12,1,2))
clip('run',0,P(0,-13,-13,-51,66,47,-.19,1,4),P(4,-16,-7,-32,47,(11,-32),-.08,1,3),
     P(8,-11,4,29,-13,(-34,27),.12,0,-1),P(11,-12,11,61,-43,(-49,51),.045,0,-3),
     P(13,-13,13,66,-51,-47,-.19,1,-4),P(17,-16,7,47,-32,(-32,11),-.08,1,-3),
     P(21,-11,-4,-13,29,(27,-34),.12,0,1),P(24,-12,-11,-43,61,(51,-49),.045,0,3),P(26,-13,-13,-51,66,47,-.19,1,4))
clip('jump',4,P(0,-12,0,-25,-36,12,-.18),P(5,6,-8,88,38,(27,-18),.08,14),P(12,0,-11,131,66,(39,-29),.03,8),P(23,-6,-4,92,42,(24,-19),0,-5))
clip('fall',0,P(0,-6,-4,92,42,(24,-19),0,-5),P(12,-8,4,(45,-57,18),(63,56,-14),(16,-13),0,-22),P(35,-9,4,(61,-69,12),(75,64,-12),(13,-15),0,-19))
clip('land',4,P(0,-8,1,(36,-42,0),(44,51,0),15),P(4,-27,4,48,37,30,-.17,-17,4),P(9,-18,4,-6,4,21,-.08,-11,2),P(17,3,-3,-16,-12,1,0,4),P(25))
# Keep local swim poses compact. Roblox rotates the root to the swimming direction.
clip('swim',0,P(0,-9,-10,(156,-18,0),(-24,24,0),(18,-13),.03,22,-13),
     P(7,-12,-5,(101,-38,5),(31,66,-6),(1,3),-.015,25,-5),
     P(14,-8,3,(35,-47,2),(124,38,7),(-14,17),0,20,8),
     P(20,-9,10,(-24,-24,0),(156,18,0),(-13,18),.03,22,13),
     P(27,-12,5,(31,-66,6),(101,38,-5),(3,1),-.015,25,5),
     P(34,-8,-3,(124,-38,-7),(35,47,-2),(17,-14),0,20,-8),
     P(40,-9,-10,(156,-18,0),(-24,24,0),(18,-13),.03,22,-13))
ready=lambda t:P(t,-2,-6,38,9,4,0,-4)
clip('hold',0,ready(0),P(32,0,-9,43,13,5,.025,2,-1),ready(70))
clip('equip',11,P(0,-6,-5,-21,5,0,-.04,-12),P(6,-5,-21,(-33,-18,0),24,9,-.06,-16,5,0,-63),P(13,4,2,73,19,6,0,3,-5,0,6),ready(22))
clip('stow',9,ready(0),P(6,1,-12,51,16,7,-.02,-11,3),P(12,-9,-25,(-26,-18,0),25,6,-.08,-13,4,0,-61),P(18))
clip('charge',0,ready(0),P(9,-12,10,62,28,9,-.13,-4),P(23,9,-29,(143,-18,-14),53,19,-.09,4,-7),P(38,12,-36,(164,-23,-18),69,21,-.11,2,-9))
clip('throw',6,P(0,12,-36,(164,-23,-18),69,21,-.11,2,-9),P(5,-5,0,125,28,15,-.09,3,2,.11),P(9,-23,26,87,-31,19,-.11,-4,7,.2),P(16,-15,19,49,-17,12,-.04,-6,3),P(28,-4,3,62,18,6))
clip('pull',12,P(0,-12,6,68,(53,7,-33),14,-.11,-8),P(5,-17,9,76,(71,6,-31),16,-.13,-12),P(12,9,-15,28,(52,5,-45),17,-.08,3,-5),P(19,7,-17,18,36,14,-.07,0,-3),P(28,-12,6,68,(53,7,-33),14,-.11,-8))
for name,wind,hit,turn,down,contact in [('axe',129,48,41,-16,16),('pick',164,50,19,-29,18),('hammer',112,42,14,-19,13),('build',137,55,23,-24,17)]:
    clip(name,contact,ready(0),P(5,3,-turn*.52,78,26,11,-.07,-6,-3,0,4),
         P(contact-5,11,-turn,(wind,-17,-13),(53,13,-9),17,-.09,-10,-7,0,(46,5,-22)),
         P(contact,down,turn*.58,(hit+18,0,13),-8,18,-.16,-15,5,.11,(-74,-6,17)),
         P(contact+3,down-4,turn*.66,(hit+5,0,16),-16,19,-.18,-16,7,.08,(-91,0,18)),
         P(contact+9,-8,3,36,1,10,-.08,-10,2,0,-51),ready(contact+17))
clip('dig',19,ready(0),P(8,6,-28,(102,-14,-12),(73,5,-30),18,-.11,-13,-6,-.06,(-8,0,-18)),
     P(19,-37,8,(39,1,9),(47,8,-19),21,-.31,-20,5,.18,(-156,0,9)),P(24,-39,14,30,(36,4,-29),20,-.34,-20,6,.1,-147),
     P(34,-9,39,99,64,13,-.09,3,4,-.14,-83),ready(46))
clip('spear',10,P(0,0,-7,41,19,7,0,0,0,0,-81),P(6,7,-36,(-12,-14,3),56,17,-.12,1,-6,-.12,-74),
     P(10,-12,22,(99,2,9),-33,24,-.13,-5,5,.19,-92),P(13,-13,24,94,-41,23,-.11,-6,7,.15,-96),P(18,-7,2,56,-9,16,-.12,-4,1,0,-91),P(26,0,-7,41,19,7,0,0,0,0,-81))
clip('harpoon',14,ready(0),P(8,-7,-12,(82,2,17),(84,2,-40),13,-.09,0,4,0,-87),P(14,-6,-14,(86,3,16),(89,3,-42),14,-.1,0,4,0,-90),
     P(17,10,-24,69,58,18,-.11,5,-7,-.11,-66),P(25,3,-16,76,54,10,-.07,1,-3,0,-78),ready(41))
clip('hurt',3,P(0),P(3,17,-14,(34,-21,7),(52,16,-13),13,-.06,16,-9,-.12),P(8,8,-8,26,45,9,-.11,-7,-6),P(15,-9,5,19,21,4,-.1,-13,3),P(24))
clip('death',39,P(0),P(6,16,-15,54,25,12,-.1,21,-10),P(17,-24,16,39,12,25,-.48,-26,14),P(30,-49,17,94,54,(-15,-28),-1.03,-43,16),
     P(39,-88,4,(132,-21,7),(88,44,0),(-86,-77),-1.52,-51,2,.12),P(44,-80,5,118,83,(-80,-75),-1.46,-47,5),P(62,-88,4,117,76,(-88,-84),-1.52,-54,2))
clip('perch',0,P(0,-4,0,-18,-18,(22,18),0,-4),P(27,-1,3,-15,-16,(11,29),.037,3,-1),P(65,-5,-4,-17,-14,(31,10),.004,-6,2),P(101,-4,0,-18,-18,(22,18),0,-4))
# Supine, head towards -Z. Offset the pelvic pivot so torso and legs
# lie symmetrically on the mattress with a little room for the pillow.
clip('lie',0,P(0,90,0,5,3,(90,90),1,-62,0,1.47),
    P(51,89,1,7,5,(90,89),1.052,-65,0,1.47),P(115,90,0,5,3,(90,90),1,-62,0,1.47))
clip('gasp',0,P(0,-13,4,45,30,5,0,8),P(14,-4,-3,54,46,3,.084,32,-2),P(23,-7,1,44,45,7,.037,14,1),P(39,-13,4,45,30,5,0,8))
clip('eat',13,P(0),P(7,-8,-13,(68,8,22),21,6,-.03,-18,4),P(13,-3,5,(115,0,65),26,6,0,-9,2),P(18,4,6,(104,0,61),18,4,.025,-3),P(24,-2,7,(113,0,63),20,5,0,-9),P(29,1,4,(79,2,45),17,3,.015,1),P(38))
clip('drink',18,P(0),P(9,-6,-9,(74,6,34),18,6,-.03,-13,5),P(18,8,4,(125,1,61),9,8,.01,23,-4),P(26,6,5,(122,0,58),11,6,0,18,-3),P(32,3,1,(90,1,39),6,5,0,6),P(44))
clip('bandage',19,P(0),P(9,-7,6,(49,4,44),(61,5,-19),7,-.06,-27,4),P(19,-14,13,(69,11,61),(51,12,-20),12,-.08,-36,5),P(28,-9,6,(41,6,53),(65,7,-15),8,-.06,-28,1),P(37,-13,9,(66,13,62),(54,9,-14),11,-.1,-32,4),P(49))
for name,reach,off,low,hit in [('gather',34,16,-28,10),('plant',21,8,-37,16),('harvest',32,21,-34,14),('chest',59,3,-21,17),('station',66,19,-11,12),('revive',42,2,-38,20)]:
    keys=[P(0),P(hit//2,low*.44,-off,18,23,9,-.12,-13,4),
          P(hit,low,off,(reach+18,3,11),(reach-off,5,-12),19,-.25,-26,5,.14)]
    if name=='revive':keys.extend([P(28,-21,-4,62,62,13,-.12,-19),P(36,-41,0,41,43,20,-.28,-28,1,.14)])
    end=keys[-1][0]
    keys.extend([P(end+8,low*.41,-off*.57,88 if name in ('chest','harvest','revive') else 39,48,13,-.1,-13,-3),P(end+19)])
    clip(name,hit,*keys)
# Brace with the left palm and drive the right hand down at the impact marker.
clip('craft',17,P(0),P(7,-8,-7,(84,4,20),(60,7,-16),10,-.09,-12,3),
     P(12,-6,-12,(126,8,22),(65,7,-19),11,-.08,-16,5),
     P(17,-22,12,(59,3,25),(67,5,-15),18,-.19,-25,-6,.08),
     P(21,-15,7,(74,5,18),(56,7,-18),14,-.12,-19,-3),
     P(29,-11,0,(65,6,42),(70,6,-28),7,-.07,-11,1),P(41))
# Hand keyed chains, in frames. Trident, wood and steel follow different
# attack lines. A blade draws wide arcs, with a reverse cut for the return.
# In water counter-rotate the shoulders, scull with the free hand and
# keep the hips available to swim. Contact frames sync the audio and VFX.
for wet in (False, True):
    prefix='dive' if wet else 'deck'
    brace,rock=(23,10) if wet else (9,3)
    for tool,bias,reach,weight in [('Spear',0,0,0),('IronSpear',9,6,1),('Fang',17,10,2),('CoralBlade',-6,4,1)]:
        blade=tool=='CoralBlade'
        for n in (1,2,3):
            wind,through,rise,bank=[(-31,21,0,5),(34,-28,-15,-7),(-23,36,18,9)][n-1]
            wind+=(-bias if n!=2 else bias)
            hit=8+weight+(2 if n==3 else 0)+wet
            force=1 if n<3 else 1.3
            back=[9,55,128][n-1] if not blade else [124,71,164][n-1]
            sweep=[-59,49,-21][n-1] if blade else [-14,25,-10][n-1]
            finish=32 if blade else 10
            lead=36 if wet else 8
            guard=lambda t:P(t,-3,-8,(42+lead*.26,-7,3),brace,6,0,0,-rock,0,-81)
            clip(prefix+tool+str(n),hit,
                guard(0),
                P(hit-5,6,wind*.67,(back*.7+16,-13,sweep*.53),(39+lead,12,-19),13,-.06,0,-bank,-.08,(-65+rise,3,sweep*.84)),
                P(hit-3,8,wind,(back+bias,-18-bias,sweep),(62+lead,rock,-26),18,-.115,3,-bank*1.25,-.145,(-62+rise*1.8,7,sweep)),
                P(hit,-(9+reach*.41)*force,through,(97+rise*.34,4,6),(lead-40,19+rock,-12),22*force,-.11,-2,bank,.17*force,(-90+rise*.24,0,0)),
                P(hit+3,-12*force,through*1.25,(82-rise,-9,finish if n!=2 else -finish),(-18,32+rock,15),21,-.14,-7,bank+rock*.32,.13,(-102-rise*.91,0,-sweep*.81)),
                P(hit+8,-7,through*.43,58,lead*.68,16,-.087,0,bank*.64,0,(-89,3,-sweep*.32)),
                guard(hit+16+weight))
    for tool,load,recoil in [('DepthGun',10,9),('Harpoon',13,17)]:
        h=load+wet
        clip(prefix+tool+'1',h,
            P(0,-4,-10,51,brace,7,0,0,-rock,0,-78),
            P(h-5,-5,-21,(72,-6,14),(69,6,-29),12,-.04,1,rock,0,-84),
            P(h,-8,-12,(91,2,19),(93,3,-43),15,-.10,0,rock,0,-90),
            P(h+3,recoil,-26,(101+recoil,-4,13),(89,4,-21),19,-.14,7,-rock,-.15,-90+recoil),
            P(h+8,3,-14,79,62,14,-.06,1,0,-.04,-83),
            P(h+16,-6,-11,57,(73,11,-48),13,-.06,-12,rock,0,-68),
            P(h+29,-4,-10,51,brace,7,0,0,-rock,0,-78))

def write(rig,names,clips):
    start=1
    ranges={}
    for name,(hit,keys) in clips.items():
        ranges[name]=[start,keys[-1][0],hit]
        scene.timeline_markers.new(name,frame=start)
        prev={}
        for f,loc,angles in keys:
            for i,(bone,q) in enumerate(zip(names,angles)):
                b=rig.pose.bones[bone]
                b.rotation_mode='QUATERNION'
                if bone in prev and q.dot(prev[bone])<0:q.negate()
                prev[bone]=q
                b.rotation_quaternion=q
                b.keyframe_insert(data_path='rotation_quaternion',frame=start+f,group=bone)
                if not i:
                    b.location=loc
                    b.keyframe_insert(data_path='location',frame=start+f,group=bone)
        start+=keys[-1][0]+6
    rig['clips']=json.dumps(ranges)
    rig.animation_data.action.name=rig.name+' | 60 fps'
    for curve in rig.animation_data.action.fcurves:
        for k in curve.keyframe_points:
            k.handle_left_type=k.handle_right_type='AUTO_CLAMPED'
    return start-6
scene.frame_end=write(rig,joints,clips)
exec(compile((base/'crab.py').read_text(),'crab.py','exec'))
scene.camera.location=(8,11,2.8)
scene.camera.rotation_euler=(V((0,.38,-.4))-scene.camera.location).to_track_quat('-Z','Y').to_euler()
scene.camera.data.ortho_scale=10.7
scene.frame_set(1)
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(base/'Deckhand.blend'),compress=True)
runpy.run_path(str(base/'bake_deck.py'))
