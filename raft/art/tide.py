"""blender -b -P raft/art/tide.py
Re-export edits with blender -b raft/art/Tide.blend -P raft/art/tide.py -- bake
Coordinates are in studs. Each empty is the placement origin for one model.
"""
import bpy, json, sys
from math import sin,cos,radians,pi
from mathutils import Vector as V, Matrix as Mat
from pathlib import Path

home=Path(__file__).resolve().parent
A=Mat(((1,0,0),(0,0,-1),(0,1,0)))
def turn(y=0,z=0,x=0):
    return Mat.Rotation(radians(y),3,'Y') @ Mat.Rotation(radians(z),3,'Z') @ Mat.Rotation(radians(x),3,'X')
def bake():
    bpy.context.view_layer.update()
    lines=['-- Blender export from art/Tide.blend. Run art/tide.py -- bake after editing.', 'return {']
    for model in sorted((n for n in bpy.context.scene.objects if n.get('asset')),key=lambda n:n.name):
        lines.append('    '+model.name+'={')
        for o in model.children:
            if 'kind' not in o: continue
            p,q,s=o.matrix_basis.decompose()
            r=A.transposed() @ q.to_matrix()
            assert min(s)>.01 and abs(r.determinant()-1)<.00001
            row=[o['label'],o['kind'],o.material_slots[0].material.name]
            row += [round(v,5) if abs(v)>.000005 else 0 for v in (*list(A.transposed()@p),*s,*(v for axis in r for v in axis))]
            lines.append('        {'+json.dumps(row,separators=(',',':'))[1:-1]+'},')
        lines.append('    },')
    data='\n'.join(lines+['}',''])
    assert len(data.encode())<190000
    (home.parent/'src/TideKit.luau').write_text(data)
    print('TideKit',len(data),'bytes')
def model(name,x,z):
    global root
    root=bpy.data.objects.new(name,None)
    bpy.context.scene.collection.objects.link(root)
    root['asset']=True
    root.location=A@V((x,0,z))
    root.empty_display_size=.32
def piece(label,c,p,s,r=None,kind='box'):
    if kind not in meshes:
        if kind=='tube':
            bpy.ops.mesh.primitive_cylinder_add(vertices=24,radius=.5,depth=1)
            bpy.context.object.data.transform(Mat.Rotation(pi/2,4,'Y'))
        else: bpy.ops.mesh.primitive_cube_add(size=1)
        temp=bpy.context.object
        meshes[kind]=temp.data
        meshes[kind].materials.append(None)
        bpy.data.objects.remove(temp,do_unlink=True)
    o=bpy.data.objects.new(label,meshes[kind])
    bpy.context.scene.collection.objects.link(o)
    o.parent=root
    o['label'],o['kind']=label,kind
    o.location=A@V(p)
    o.rotation_mode='QUATERNION'
    o.rotation_quaternion=(A@(turn() if r is None else r)).to_quaternion()
    o.scale=s
    mat=bpy.data.materials.get(c) or bpy.data.materials.new(c)
    mat.diffuse_color=tuple((i/255)**2.2 for i in bytes.fromhex(c))+(1,)
    o.material_slots[0].link='OBJECT'
    o.material_slots[0].material=mat
def beam(label,c,a,b,width,depth=None):
    a,b=V(a),V(b)
    d=b-a
    piece(label,c,(a+b)*.5,(d.length+.04,width,depth or width),V((1,0,0)).rotation_difference(d.normalized()).to_matrix())
def disc(n,c,x,y,z,h,w):
    piece(n,c,(x,y,z),(h,w,w),turn(0,90),'tube')
def palm(name,offset,bend,height):
    model(name,offset,0)
    pts=[V((bend*u*u,height*u,.42*sin(u*pi))) for u in [0,.22,.43,.64,.83,1]]
    for i,(a,b) in enumerate(zip(pts,pts[1:])):
        v=b-a
        d=1.38-.13*i
        r=V((1,0,0)).rotation_difference(v.normalized()).to_matrix()
        piece('Trunk',['854832','9D5431','B96533','CA793B','E7984F'][i],(a+b)*.5,(v.length+.34,d,d),r,'tube')
        piece('Ring','7E482F',a+v*.7,(.17,d+.06,d+.06),r,'tube')
        if i>1: piece('Cut','F3AD61',a+v*.79,(.09,d+.05,d+.05),r,'tube')
    top=pts[-1]
    for i in range(4):
        a=turn(90*i+22)@V((1,0,0))
        beam('Root','8A5034',a*1.25-V((0,.33,0)),pts[1]*.72,.53,.7)
        piece('Nut','78442F',top+a*.74-V((0,.47,0)),(.84,1.1,.85),turn(i*45,-26))
    # Fold each frond at the midrib. Split, drooping tips give a readable crown from below.
    for i in range(10):
        upper=i>=6
        yaw=i*60+9*sin(i*7) if not upper else 90*(i-6)+34
        r=turn(yaw)
        k=(.78 if upper else 1)+.11*cos(i*4)
        shade=['248659','3DA342','229454','4DA938','30884A','57AF41','70BD3E','9BD33F','91CC3B','6EC73B'][i]
        hinge=top+r@V((2.75*k,2.33 if upper else .89,0))
        tip=hinge+r@V((2.7*k,.12 if upper else -1.45,0))
        beam('Frond',shade,top,hinge,.32,1.55*k)
        beam('Frond',shade,hinge,tip,.28,1.32*k)
        for sign in [-1,1]:
            a=tip+r@V((-.15,0,sign*.35))
            b=tip+r@V(((1.3 if sign==1 else .81)*k,-.85 if upper else -1.55,sign*.46))
            beam('Leaflet',shade,a,b,.21,.57*k)
        if i%2==0: beam('Midrib','BADF58',top+V((0,.18,0)),hinge+V((0,.16,0)),.07,.15)
def bush():
    model('Hibiscus',39,0)
    for i in range(8):
        r=turn(45*i)
        beam('Leaf',['236D48','3EA047','76BB3B'][i%3],(0,-.16,0),r@V((1.7-i%2*.65,.61+i%3*.44,0)),.34,.8)
    for x,y,z,c in [(.5,1.27,.48,'F94544'),(-.5,1.68,-.1,'FF903A')]:
        beam('Stem','45823A',(0,0,0),(x,y,z),.14)
        for i in range(5):
            r=turn(72*i,24)
            piece('Flower',c,V((x,y,z))+r@V((.3,0,0)),(.53,.21,.39),r)
        piece('Pollen','FFE654',(x,y+.19,z),(.24,.4,.24))
def camp():
    model('Castaway',53,0)
    for i in range(6):
        piece('Board',['AC6241','C28149','B97142'][i%3],(0,.16,i-2.5),(7,.38,.98),turn((i%3-1)*1.5), 'stud')
    for z in [-2.56,2.56]:
        for a in [-1,1]:
            beam('Pole','814431',(a*3,-.8,z),(-a*.36,5.1,z),.25)
        disc('Rope','FAD285',0,4.57,z,.3,.64)
    beam('Ridge','5C3426',(0,4.54,-3.32),(0,4.54,3.22),.22)
    for a in [-1,1]:
        for i in range(5):
            beam('Canvas','FFDA8A' if i==1 else ('D54931' if a<0 else 'F96937'),(0,4.44,i*1.12-2.24),(a*2.86,.35,i*1.12-2.24),.14,1.14)
    piece('Roll','246471',(0,.57,0),(2.45,.45,4.25))
    piece('Pillow','F7DF97',(0,.93,1.48),(2.32,.36,.99))
    for j in range(8):
        r=turn(j*45)
        piece('Cinder','605957' if j%2 else '92816F',V((0,.12,-4.45))+r@V((.98,0,0)),(.58,.59,.74),r)
    for j in range(3):piece('Char','49342F',(0,.19+j*.095,-4.45),(1.54,.27,.33),turn(j*65,6))
    beam('Mast','814431',(3,-1,2.4),(3,7.4,2.4),.18)
    piece('Pennant','FFE264',(4.18,6.8,2.4),(2.35,1.09,.12),turn(0,-4))
    piece('Pennant','E84B35',(5.72,6.64,2.4),(.88,.75,.12),turn(0,-9))
def beacon():
    model('Beacon',68,0)
    for i,(w,h,c) in enumerate([(6,1.45,'485362'),(4.4,3,'FAE2A1'),(4,2,'D5402E'),(3.7,2,'FFEAC0'),(4.9,.62,'443C44')]):
        if not i:y=-.64
        piece('Tower',c,(0,y+h*.5,0),(w,h,w),turn(), 'stud' if not i else 'box')
        y+=h
    for a in (-1,1):
        for b in (-1,1):
            piece('Rail','573C30',(a*1.32,y+1.4,b*1.32),(.25,2.85,.25))
        piece('Window','34485C',(a*2.21,2.56,0),(.09,1.35,.89))
    piece('Glow','FFD04B',(0,y+1.5,0),(2.39,2.49,2.39))
    for j in range(3):
        d=4.26-j*1.19
        piece('Roof',['92322F','DF392E','FF6145'][j],(0,y+3+j*.55,0),(d,.58,d))
    disc('Finial','55403C',0,y+4.96,0,1.34,.38)
    for i in range(5):
        a=turn(i*72+13)
        piece('Rubble','586571',a@V((2.96,.14,0)),(1.75,1.7,2.54),a@turn(0,14))
def gate():
    model('RainGate',83,0)
    for a in (-1,1):
        x=a*4.5
        for y,w,h,c in [(.26,3.75,2.4,'495460'),(2,3.13,1.39,'718481'),(4,2.67,2.75,'809899'),(6.11,3.3,1.45,'95A89D')]:
            piece('Pier',c,(x,y,0),(w,h,w),turn(a*5*y))
        for z in (-1,1):
            piece('Rune','205D62',(x,4,z*1.42),(1.67,1.67,.22),turn(0,45))
            piece('Rune','47F2BE',(x,4,z*1.57),(.93,.93,.19),turn(0,45))
    piece('Lintel','536B74',(0,7.45,0),(13.8,1.57,3.5))
    piece('Moss','58A142',(0,8.39,0),(14,.38,3.57),kind='stud')
    for i in [-6,-5,-3,2,3,5]:
        h=.7+(i*33)%5*.55
        piece('Vine','327448' if i%2 else '76B544',(i,8.44-h*.5,-1.83),(.54,h,.23))
        piece('Tip','8BC74D',(i+.22,8.56-h,-1.84),(.8,.47,.28),turn(0,-35))
def kelp(x,y,z,h,a):
    for j in range(4):
        r=turn(a+j*89)
        beam('Grass',['177367','27AF74','76CA5D','40A947'][j],(x,y-.14,z),V((x,y,z))+r@V((.37+h*.22,h*(.5+.19*j),0)),.23,.42)
def garden(x,y,z,j,i):
    # Vary the growth form as well as the hue. The fine branches share
    # the existing near-camera layer with the original reef polyps.
    warm=(j+i)%3
    base,mid,tip=[('A43454','FA654C','FFBD58'),('672F95','C141AE','FF90CC'),('C05224','F79431','FFDF52')][warm]
    o=V((x,y,z))
    r=turn(j*72+21*i)
    if j%3==0:
        for n in range(3):
            b=o+r@V((.62*n-.67,-.12,.33*sin(n*3)))
            length=1.17+.51*n
            q=turn(j*51,18-16*n)
            top=b+q@V((0,length,0))
            for label,c,t,h,w in [('Tube',base,.45,.94,.58),('Lip',mid,.93,.23,.71),('Rim',tip,1,.08,.76),('Cup','431D56',1.045,.035,.51)]:
                piece(label,c,b+(top-b)*t,(length*h,w,w),q@turn(0,90),'tube')
    elif j%3==1:
        for k in range(3):
            axis=r@turn(64*k)
            foot=o+axis@V((0,-.1,0))
            knee=o+axis@V((.73,.72,0))
            crown=o+axis@V((.81,1.75+.5*sin(k+j),0))
            beam('Bough',base,foot,knee,.28)
            beam('Bough',mid,knee,crown,.23)
            for a in [-1,1]:
                bud=crown+axis@V((.35*a,.43,.16*a))
                beam('Sprig',tip,crown,bud,.16)
            beam('Sprig',mid,knee,knee+axis@V((.53,.52,.22)),.17)
    else:
        for k in range(6):
            axis=r@turn(60*k)
            pt=o+axis@V((.45,.32,0))
            beam('Leaf',base,o,pt,.31,.48)
            beam('Leaf',mid,pt,pt+axis@V((.29,.67+.42*sin(k*8),0)),.19,.42)
        disc('Eye',tip,x,y+.47,z,.48,.66)

def shelf(i):
    key=['WestBank','NorthBank','SouthBank'][i]
    model(key,i*42,36)
    colonies=[]
    ground=-16+4.5+(i+1)*.66
    # Banks share their exact top faces with the server. A clear gap remains under the bridge.
    def rock(x,z,w,d,top,angle,cap=True):
        bottom=ground-.58
        piece('Bank',['295270','28687B','28586A','246479'][int(abs(x+z))%4],(x,(top+bottom)/2,z),(w,top-bottom,d),turn(angle))
        if cap:
            piece('Lime','599492',(x,top-.18,z),(w+.3,.42,d+.28),turn(angle))
            piece('Sand',['CDBA83','DFC48E','A9B78A'][i],(x,top+.07,z),(w+.1,.14,d+.12),turn(angle))
            # Exposed fractured corners break up the broad flat ledges.
            if w>9:
                for j in [-1,1]:
                    # Chip the actual outer edge of this bank, away from the wreck.
                    edge=-1 if i==2 else 1
                    p=V((x,0,z))+turn(angle)@V((j*w*.39,top-.61,edge*d*.47))
                    piece('Fault','3E8585',p,(w*.26,1.52,d*.23),turn(angle+26*j,6*j,9))
                    piece('Crust','8CA997',p+V((0,.71,0)),(w*.26,.19,d*.23),turn(angle+26*j,6*j,9))
    rock(0,.15,12.6,10.9,-2.61,8-i*9)
    rock(1.2,-1,16.5,14.1,-5.18,15*i-10)
    rock(-.54,.58,18.8,16.7,-7.34,17-i*12)
    for j in range(5):
        a=72*j+20*i
        x,y,z=turn(8-i*9)@V((5.53*cos(radians(a)),-2.49,4.73*sin(radians(a))))
        colonies.append((x,y,z,j))
    for j in range(9):
        a=j*2.399+i*1.55
        x,z=cos(a)*(7.5+j*.76),sin(a)*(7.7+j*.55)
        if i==0 and x< -6:continue
        if i==2 and z>7:continue
        y=max(ground+.71,-2.55-j*.77)
        rock(x,z,4.1+(j%3)*1.39,5.1+(j%2)*1.46,y,j*38+i*27)
        kelp(x-.43,y+.12,z+.21,1.17+.54*(j%4),j*19)
        if j>=2:
            colonies.append((x-.44,y+.12,z+1.18,5+j))
        if j%2:
            for k in range(3):
                disc('Scroll',['D45A55','FA9565','FFBD78'][k] if i!=1 else ['6547AC','9273D6','C286F4'][k],x+1+.24*k,y+.22+k*.28,z-.74,.25,1.8-.32*k)
        else:
            for k in range(3):
                piece('Shard','53878A',(x+1.25-k*.6,y+.21,z-.86),(.72,.43+.23*k,.74),turn(k*34,11))
    if i==0:
        for z in [-6,6]:
            rock(-17,z,6,4.8,-3.5,6)
            rock(-20,z,4.7,4.6,-6.7,-13)
            colonies.append((-17.8,-2.32,z*.71,15 if z>0 else 16))
            kelp(-19,-3.46,z,2.9,88)
        # High, asymmetric shoulders frame a clear 6.6-stud swim lane.
        for side in (-1,1):
            piece('Shoulder','256474',(-17,-4.31,side*4.24),(5.41,1.73,2.7),turn(0,0,side*31))
            for j in range(3):
                disc('Bracket',['CB5864','FC8F5F','FFC466'][j],-20.07,-4.91+j*.38,side*(5.5-.15*j),.32,2-j*.34)
        piece('Arch','215464',(-17,-3.33,0),(5.3,1.7,12.6),turn(3))
        piece('Sand','BEB883',(-17,-2.38,0),(5.48,.22,12.92),turn(3))
        for j in [-3,-2,1,3]:kelp(-17+sin(j),-2.3,j,1.1+.2*j,j*44)
    if i==2:
        # A broken fishing boat with exposed ribs, listing to starboard.
        for j in range(5):
            z=11.8+j*.86
            piece('Keel','7F472F',(0,ground+.33,z),(11,.89,.88),turn(0,-3))
        for a in [-1,1]:
            for j in range(5):
                x=j*2.1-4.3
                beam('Ribs','583932',(x,ground+.45,14+a*1.5),(x,ground+2.4+sin(j*8)*.65,14+a*2.9),.34)
            piece('Rail','B96938',(-1,ground+1.28,14+a*2.1),(8.17,.69,.27),turn(0,4,-a*29))
            piece('Rail','DB9B52',(-2,ground+1.88,14+a*2.46),(6.35,.54,.29),turn(0,3,-a*29))
        beam('Spar','805132',(-1,ground+.47,14),(-3.4,ground+7.31,15),.43)
        beam('Yard','A77D52',(-5,ground+4.52,14.75),(.58,ground+5.98,14.75),.32)
        for j in range(4):
            piece('Sail','C0B785',(-2.7-j*.69,ground+4.3-.32*j,14.86),(.72,1.84+j*.2,.15),turn(0,14))
        for j in range(6): kelp(j*2-5,ground,17.2,.79+j*.2,j*10)
    # Small overlapping slabs and ribbon weeds around the apron.
    for j in range(4):
        a=pi*.5*j+.34*i
        x,z=cos(a)*11.6,sin(a)*10.9
        if i==0 and j==2 or i==2 and j==1: continue
        for k in range(3):
            p=V((x+1.21*k,ground+.55+.3*cos(k+4),z+sin(k)*1.26))
            piece('Talus',['46777E','5B938A','70ABA0'][k],p,(3.1,2.6,2.93),turn(37*j+k*24,-26+k*21,16))
        kelp(x+2.41,ground+1.54,z+.88,2.93,j*27)
    model(key+'Detail',i*42,36)
    for x,y,z,j in colonies: garden(x,y,z,j,i)
def generate():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    palm('BentPalm',0,4.8,8.07)
    palm('RoyalPalm',20,1.4,12.87)
    bush()
    camp()
    beacon()
    gate()
    for i in range(3):shelf(i)
    bpy.context.preferences.filepaths.save_version=0
    bpy.ops.wm.save_as_mainfile(filepath=str(home/'Tide.blend'),compress=True)
meshes={}
if 'bake' not in sys.argv: generate()
bake()
