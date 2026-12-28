"""blender -b -P raft/art/reef.py. Build the editable tide pool and bake its clips."""
import bpy, json, runpy
from math import sin,cos,pi,radians,atan2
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
            if kind=='oval':
                bpy.ops.mesh.primitive_uv_sphere_add(segments=16, ring_count=10, radius=.5)
                for p in bpy.context.object.data.polygons:p.use_smooth=True
            elif kind=='tube':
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
    if name in ('Bell','Glow','Fleck'):
        m=material(c)
        m.use_nodes=True
        node=m.node_tree.nodes.get('Principled BSDF')
        node.inputs['Base Color'].default_value=m.diffuse_color
        if name=='Bell':
            node.inputs['Alpha'].default_value=.61
        else:
            node.inputs['Emission Color'].default_value=m.diffuse_color
            node.inputs['Emission Strength'].default_value=1.1
    o.parent=n
    o.location=A@V(pos)
    o.rotation_mode='QUATERNION'
    o.rotation_quaternion=(A@(rot if rot is not None else Mat.Identity(3))).to_quaternion()
    o.scale=size
    return o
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
        xyz,angles,*pulse=pose(f*pi/30)
        if pulse:
            n.scale=(pulse[0],)*3
            n['breath']=True
            n.keyframe_insert(data_path='scale',frame=f+1)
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
n=pivot('Turtle',(-4.66,2.84,.31))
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
n=pivot('Manta',(3.75,3.8,-2.2))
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
# Local Y is up in the game. All surfaces below have a native Roblox equivalent.
def oval(root,label,c,pt,size,r=None):
    return part(root,label,c,pt,size,r,'oval')

def stalk(root,label,c,a,b,width,end_pad=.018):
    a,b=V(a),V(b)
    axis=b-a
    r=V((1,0,0)).rotation_difference(axis.normalized()).to_matrix()
    part(root,label,c,(a+b)*.5,(axis.length+end_pad,width,width),r,'tube')

# Moon nettle. A short power stroke closes the skirt, then it opens more slowly.
def stroke(a):
    return (.5+.5*cos(a+.38*cos(a)))**2
n=pivot('Jelly',(4.58,2.49,2.84))
cap=joint(n,'Crown',zero,lambda a:((0,.115*stroke(a),0),(0,3*sin(a),0),1-.165*stroke(a)))
oval(cap,'Bell','FF8EDB',(0,.32,0),(2.08,1.29,2.08))
oval(cap,'Bloom','EB409F',(0,.235,0),(1.56,1.11,1.56))
oval(cap,'Pearl','FFDAFC',(0,.766,0),(.68,.183,.68))
oval(n,'Heart','8825C9',(0,-.078,0),(1.25,.48,1.25))
oval(n,'Glow','FFADCB',(0,-.232,0),(.84,.29,.84))
for i in range(10):
    h=i*pi/5
    r=turn(y=i*36)
    oval(cap,'Lappet','D44CEF' if i%2 else 'F652BC', r@V((0,.003,.804)),(.626,.424,.473),r)
    oval(cap,'Glow','FFC1F1',r@V((0,-.101,.978)),(.384,.08,.095),r)
    y=.57 if i%2 else .729
    radius=.963 if i%2 else .816
    w=.09 if i%2 else .153
    oval(cap,'Fleck','FFF4FC',r@V((0,y,radius)),(w,w*.93,.068),r@turn(x=-38 if not i%2 else -21))
    if not i%2:
        oval(cap,'Fleck','FFF4FC',r@V((.159,.668,.855)),(.073,.083,.068),r@turn(x=-34))
        oval(cap,'Canal','FF95BE',r@V((0,.591,.468)),(.132,.123,.674),r@turn(x=32))
        oval(cap,'Petal','FE73B5',r@V((0,.052,.515)),(.283,.351,.64),r@turn(x=-21))
# Folded short mouth ribbons interleaved with six longer, tapered stinging filaments.
for i in range(3):
    r=turn(y=120*i+26)
    arm=joint(n,'Veil'+str(i),r@V((0,-.21,.218)),
              lambda a:(zero,(-10*cos(i*2.09)+9*sin(a-i),11*cos(a+i),10*sin(i*2.09)+8*cos(a-i))))
    for j,(x,y,z,w,angle,c) in enumerate([
        (0,-.155,.035,.35,32,'FC62AF'),(.042,-.415,.092,.36,-18,'FF80C9'),
        (-.043,-.653,.148,.285,24,'FF9ECB'),(.009,-.875,.167,.232,-20,'FFCED5')]):
        oval(arm,'Frill',c,r@V((x,y,z)),(w,.452,.165),r@turn(x=-15,z=angle))
for i in range(6):
    h=pi*i/3
    u=V((sin(h),0,cos(h)))
    side=V((cos(h),0,-sin(h)))
    length=[1.87,1.37,1.74,1.54,1.94,1.4][i]/3
    parent=n
    for j in range(3):
        def flow(a):
            # Alternate the curvature. Delay the travelling bend further down each strand.
            phase=a-.96*j-.39*i
            bend=[15,-19,12][j]+[15,24,28][j]*sin(phase)
            slip=12*cos(phase+.47*i)
            shift=u*(-.12*stroke(a))+V((0,.115*stroke(a),0)) if j==0 else zero
            return shift,(-cos(h)*bend+sin(h)*slip,0,sin(h)*bend+cos(h)*slip)
        origin=u*.695+V((0,-.056,0)) if not j else V((0,-length,0))
        d=joint(n,'Silk%d_%d'%(i,j),origin,flow,parent)
        w=(.109,.078,.052)[j]
        colors=['B24DEA','DC78FD','FFA2EC'] if i%2 else ['EA468F','FF73AB','FFAFCD']
        bend=side*(.042 if (j+i)%2 else -.042)
        mid=V((0,-length*.48,0))+bend
        stalk(d,'Thread',colors[j],zero,mid,w)
        stalk(d,'Thread',colors[j],mid,(0,-length,0),w*.85)
        if j==2:oval(d,'Glow','FFE2BA',(0,-length,0),(.096,.15,.096))
        parent=d

# Three ledges. Silhouettes, tiers and colonies vary, but the mining sockets are fixed.
import random
def shelf(n,variant):
    rnd=random.Random(820+variant)
    # A stepped core reaches into the deep water, broad shoulders support the sand.
    for j,(x,z,w,d,top,angle) in enumerate([
        (0,0,7.36,6.39,-.16,6),(-2.45,-1.36,4.1,4.83,-.29,-18),
        (2.35,-1.61,4.64,4.46,-.23,23),(2.68,1.63,3.3,3.23,-.4,-12),
        (-2.25,1.57,3.93,3.56,-.37,14)]):
        r=turn(y=angle+rnd.uniform(-6,6))
        bottom=-16.6 if not j else -rnd.uniform(5,10)
        part(n,'Basalt',('164563','215676','155673','276780','225776')[j],
            (x,(top+bottom)/2,z),(w,top-bottom,d),r)
        part(n,'Reef rock',('327C8C','31818D','367E94','3B8D96','328892')[j],
            (x,top-.69,z),(w+.31,1.57,d+.23),r)
    # Broken peripheral ledges, never a single rectangular slab.
    for j in range(10):
        h=.6283*j+variant*.34
        x,z=4.43*sin(h),3.64*cos(h)
        y=rnd.uniform(-2.54,-.68)
        w,d=rnd.uniform(1.68,2.96),rnd.uniform(1.48,2.44)
        r=turn(y=h*57.2958+rnd.uniform(-21,21),z=rnd.uniform(-9,9))
        part(n,'Step',rnd.choice(['2D7084','235C7F','337D8B']),(x,y-2.8,z),(w,5.7,d),r)
        part(n,'Patina',rnd.choice(['5CB8A1','59B5AC','368F9B']),(x,y,z),(w+.09,.42,d+.08),r)
    for x,z,w,d,y,a in [(0,.12,8.24,4.27,0,1),(-.26,-2.13,7.69,2.94,-.045,-4),
                         (-1.57,2.25,4.56,2.65,-.06,8),(1.96,2.16,3.97,2.69,-.042,-9)]:
        part(n,'Sandstone','C4804B',(x,y-.364,z),(w+.09,.51,d+.09),turn(y=a))
        part(n,'Lagoon sand','FFDA88',(x,y-.137,z),(w,.274,d),turn(y=a),'stud')
    for j in range(11):
        h=j*2.399+variant*.78
        x,z=3.86*sin(h),3.29*cos(h)
        w=rnd.uniform(.53,1.03)
        part(n,'Boulder',rnd.choice(['438EA0','46A4A1','4EA19D','357689']),(x,-.154,z),
             (w,rnd.uniform(.55,.93),w*.91),turn(x=rnd.uniform(-17,17),y=j*36,z=12))
    for j in range(15):
        x,z=rnd.uniform(-3.5,3.5),rnd.uniform(-2.72,2.79)
        if (abs(x)>1.32 and abs(z)<1.1) or (abs(x)<1.39 and z>.96):continue
        w=rnd.uniform(.09,.33)
        part(n,'Gravel',rnd.choice(['F9B869','FFF1AF','E69E62']),(x,.012,z),
             (w,.08,w*rnd.uniform(.51,1.22)),turn(y=j*57,z=11))

    # Low undergrowth fills the seams without growing across a collection prompt.
    for j,(x,z) in enumerate([(-1.976,1.6),(-3.32,-1.227),(1.068,-1.306),
                              (-1.61,-1.58),(3.21,1.34),(1.83,2.87),(-.94,3.14)]):
        angle=variant*99+57*j
        colors=[sea,lime,mint][(variant+j)%3]
        w=rnd.uniform(.45,.89)
        for i in range(6):
            r=turn(y=angle+i*137,x=0)@turn(x=59-9*i)
            length=w*(.89+.21*sin(i*2.19))
            pos=V((x,-.117,z))+r@V((0,length*.45,0))
            oval(n,'Rosette',colors[1+i%3],pos,(w*.271,length,w*.146),r)
    # Small plating colonies grow out from the ledge below the sand lip.
    for x,z,y,a in [(-2.54,3.83,-.5,0),(3.96,2.48,-.46,47),(-4.012,-.56,-.48,-80)]:
        r=turn(y=a)
        colors=[('FFB45B','F66F43'),('FD80B8','E83C7A'),('9E80E2','713B9F')][variant]
        for j in range(4):
            pos=V((x,y,z))+r@V((.47*sin(j*2.7),-.233*j,.115*j))
            w=1.34+.46*cos(j*1.24)
            rot=r@turn(x=-4+6*sin(j),z=-9+14*cos(j))
            oval(n,'Bracket',colors[0],pos,(w,.182,w*.76),rot)
            oval(n,'Plate',colors[1],pos+rot@V((0,.039,-.046)),(.951*w,.177,w*.689),rot)

    # Colonies anchor in an uneven bed of limestone at the bases of the taller corals.
    for j,(x,z) in enumerate([(-2.42,-2.37),(2.07,-2.46),(.18,-2.82),(-3.4,1.82),(3.59,2.16)]):
        for k in range(3):
            r=turn(y=j*59+k*127)
            pt=V((x,-.03,z))+r@V((0,.025,.43))
            w=rnd.uniform(.736,1.127)
            oval(n,'Limestone',['669B8C','82BDA1','579891'][k],pt,(w,.491+.179*sin(k),w*.691),r)
            for i in range(2):
                direction=r@turn(x=13+17*i,z=21-i*38)
                p=pt+direction@V((0,.276,.161))
                oval(n,'Sprig',('159F70','97DC39')[i],p,(.156,.372+.26*rnd.random(),.135),direction)
    # Finger sponges with asymmetric rows of little corallites.
    for x,z,j in [(-1.44,-2.076,0),(1.22,-2.25,1)]:
        shades=[('D95658','FFB13F','FFEB83'),('94479D','E866B4','FFC6BC')][(j+variant)%2]
        for k in range(6):
            a=turn(y=137*k+53*j)
            orient=a@turn(x=14+6*k)
            foot=V((x,-.097,z))+a@V((0,0,.162))
            h=rnd.uniform(.53,.91)
            point=foot+orient@V((0,h,0))
            stalk(n,'Finger',shades[0],foot,point,.142)
            oval(n,'Bud',shades[1],point,(.203,.283,.203),orient)
            oval(n,'Polyp',shades[2],point+orient@V((0,.121,0)),(.104,)*3)

def antler(n,origin,yaw,scale,palette,seed):
    # Stagger the forks in depth. Light growing ends make the outer contour readable.
    rnd=random.Random(seed)
    r=turn(y=yaw)
    def point(x,y,z):return V(origin)+r@(V((x,y,z))*scale)
    def shoot(a,b,w,k):
        stalk(n,'Acropora',palette[k],a,b,w*scale,w*scale*.37)
    spine=[point(*p) for p in [(0,-.16,0),(-.11,.54,.06),(.09,1.09,.095),(.02,1.57,.14),(.16,2.06,.084)]]
    for k in range(4):
        shoot(spine[k],spine[k+1],.38-.054*k,min(k,2))
        oval(n,'Knuckle',palette[min(k,2)],spine[k],((.383-.049*k)*scale,)*3)
    def twig(p,dir,w):
        q=p+dir
        shoot(p,q,w,2)
        e=q+dir.normalized()*.126*scale
        shoot(q,e,w*.87,3)
        oval(n,'Polyp',palette[3],e,(w*.87*scale,)*3)
    twig(spine[-1],r@V((-.042,.245,.01))*scale,.157)
    for k,(level,x,y,z) in enumerate([(1,-.84,.42,.05),(1,.78,.37,-.32),
                                     (2,-.51,.56,-.51),(2,.57,.35,.41),(3,-.47,.34,.21)]):
        root=spine[level]
        s=1 if x>0 else -1
        mid=root+r@V((x*.62,y*.31,z*.56))*scale
        end=root+r@V((x,y,z))*scale
        shoot(root,mid,.257 if level==1 else .195,level-1)
        shoot(mid,end,.206 if level==1 else .17,1)
        for offset in (-1,1):
            twig(end,r@V((offset*rnd.uniform(.084,.31),rnd.uniform(.22,.53),rnd.uniform(-.22,.21)))*scale,.142)
        if k<2:twig(mid,r@V((-.12*s,.33,.235))*scale,.15)
        if k!=2:twig(end,r@V((-.12*s,.168,.28))*scale,.111)
        oval(n,'Knuckle',palette[1],end,(.211*scale,)*3)
        oval(n,'Knuckle',palette[1],mid,(.23*scale,)*3)

def fan(n,origin,yaw,scale,pal):
    # A perforated gorgonian with branching ribs and crosslinks, flared at the top.
    r=turn(y=yaw)
    def point(t,h):
        return V(origin)+r@(V((t*(.17+h*.72),h-.087*abs(t)*h,.156*sin(4*t+h)+t*t*.24))*scale)
    def line(a,b,w,k):stalk(n,'Seafan',pal[k],a,b,w*scale,.041)
    line(point(0,-.19),point(0,.63),.295,0)
    prev=None
    for i in range(9):
        t=(i-4)/4+.04*sin(2.67*i)
        u=point(t,.75)
        v=point(t,1.226+.138*cos(i*4))
        w=point(t,1.77+.098*sin(i*4)-.183*t*t)
        top=point(t,2.09+.178*cos(i*2)-.28*t*t)
        if not i%2:line(point(0,.56),u,.148,0)
        line(u,v,.118,1)
        line(v,w,.1,1)
        line(w,top,.09,2)
        bud=top+r@V((.124*scale,-.047,.012))
        line(w,bud,.074,2)
        flare=w+r@V((-.161*scale,.188*scale,.034))
        line(w,flare,.062,2)
        oval(n,'Corallite',pal[3],flare,(.083*scale,)*3)
        oval(n,'Tip',pal[3],top,(.103*scale,)*3)
        if i%2:
            knot=w+r@V((.193,-.04,.02))
            line(v,knot,.066,2)
            line(knot,bud,.061,2)
        if prev:
            conn=(prev[1]+w)*.5+r@V((.041,.039,.023))
            line(prev[1],conn,.057,2)
            line(conn,w,.06,2)
            if not i%2:line(conn,prev[2],.057,2)
            line(prev[0],u,.092,1)
            line(prev[1],v,.077,1)
            line(prev[0] if i%2 else u,v if i%2 else prev[1],.069,1)
            if i%2:line(prev[2],w,.067,2)

        prev=u,v,w

def cups(n,origin,scale,pal,yaw):
    for i,(x,z,h,w,tilt) in enumerate([(-.39,.051,.86,.43,19),(.042,.16,1.26,.54,-3),
                                          (.43,-.155,.72,.39,-19),(-.12,-.34,.53,.36,12)]):
        a=turn(y=yaw)
        r=a@turn(x=9*sin(i*2),z=tilt)
        foot=V(origin)+a@V((x,-.145,z))*scale
        for k,(label,y,d,rad) in enumerate([('Sponge',.33*h,.78*h,.87),('Flare',.8*h,.38*h,1),
                                             ('Lip',h,.12,1.09),('Pore',h+.061,.023,.749)]):
            part(n,label,pal[k],foot+r@V((0,y*scale,0)),(d*scale,w*rad*scale,w*rad*scale),r@turn(z=90),'tube')

def scrolls(n,origin,yaw,scale,pal):
    r=turn(y=yaw)
    for j,(x,y,z,w) in enumerate([(-.41,.18,.28,1.69),(.56,.296,.12,1.5),(-.15,.52,-.27,1.82),
                                  (-.52,.704,.192,1.34),(.43,.892,-.18,1.27),(-.18,1.059,.026,.956)]):
        pt=V(origin)+r@V((x,y,z))*scale
        rot=r@turn(x=11*cos(j*3),y=j*18,z=-9+13*sin(j*4))
        for k,(a,h) in enumerate([(1,0),(.925,.041),(.61,.069)]):
            oval(n,'Montipora',pal[k],pt+rot@V((0,h*scale,0)),(a*w*scale,.167*scale,a*w*.756*scale),rot)
        if j in (0,3,4):
            for off in [-.21,.02,.26]:
                oval(n,'Bud',pal[0],pt+rot@V((off,.119,.073))*scale,(.107*scale,)*3)
    stalk(n,'Pedestal',pal[2],V(origin)+V((0,-.28,0)),V(origin)+V((0,.95*scale,0)),.53*scale)

def star(n,x,y,z,yaw):
    for i in range(5):
        r=turn(y=yaw+i*72)
        pt=V((x,y,z))
        tri(n,'Seastar','FF673C',*[pt+r@V(p) for p in [(-.12,0,.061),(.12,0,.061),(0,0,.51)]],.088)
        oval(n,'Spine','FFC954',pt+r@V((0,.057,.212)),(.061,.056,.061))
    oval(n,'Seastar','FF8D3B',(x,y+.032,z),(.337,.146,.337))

def meadow(root,tag,pos,yaw,s,palette,phase,feather=False):
    # Each clump rocks around its buried foot, with different phases along the shelf.
    n=joint(root,tag,pos,lambda a:(zero,(4*sin(a+phase),2*cos(a+phase),7*cos(a+phase)+2*sin(2*a+phase))))
    r=turn(y=yaw)
    if feather:
        for k in (-1,1):
            def at(h):
                return r@V((k*(.095+.39*h)+.12*sin(h*5.8),h*(2.14+.36*k)-.09,.24*h*h+.116*k))*s
            for i in range(4):stalk(n,'Kelp',palette[0],at(i/4),at((i+1)/4),s*(.094-.011*i))
            for j in range(9):
                f=.152+.104*j
                side=1 if j%2 else -1
                a=at(f)
                b=a+r@V((side*(.33+.135*sin(f*pi)),.37+.05*k,.142*cos(j*4)))*s
                if j==8:b=a+r@V((.14*k,.414,.15))*s
                orient=V((0,1,0)).rotation_difference((b-a).normalized()).to_matrix()
                oval(n,'Blade',palette[1+(j//3)%3],(a+b)*.5,(.236*s,(b-a).length+.06,.091*s),orient)
    else:
        # Two angled sections and a pointed tip, with a widening middle and a twisted edge.
        for i in range(6):
            h=1.02+.84*((i*17+2)%7)/6
            r=turn(y=yaw+137.51*i)
            spread=.31+.53*(1.86-h)
            def point(x,y,z):return r@V((x,y,z))*s
            base=point(0,-.155,.128)
            l=point(-.171,h*.56,.148+spread*.29)
            m=point(.151,h*.56,.148+spread*.29)
            t=point(.142*sin(4*i),h,.17+spread)
            tri(n,'Eelgrass',palette[i%3],base,l,m,.081*s)
            tri(n,'Leaf',palette[i%3+1],l,t,m,.08*s)

sea=['086A63','12A87C','45CF74','BBEB59']
mint=['065F72','119486','23C7A4','7CF4AC']
lime=['327443','67AD35','9BD73E','DBFA66']
flame=['AE315B','F04B52','FF8058','FFDB85']
berry=['722472','B03692','FF539D','FFB4AC']
golden=['B55926','E98620','FFBA30','FFEC94']
violet=['5931A2','9547D2','D984FF','411F68']
plum=['AF335F','E65286','FF9DB3','742356']
sun=['C75421','F68B22','FFDB69','8E371E']

n=pivot('Shoal',(0,-.6,0))
shelf(n,0)
antler(n,(-2.38,0,-2.35),-19,1.07,flame,6)
fan(n,(1.67,-.018,-2.72),17,1.17,berry)
scrolls(n,(3.42,-.07,-1.77),26,.82,['FFD368','FF922A','EF652F'])
scrolls(n,(-3.61,-.18,2.15),-41,.84,['FFB6BB','F55D87','BC2965'])
cups(n,(2.84,-.07,2.61),1.12,violet,34)
cups(n,(-.74,0,-1.61),.68,sun,121)
star(n,1.46,.074,1.18,17)
meadow(n,'ForestA',(-.52,-.06,-2.79),-15,1.12,sea,0,True)
meadow(n,'RibbonA',(-2.33,-.05,2.41),18,.88,mint,1.7)
meadow(n,'BorderA',(3.52,-.09,1.54),56,.78,lime,3.2)
meadow(n,'TuftA',(-3.68,-.11,-1.64),10,.77,lime,4.5)

n=pivot('Terrace',(17,-.6,0))
shelf(n,1)
scrolls(n,(2.77,0,-2.14),63,1.31,['FFE585','FB8D43','DC4141'])
scrolls(n,(1.42,-.081,-2.57),-28,.92,['FFD3A3','FF6966','C13465'])
scrolls(n,(-2.91,-.12,2.75),-6,.68,['E0C1FF','A465EC','763ADB'])
antler(n,(-2.11,-.03,-2.26),34,1.26,berry,44)
antler(n,(3.15,-.12,2.61),-40,.68,golden,51)
cups(n,(.29,0,-1.71),1.17,violet,-23)
cups(n,(-3.59,-.07,1.74),.83,sun,-47)
star(n,-1.196,.069,-.26,22)
meadow(n,'KelpB',(-3.37,-.082,-1.72),54,.78,lime,5,True)
meadow(n,'ForestB',(3.44,-.086,-2.91),-36,1.16,mint,2,True)
meadow(n,'TuftB',(-1.95,-.046,2.28),5,.76,sea,2.4)
meadow(n,'RibbonB',(2.16,-.054,1.85),139,.74,mint,1.38)

n=pivot('Spur',(-17,-.6,0))
shelf(n,2)
fan(n,(-2.33,-.04,-2.49),-28,1.32,golden)
fan(n,(3.11,-.064,2.34),47,.82,flame)
antler(n,(2.34,0,-2.35),-22,.91,['453798','6258D8','CA76F4','FFE1FA'],68)
cups(n,(-2.72,-.068,2.33),1.32,plum,29)
scrolls(n,(-2.99,-.075,-1.46),11,.84,['F5ADFF','BA61F5','9937BC'])
scrolls(n,(.19,-.046,-2.21),45,.69,['FFCD69','FF7A3D','BE3643'])
star(n,-1.11,.074,.724,-31)
meadow(n,'RibbonC',(-3.36,-.067,1.244),47,.64,lime,.3)
meadow(n,'ForestC',(.1,-.04,-2.98),14,1.16,mint,4.9,True)
meadow(n,'TuftC',(3.49,-.047,-1.82),34,.9,lime,1.9)
meadow(n,'KelpC',(1.88,-.096,2.654),149,.56,sea,3.1,True)

for i,(name,c,h) in enumerate([('Clay','BE5034','F39156'),('Sand','F5B93D','FFF0AF'),('CopperOre','D65B27','FFA048'),('IronOre','708AAB','D2E7F6')]):
    n=pivot(name,[(-2.59,0,0),(0,0,2.07),(2.61,0,0),(17+2.61,0,0)][i])
    n.location.z=-.6
    if i==0:
        # Broken layers of baked red clay, with pale fracture lines.
        for j,(x,y,z,w,a) in enumerate([(-.43,.125,.13,1.23,-18),(.4,.133,-.174,1.14,9),
                                          (-.257,.393,-.157,1.02,23),(.59,.309,.34,.67,14),(-.9,.08,.63,.459,3)]):
            r=turn(x=4+j,y=a,z=(-1)**j*6)
            part(n,'Clay layer',c if j%2 else 'D0653C',(x,y,z),(w,.299,w*.713),r)
            part(n,'Crust',h,V((x,y,z))+r@V((0,.152,0)),(w*.954,.066,w*.688),r)
        for x,z in [(.28,.67),(-.95,-.349),(-.26,.594)]:
            oval(n,'Chip','EA7849',(x,.053,z),(.24,.21,.206))
    elif i==1:
        for x,y,z,w in [(0,.078,0,2.21),(.35,.107,.207,1.59),(-.153,.206,-.084,1.47),(-.947,.036,.53,.624)]:
            oval(n,'Mound','FFD067' if not x else h,(x,y,z),(w,w*.34,w*.735))
        for j in range(-3,4):
            r=turn(x=27,y=j*17)
            oval(n,'Scallop','FF8466' if j%2 else 'FFB59B',V((.084,.417,.33))+r@V((0,0,-.23)),
                 (.154,.112,.641-.063*abs(j)),r)
        for x,y,z in [(.69,.38,.219),(.846,.321,.225),(-.721,.27,.001)]:
            oval(n,'Nacre','FFF9E1',(x,y,z),(.146,.146,.146))
    else:
        # Rock matrix and small veins frame three bright, beveled mineral faces.
        for j,(x,y,z,w) in enumerate([(-.514,.255,.145,1.23),(.47,.27,-.154,1.15),
                                        (.49,.221,.401,.879),(-.069,.421,-.248,1.36),(-.363,.105,.739,.56)]):
            r=turn(x=11-j*5,y=31*j,z=-16+j*7)
            part(n,'Host',['37556A','44617C','37516B','2A4661','557289'][j],(x,y,z),(w,w*.61,w*.81),r)
        for j,(x,y,z,w,tilt) in enumerate([(-.637,.764,.14,.55,32),(.061,1,-.229,.655,-8),
                                          (.612,.649,.301,.484,-31),(-.143,.471,.576,.341,22)]):
            a=turn(x=9+j*4,y=-33+26*j,z=tilt)
            pos=V((x,y,z))
            part(n,'Ore',c,pos,(w,w*1.41,w*.849),a)
            part(n,'Seam',h,pos+a@V((0,w*.7,0)),(w*1.007,w*.21,w*.858),a)
            part(n,'Facet','FFCD6F' if i==2 else 'F0FAFF',pos+a@V((w*.174,w*.81,0)),(w*.602,.038,w*.58),a)
            part(n,'Vein',h,pos+a@V((-.214*w,.226*w,.43*w)),(w*.119,w*.64,.03),a)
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
    l.energy,l.size,l.color=power*.53,7,color
    obj=bpy.data.objects.new(name,l)
    scene.collection.objects.link(obj)
    obj.location=loc
    obj.rotation_euler=(-V(loc)).to_track_quat('-Z','Y').to_euler()
cam=bpy.data.objects.new('Cove',bpy.data.cameras.new('Lens'))
scene.collection.objects.link(cam)
scene.camera=cam
cam.location=(5,-21,11)
cam.rotation_euler=(V((0,0,1.4))-cam.location).to_track_quat('-Z','Y').to_euler()
cam.data.type='ORTHO'
cam.data.ortho_scale=15.7
scene.render.engine='CYCLES'
scene.cycles.samples=10
scene.cycles.max_bounces=2
scene.cycles.use_denoising=False
scene.view_settings.view_transform='AgX'
scene.view_settings.look='AgX - Medium High Contrast'
scene.render.resolution_x,scene.render.resolution_y=864,486
scene.render.resolution_percentage=100
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(base/'ReefLife.blend'),compress=True)
runpy.run_path(str(base/'bake_reef.py'))
