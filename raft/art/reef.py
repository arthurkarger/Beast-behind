"""blender -b -P raft/art/reef.py. Build the editable tide pool and bake its clips."""
import bpy, json, runpy
from math import sin,cos,pi,radians
from mathutils import Vector as V, Matrix as Mat
from pathlib import Path
base=Path(__file__).resolve().parent
bpy.ops.wm.read_factory_settings(use_empty=True)
scene=bpy.context.scene
scene.render.fps=30
A=Mat(((1,0,0),(0,0,-1),(0,1,0)))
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
    o.parent=n
    o.location=A@V(pos)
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
def pivot(name,pos,parent=None):
    obj=bpy.data.objects.new(name,None)
    scene.collection.objects.link(obj)
    obj.parent=parent
    obj.location=A@V(pos)
    obj.empty_display_size=.2
    obj['key']=name
    return obj
def joint(owner,name,pos,pose,parent=None):
    n=pivot(name,pos,parent if parent else owner)
    n.rotation_mode='QUATERNION'
    n['owner']=owner.name
    for f in range(0,61,5):
        xyz,angles=pose(f*pi/30)
        n.location=A@(V(pos)+V(xyz))
        n.rotation_quaternion=(A@turn(*angles)@A.transposed()).to_quaternion()
        n.keyframe_insert(data_path='rotation_quaternion',frame=f+1)
        n.keyframe_insert(data_path='location',frame=f+1)
    return n
def disk(n,name,c,x,y,z,wide,high,deep):
    part(n,name,c,(x,y,z),(high,wide,deep),turn(z=90),'tube')
ink,foam,lemon='122844','FFF3CD','FFC652'
zero=(0,0,0)
# Overlapping shell plates, hinged paddles and neck. Nose points along -Z.
n=pivot('Turtle',(-3,2,1))
disk(n,'Belly','FFE19A',0,-.11,0,2.58,.43,3.19)
disk(n,'Rim','BF742B',0,.14,0,2.83,.28,3.4)
disk(n,'Shell','356448',0,.34,0,2.59,.45,3.14)
for j in range(3):
    part(n,'Scute',['628B38','90AB42','5F8D3C'][j],(0,.621-.085*abs(j-1),.91*(j-1)),(1.03,.32,.87),turn(x=(j-1)*12),'stud')
for s in [-1,1]:
    for j in range(3):
        part(n,'Scute',['95BC44','75A234','9BC348'][j],(s*(.868-.112*abs(j-1)),.491-.1*abs(j-1),.87*(j-1)),(.694,.3,.8),turn(x=(j-1)*14,z=-s*23))
    d=joint(n,'Paddle'+str(s),(s*1,-.08,-.74),lambda a:(zero,(9*cos(a),s*(14+20*cos(a)),s*(32*sin(a)-6))))
    part(d,'Flipper','36B584',(.49*s,0,.1),(1.18,.32,.72),turn(y=-s*15))
    tri(d,'Paddle','289876',(.64*s,0,-.27),(.63*s,0,.56),(1.84*s,-.04,.79),.24)
    part(d,'Spot','ACDF71',(.82*s,.17,.105),(.31,.06,.24),turn(y=-s*17))
    d=joint(n,'Foot'+str(s),(.78*s,-.1,.96),lambda a:(zero,(14*sin(a+.4),s*(29+7*cos(a)),0)))
    part(d,'Toe','4FC17A',(s*.09,0,.29),(.59,.25,.93))
head=joint(n,'Neck',(0,.03,-1.56),lambda a:((0,.06*sin(a),0),(6+6*sin(a),7*cos(a),0)))
part(head,'Head','61D687',(0,.07,-.47),(1.08,.86,1.12))
part(head,'Chin','FFE59A',(0,-.263,-.51),(1.09,.27,1.09))
for s in [-1,1]:
    part(head,'Eye',ink,(s*.487,.161,-.824),(.17,.31,.32))
    part(head,'Sparkle','FFFFFF',(s*.57,.24,-.89),(.044,.104,.102))
    part(head,'Nose','258368',(s*.18,.003,-1.05),(.088,.08,.055))
    part(head,'Freckle','28AB7A',(s*.545,.245,-.34),(.054,.18,.21))
part(head,'Smile','723B32',(0,-.115,-1.059),(.58,.052,.05))
# Manta with a second delayed joint on each wing.
n=pivot('Manta',(2.45,3.8,-2.2))
blue,navy,teal='21639C','123962','41C4DD'
part(n,'Back',navy,(0,0,-.04),(1.96,.58,2.39))
part(n,'Belly','C1F0E8',(0,-.32,-.06),(1.92,.22,2.25))
tri(n,'Tail base',blue,(-1.03,0,1),(1.03,0,1),(0,0,2.14),.43)
for s in [-1,1]:
    d=joint(n,'Wing'+str(s),(.93*s,0,0),lambda a:(zero,(4*cos(a),0,s*26*sin(a))))
    tip=joint(n,'Tip'+str(s),(s*1.39,0,.25),lambda a:(zero,(0,0,s*24*sin(a-1.34))),d)
    tri(d,'Fin',blue,(-.07*s,0,-1.18),(s*1.46,0,.01),(-.07*s,0,1.26),.44)
    tri(d,'Fin',blue,(1.46*s,0,.01),(1.46*s,0,1.13),(-.07*s,0,1.26),.44)
    tri(tip,'Fin',blue,(-.045*s,0,-.28),(-.045*s,0,.91),(1.83*s,0,.92),.32)
    tri(tip,'Rim',teal,(-.04*s,.17,.78),(-.04*s,.17,.93),(1.64*s,.17,.91),.045)
    for j in range(3):
        disk(d,'Spot',teal,.39*s*(j+1),.228,.34+sin(j*4)*.43,.21,.041,.27)
    part(n,'Horn',blue,(s*.785,.01,-1.54),(.36,.28,.92),turn(x=11,y=-s*16))
    part(n,'Horn tip',foam,(s*.923,.115,-1.955),(.36,.29,.23),turn(x=17,y=-s*16))
    part(n,'Eye',ink,(s*.903,.19,-1.043),(.31,.36,.39))
    part(n,'Sparkle','FFFFFF',(s*.962,.26,-1.232),(.104,.104,.04))
    tri(n,'Mark',teal,(.12*s,.304,-.81),(.42*s,.304,-.12),(.84*s,.304,.08),.035)
for i in range(3):
    parent=n if not i else tail
    tail=joint(n,'Whip'+str(i),(0,0,1.8 if not i else .83),lambda a:(zero,(7*cos(a-.66*i),13*sin(a-.66*i),0)),parent)
    part(tail,'Whip',navy,(0,0,.4),(.18-i*.038,.135-i*.022,.9))
# Bell contracts against the separate skirt and trailing tentacles.
n=pivot('Jelly',(-.03,1.55,2.6))
cap=joint(n,'Crown',zero,lambda a:((0,.16*sin(a),0),(0,4*cos(a),0)))
disk(cap,'Bell','FF70B4',0,.31,0,1.55,.59,1.55)
disk(cap,'Bell','FCABD5',0,.65,0,.93,.2,.93)
disk(n,'Bell','AD4AD6',0,0,0,1.92,.35,1.92)
disk(n,'Glow','FFA5DB',0,-.18,0,1.91,.095,1.91)
for i in range(6):
    h=i*pi/3
    d=joint(n,'Tendril'+str(i),(.59*sin(h),-.16,.59*cos(h)),lambda a:((0,.12*sin(a+.84),0),(-cos(h)*(13+16*sin(a-.8)),0,sin(h)*(13+16*sin(a-.8)))))
    l=1.07+.47*(i%2)
    part(d,'Silk','F875B5' if i%2 else 'B977EA',(0,-l*.5,0),(.137,l,.137))
    part(d,'Glow','FFD7EB',(0,-l,0),(.182,.22,.182))
    part(cap,'Dot','FFF4C5',(.76*sin(h),.38,.76*cos(h)),(.153,.134,.153))
# Shallow basalt outcrop. Keep the three harvest sockets clear.
n=pivot('Shoal',(0,-.6,0))
for i,(x,y,z,w,h,d,c,r) in enumerate([
    (0,-8.79,0,10.2,15.22,8.9,'244F6C',-13),
    (-2.4,-10.5,.82,8.25,12.56,9.4,'236279',28),
    (.3,-2.08,0,9.4,3.63,8.23,'398893',7),
    (0,-.5,0,9.34,.72,7.94,'D89655',0),
    (0,-.14,0,9.42,.28,8,'FFDA86',0),
    (-4,-2.6,-2.8,3.12,4,3.8,'489C9E',19),
    (4,-4,2,3.27,6.6,5.5,'31758B',26)]):
    part(n,'Stratum',c,(x,y,z),(w,h,d),turn(y=r),'stud' if i==4 else 'box')
def coral(x,z,k):
    tint=['FF5B48','FF905E','FFD072'] if k else ['A94099','FD5A81','FF9987']
    for a,y,w,h,r,i in [(0,.99,.39,2.2,-6,0),(-.55,.96,1.28,.35,-15,0),(-1,1.42,.33,1.1,9,1),(.54,1.57,1,.34,5,1),(.96,1.94,.34,1.16,-14,1),(.16,2.24,.35,.44,-6,2),(-1.08,2,.33,.28,9,2),(1.11,2.54,.34,.31,-14,2)]:
        part(n,'Staghorn',tint[i],(x+a,y*.91,z), (w,h*.94,.39),turn(z=r))
coral(-3,-2.8,1)
coral(3,-2.79,0)
for j in range(3):
    x,z=[(-3.73,2.92),(.13,-3.32),(3.69,2.95)][j]
    for a,r in enumerate([-26,0,24]):
        part(n,'Kelp',['168F66','52BA45','9FD942'][a],(x-(a-1)*.46,.52+.24*(a==1),z+.2*sin(a*4)),(.37,1.34+.52*(a==1),.25),turn(x=12,y=j*22,z=r))
for a in range(3):
    x,z,h=2.6+.63*a,-2+.46*(a%2),.83+.35*(a%2)
    disk(n,'Sponge','9055D7',x,h*.5,z,.6,h,.6)
    disk(n,'Lip','D689FF',x,h,z,.66,.15,.66)
    disk(n,'Pore','5D3896',x,h+.081,z,.4,.04,.4)
for x,y,z,w in [(-4,-.56,-3,2.4),(-4,-1.19,-3.7,2.8),(4.61,-.93,2,2.44),(4.83,-1.52,2,3.12),(4.91,-2.21,2,2.36)]:
    disk(n,'Fan','FA705B',x,y,z,w,.22,w*.9)
    disk(n,'Lip','FFA071',x,y-.12,z,w+.11,.16,w*.9+.11)
for i,(name,c,h) in enumerate([('Clay','BE5034','F39156'),('Sand','F5B93D','FFF0AF'),('CopperOre','D65B27','FFA048'),('IronOre','708AAB','D2E7F6')]):
    n=pivot(name,((-2.62,0,.15) if i==0 else (0,0,2.08) if i==1 else (2.58,0,.15) if i==2 else (0,0,-1.43)))
    n.location.z=-.6
    if i<2:
        part(n,'Mound',c,(0,.23,0),(2.07,.5,1.38),turn(y=14),'stud')
        part(n,'Top',h,(.21,.52,-.07),(1.14,.27,.83),turn(y=-13))
        part(n,'Chip',c,(-1.02,.14,.59),(.62,.32,.54),turn(y=-23))
        if i==1:
            for s in [-1,0,1]:part(n,'Conch','FF9970' if s else 'FFF4DD',(-.13+s*.138,.71,.08),(.132,.13,.45),turn(y=s*23))
    else:
        part(n,'Host','344960',(0,.42,0),(2.15,1.01,1.72),turn(y=15,z=-5),'stud')
        for j in range(3):
            x,z=.69*(j-1),-.39 if j==1 else .33
            a=turn(x=8,y=-32+26*j,z=26-26*j)
            hgt=.9+.55*(j==1)
            part(n,'Ore',c,(x,hgt,z),(.68,1.08,.76),a)
            part(n,'Seam',h,V((x,hgt,z))+a@V((0,.52,0)),(.69,.19,.77),a)
# Deck extension kit. Edge pieces span 8 studs including the common seam caps.
red,brick,brick2,metal,iron,board,oak,dark,gold='932F26','C24A30','EC7440','27384D','68869D','E18B3E','AE542A','693022','FFBE41'
for stove in [False,True]:
    n=pivot('Stove' if stove else 'Kiln',(4 if stove else -2,0,16))
    w,d= (4,2.84) if stove else (3.72,3.43)
    part(n,'Hearth',metal,(0,.19,0),(w,.38,d))
    for i in range(3):
        for s in [-1,1]:
            part(n,'Brick',[brick,brick2,brick][(i+s)%3],(s*(w*.5-.5),.672+.62*i,0),(.94,.61,d-.1),kind='stud' if i==2 else 'box')
        part(n,'Brick',brick2 if i==0 else red,(0,.672+.62*i,-.37 if i==1 else 0),(w-1,.61,d-.11-(.74 if i==1 else 0)))
    part(n,'Mouth',metal,(0,1.31,d/2-.29),(w-1.92,.7,.2))
    part(n,'Embers','FF8035',(0,1.2,d/2-.14),(w-2.21,.28,.18))
    for i in [-1,0,1]:
        part(n,'Grate',iron,(i*.39,1.28,d/2-.026),(.093,.79,.135))
    part(n,'Rim',metal,(0,2.313,0),(w+.08,.23,d+.07))
    if not stove:
        disk(n,'Firepot','B8422A',0,2.91,-.39,2.59,1.04,2.39)
        disk(n,'Hoop',metal,0,3.32,-.39,2.74,.26,2.51)
        disk(n,'Stack',iron,0,3.72,-.39,1.24,.61,1.22)
        disk(n,'Cap',metal,0,4.03,-.39,1.48,.19,1.46)
        disk(n,'Void','101D2D',0,4.13,-.39,1.14,.04,1.14)
        part(n,'Tray',iron,(0,2.47,1.28),(2.42,.14,.91))
        part(n,'Output',gold,(0,2.73,1.29),(1.41,.39,.69))
    else:
        for j in range(7):part(n,'Rack',iron,(.535*(j-3),2.48,0),(.23,.14,2.7))
        for s in [-1,1]:
            part(n,'Meal' if s<0 else 'Second','FFAB53',(s*.87,2.68,0),(.94,.28,1.96),turn(y=15*s))
n=pivot('Armored',(0,0,24))
for i in range(4):
    part(n,'Board',[board,oak,'D57939','E49D4A'][i],(0,-.3,2*i-3),(8,.6,2),kind='stud')
for i in range(4):
    a=turn(y=i*90)
    def rim(name,c,x,y,z,size):part(n,name,c,a@V((x,y,z)),size,a)
    rim('Steel',metal,0,-.43,3.78,(8,.98,.44))
    rim('Lip',iron,0,-.18,3.69,(7.88,.55,.61))
    for j in [-1,1]:
        rim('Strap',iron,2.43*j,-.67,3.1,(.55,.74,1.8))
        rim('Rivet',foam,2.43*j,-.22,3.993,(.23,.23,.057))
    rim('Trim',gold,0,-.49,3.99,(2.9,.14,.056))
for s in [-1,1]:part(n,'Float',navy,(s*2.46,-1,0),(6.61,1.48,1.48),turn(y=90),'tube')
n=pivot('Window',(-3,0,28))
for j in range(4):part(n,'Board',oak if j%2 else board,(0,[.5,1.5,6.5,7.5][j],0),(7.66,1,.43),kind='stud')
for s in [-1,1]:
    part(n,'Jamb',dark,(s*3.53,4,0),(.59,4.1,.48))
    part(n,'Pane','87DDE6',(s*1.65,4,0),(3.3,4,.14))
    part(n,'Sill',dark,(0,4+s*1.89,0),(7.36,.31,.61))
    part(n,'Trim',gold,(0,4+s*1.89,-.315),(7.36,.081,.058))
part(n,'Mullion',oak,(0,4,0),(.23,3.9,.33))
part(n,'Rail',oak,(0,4,0),(6.95,.21,.33))
n=pivot('Lamp',(5,0,28))
for j in [1,2]:
    part(n,'Rail',board if j==2 else oak,(0,j*1.28,0),(7.67,.47,.4),kind='stud')
part(n,'Post',dark,(0,2.22,0),(.6,4.44,.61))
for h in [.28,3.81,4.39,5.56]:
    disk(n,'Copper','DE6831',0,h,0,1.36 if h>4 else .956,.23,1.36 if h>4 else .956)
disk(n,'Wick','FFE590',0,4.98,0,.98,1.03,.98)
for s in [-1,1]:
    for a in [-1,1]:part(n,'Cage',metal,(s*.421,5,a*.421),(.1,1.16,.1))
disk(n,'Cap','8E3F25',0,5.78,0,.95,.24,.95)
disk(n,'Knob',gold,0,5.98,0,.39,.22,.39)
scene.frame_start,scene.frame_end=1,60
scene.frame_set(8)
scene.world=bpy.data.worlds.new('Lagoon')
scene.world.color=(.13,.48,.64)
for name,loc,power,color in [('Key',(3,6,11),2300,(1,.94,.81)),('Rim',(-6,-4,8),1800,(.59,.91,1)),('Bounce',(-6,6,4),530,(1,.82,.53))]:
    l=bpy.data.lights.new(name,'AREA')
    l.energy,l.size,l.color=power,7,color
    obj=bpy.data.objects.new(name,l)
    scene.collection.objects.link(obj)
    obj.location=loc
    obj.rotation_euler=(-V(loc)).to_track_quat('-Z','Y').to_euler()
cam=bpy.data.objects.new('Cove',bpy.data.cameras.new('Lens'))
scene.collection.objects.link(cam)
scene.camera=cam
cam.location=(6,21,10)
cam.rotation_euler=(V((0,0,1.4))-cam.location).to_track_quat('-Z','Y').to_euler()
cam.data.type='ORTHO'
cam.data.ortho_scale=15.7
scene.render.engine='CYCLES'
scene.cycles.samples=5
scene.cycles.max_bounces=2
scene.cycles.use_denoising=False
scene.view_settings.view_transform='Standard'
scene.render.resolution_x,scene.render.resolution_y=864,486
scene.render.resolution_percentage=100
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(base/'ReefLife.blend'),compress=True)
runpy.run_path(str(base/'bake_reef.py'))
