"""Monte Brasa. Bake the playable slope, its lava paths and safe collection sockets.
Run with Python + NumPy. Coordinates in studs. X increases away from the raft.
"""
from highlands import lua, ROOT
import numpy as np
from math import pi,sin,cos,hypot,radians
from random import Random
rng=Random(791)
N=28
R=[1,1,.97,.95,1.09,1.06,.99,.87,.94,1,1.02,.94,.87,.99,1,.97,.93,1.04,1,.89,.91,1.02,1,.95,1.06,1,.96,1]
# The summit leans back, leaving two traversable shoulders and a wide apron.
rings=[]
for j,(cx,rx,rz,y) in enumerate([(153,150,139,-3),(153,132,123,2.7),(159,109,98,8),(166,84,74,14),
                                  (173,62,56,25),(177,42,39,47),(179,25,23,74),(179,16,15,81),(179,12,11,73)]):
    row=[]
    for i in range(N):
        a=i*2*pi/N
        f=R[i] if j<3 else 1+.058*sin(5*a+j*.68)+.033*sin(9*a)
        noise=[0,.55,1.4,2.8,3,4,4.2,5,0][j]*(.68*cos(5*a+.3)+.5*sin(3*a+.4))
        row.append(np.array((cx-rx*f*cos(a),y+noise,rz*f*sin(a))))
    rings.append(row)
data=dict(land=[],art=[],veins=[],drops=[],cache=[],vents=[],guards=[],flows=[])
tris=[]
def triangle(a,b,c,tag,col):
    tris.append((a,b,c))
    a,b,c=max(((a,b,c),(b,c,a),(c,a,b)),key=lambda row:np.linalg.norm(row[1]-row[0]))
    unit=(b-a)/np.linalg.norm(b-a)
    foot=a+unit*np.dot(c-a,unit)
    up=(c-foot)/np.linalg.norm(c-foot)
    for end in [a,b]:
        length=np.linalg.norm(foot-end)
        if length<.01:continue
        back=(foot-end)/length
        side=np.cross(up,back)
        center=(end+c)*.5-side*np.sign(side[1])*1.7
        data['land'].append([tag,'wedge',col,*center,3.4,np.linalg.norm(c-foot),length,*np.stack([side,up,back],axis=1).flatten()])
bands=[('sand','B78C7C A67970 C08D73'),('sand','805C59 815855 906557'),('moss','9B833D 8D7836 798443'),('Rock','74444A 684954 764953'),
       ('Strata','4B3C50 594253 4E4055'),('Strata','392F42 49374B 493748'),('Scoria','633440 7F3A3A 512F3A'),('Scoria','AA3C26 7E2B22 BE4024')]
for j,(tag,palette) in enumerate(bands):
    for i in range(N):
        k=(i+1)%N
        col=rng.choice(palette.split())
        if j==2 and i in [0,1,6,7,12,13,16,20,21,26,27]:tag2,col='Rock','79514F'
        else:tag2=tag
        a,b,c,d=rings[j][i],rings[j][k],rings[j+1][k],rings[j+1][i]
        triangle(a,b,c,tag2,col)
        triangle(a,c,d,tag2,col)
for i in range(N):
    triangle(rings[-1][i],rings[-1][(i+1)%N],np.array([179,73.,0]),'Glow','FF871D')
t=np.array(tris)
a,b,c=t[:,0],t[:,1],t[:,2]
inv=np.linalg.inv(np.stack([(b-a)[:,[0,2]],(c-a)[:,[0,2]]],axis=2))
def height(x,z,a=a,b=b,c=c):
    uv=np.einsum('ijk,ik->ij',inv,(x,z)-a[:,[0,2]])
    match=np.where((uv.min(axis=1)>=-1e-6)&(uv.sum(axis=1)<=1.000001))[0]
    if not match.size:return -6
    i=match[0]
    return a[i,1]+uv[i]@[b[i,1]-a[i,1],c[i,1]-a[i,1]]
def prop(tag,col,x,y,z,w,h,d,yaw=0,roll=0,pitch=0,kind='box'):
    a,b,c=map(radians,(yaw,roll,pitch))
    mat=np.array([[cos(a),0,sin(a)],[0,1,0],[-sin(a),0,cos(a)]]) @ np.array(
        [[1,0,0],[0,cos(c),-sin(c)],[0,sin(c),cos(c)]]) @ np.array(
        [[cos(b),-sin(b),0],[sin(b),cos(b),0],[0,0,1]])
    data['art'].append([tag,kind,col,x,y,z,w,h,d,*mat.flatten()])
# Submerged basalt plinth. Keep the shallow shelf free near the landing.
for z in range(-128,129,8):
    pts=[x for x in range(7,304,4) if height(x,z)>-.8]
    if len(pts)>1:prop('Reef','28475B',(min(pts)+max(pts))/2,-51,z,max(pts)-min(pts)+2,98,8.2)
# Incandescent channels follow the actual tilted seams of the mountain.
# Keep the west beach and both north/south paths out of the impact field.
for idx,end in [(1,3),(9,3),(15,2),(21,3),(26,4)]:
    trail=[]
    for j in range(8,end-1,-1):
        p=rings[j][idx].copy()
        if j in (4,5,6):p=p*.78+rings[j][idx+(1 if j%2 else -1)]*.22
        trail.append(p)
    for seg,(u,w) in enumerate(zip(trail,trail[1:])):
        for t1 in range(3):
            p=u+(w-u)*t1/3
            q=u+(w-u)*(t1+1)/3
            for point in (p,q):point[1]=height(point[0],point[2])+.34
            back=(q-p)/np.linalg.norm(q-p)
            right=np.cross(np.array([0,1,0]),back)
            right/=np.linalg.norm(right)
            up=np.cross(back,right)
            size=(4.8+.6*sin(seg*4+t1))*(.73 if idx==26 else 1)
            for offset,span,col in [(0,size,'F23A13'),(.27,size*.48,'FFA51F')]:
                data['art'].append(['Glow','box',col,*((p+q)/2+up*offset),span,.5,np.linalg.norm(q-p)+.48,
                                    *np.stack([right,up,back],axis=1).flatten()])
            data['flows'].append([*p,*q,size/2])
    point=trail[-1]
    data['vents'].append(list(point))
data['vents'].append([179,73,0])
# Stone collars around the tongues of lava.
for spot in data['vents'][:-1]:
    x,y,z=spot
    for j in range(6):
        ang=j*pi/3
        u,w=x+3.6*cos(ang),z+3.6*sin(ang)
        prop('Rubble','4F3143',u,height(u,w),w,2.8,2.1,3.6,-ang*180/pi,16,j*14)
    prop('Glow','FF591D',x,y+.21,z,5.3,.55,5.3,17)
# Preserve every interactive or impact area before dressing the island.
clear=[(22,0,22)]
coords={'drops':[(59,8),(109,-54),(155,82),(82,52),(201,-71),(238,42),(84,-32),(227,-46),(122,55)],
        'veins':[(53,-24),(71,30),(106,68),(144,-67),(189,69),(234,-28),(252,5),(130,49),(106,-28)],
        'cache':[(94,3),(160,-87),(246,25)],'guards':[(89,23),(121,-46),(214,53),(227,-31)]}
for key,points in coords.items():
    for x,z in points:
        y=height(x,z)
        assert y>1
        clear.append((x,z,8 if key=='drops' else 5))
        data[key].append([x,y,z])
        if key!='guards':
            gap=min(hypot(x-u,z-v) for u,_,v,*_ in data['flows'])
            if gap<9:print('Near lava',key,x,z,gap)
def free(x,z,r):
    return all(hypot(x-X,z-Z)>r+radius for X,Z,radius in clear) and all(hypot(x-u,z-v)>r+4 for u,_,v,*_ in data['flows'])
# Columnar basalt fans and weathered caps.
for i in [2,4,6,8,11,12,14,17,19,22,24,26]:
    center=rings[2 if i%3==0 else 1][i]
    for j in range(5):
        x,_,z=center+[rng.uniform(-13,13),0,rng.uniform(-13,13)]
        y=height(x,z)
        width=rng.uniform(5,11)
        if not free(x,z,width*.62):continue
        h=rng.uniform(7,23) if j else rng.uniform(21,31)
        angle=rng.randrange(90)
        col=rng.choice(['4C424F','41394A','56444F','68434C'])
        prop('Basalt',col,x,y+(h-13)*.5,z,width,h+13,width*.92,angle,0,0)
        prop('Cap','9D6654',x,y+h-.33,z,width+.11,.8,width*.92+.13,angle)
        clear.append((x,z,width*.31))
for i in range(42):
    ang=rng.random()*2*pi
    r=rng.uniform(31,72)
    x,z=176+r*cos(ang),r*.93*sin(ang)
    if not free(x,z,4):continue
    y=height(x,z)
    prop('Spine',rng.choice(['342F44','4E3746','573845']),x,y-1,z,6,16,8,-ang*180/pi,26,6,'wedge')
# A broken foundry gate and chains of braziers frame the path.
for side in [-1,1]:
    x,z=91,side*12
    y=height(x,z)
    clear.append((x,z,6))
    for dy,w,h,col in [(1,9,6,'43354A'),(10,6,18,'5A3F49'),(17,7,1.6,'C3703F'),(20,8,4,'423445')]:
        prop('Pylon',col,x,y+dy,z,w,h,w)
    for dy in (7,12,17):
        prop('Glow','FFB321',x-3.13,y+dy,z,.3,2.8,2.8,0,0,45)
prop('Lintel','523F48',91,height(91,0)+23,0,8,5,38)
prop('Gilt','C57537',91,height(91,0)+26,0,9,1.5,39)
for w,col,x in [(10,'2F2942',86),(7.3,'FF6D14',85),(4,'FFCC43',84)]:
    prop('Glow' if x!=86 else 'Gilt',col,x,height(91,0)+23,0,1.2,w,w,0,0,45)
# Wind bent dragon trees, amber crowns, caldera grasses.
for i in range(82):
    ang=rng.random()*2*pi
    r=rng.uniform(87,128)
    x,z=153+r*cos(ang),r*.88*sin(ang)
    y=height(x,z)
    if y<1 or not free(x,z,6):continue
    clear.append((x,z,7))
    h=rng.uniform(8,16)
    lean=rng.choice([-1,1])*2
    prop('Trunk','633339',x+lean*.5,y+h*.45-1,z,1.8,h+3,1.8,0,-lean*57/h)
    for j in range(5):
        a=j*72+i*43
        prop('Frond',['E04A25','F4851E','F1A635','D43D25','FCBA32'][j],x+lean+3*cos(radians(a)),y+h*.94,z-3*sin(radians(a)),
            9.3,.9,3.8,a,(-15 if j%2 else 12),rng.randrange(-12,12))
    prop('Crown','FFC430',x+lean,y+h+1,z,3.6,3.4,3.5,i*7,16,6)
for i in range(95):
    x,z=rng.uniform(25,285),rng.uniform(-120,120)
    y=height(x,z)
    if y<1 or y>23 or not free(x,z,2):continue
    if i%3==1:
        for j in [-1,0,1]:
            prop('Tuft','FB9E30' if j==0 else 'CD5128',x+j*.85,y+1,z,.92,3.8-abs(j),.79,i*28,-j*26)
    else:
        prop('Rubble','493946',x,y,z,4.5,3.8,5,i*64,9,18)
# Short ridges catch the light along alternate caldera folds.
for i in range(N):
    if i in (1,9,15,21,26):continue
    x,y,z=rings[7][i]
    prop('Spine','4A2E40',x,y-.8,z,4.6,4+i%4,4.2,i*33,i%5*7-13,11)
    if i%2:prop('Glow','FC521D',x,y+1,z,1.1,4,3.8,i*33,i%5*7-13,11)
for i in range(10):
    xx=38+4*i
    for side in [-1,1]:
        z=side*(8.5+2.1*sin(i))
        y=height(xx,z)
        prop('Rubble','53333D',xx,y+.16,z,2,1.23,2,i*28,6,8)
        if i%4==0:
            prop('Trunk','412E38',xx,y+2,z,.89,5,.89)
            prop('Gilt','FEA435',xx,y+4,z,2,.5,2)
            prop('Glow','FF6B1C',xx,y+5,z,1,1.9,1,i*11,13,10)
# Break up the hard vertical edge of the columns and scatter tide rocks.
for tag,kind,col,x,y,z,w,h,d,*_ in list(data['art']):
    if tag!='Basalt':continue
    prop('Rubble','48384A',x-2,y+h*.36,z,w*.77,h*.22,d*1.08,39,11,16)
for i in range(63):
    ang=rng.uniform(0,2*pi)
    x,z=151+151*cos(ang),139*sin(ang)
    if x<12 or not free(x,z,4):continue
    w=rng.uniform(2.4,7.7)
    prop('Rubble','483952',x,0,z,w,3+w*.42,w*.83,17*i,19,6)
print('Parts',len(data['land']),len(data['art']))
(ROOT/'src/Caldera.luau').write_text('-- Baked by raft/art/caldera.py\nreturn '+lua(data)+'\n')
