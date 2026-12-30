"""Bake two original solid coasts. Python 3 + NumPy. No runtime mesh uploads.
All points use Roblox axes and studs, with the landing on the west edge.
"""
import json, random
from pathlib import Path
from math import pi, cos, sin, radians, hypot
import numpy as np

ROOT=Path(__file__).resolve().parents[1]
def lua(a):
    if isinstance(a,dict):
        return '{\n'+',\n'.join(k+'='+lua(v) for k,v in a.items())+'\n}'
    if isinstance(a,list):
        return '{'+(',\n' if a and isinstance(a[0],list) else ',').join(map(lua,a))+'}'
    if isinstance(a,(np.floating,float)):
        return str(round(float(a),6)).removesuffix('.0')
    return json.dumps(a)

def coast(sun):
    rng=random.Random(361 if sun else 875)
    name='Sundial' if sun else 'Needles'
    # Western beach, two coves, exposed headlands, lee side, return strand.
    radii=([100,99,103,97,88,84,91,102,97,88,69,73,90,100,96,100,
            87,84,91,100,99,93,92,88,71,70,85,103,108,103,94,96] if sun else
           [100,101,104,93,74,68,88,105,110,103,90,92,104,98,87,80,
            88,99,101,106,103,98,90,72,66,79,89,94,93,83,88,98])
    N=len(radii)
    ax,az=(211,164) if sun else (163,160)
    cx=ax+3
    out=dict(large=True,landing=0,shelf=[],ground=[],art=[],profile=[],foot=[],
             Palm=[],Breadfruit=[],Basalt=[],Slate=[],FanFern=[],flowers=[],BeachGrass=[],
             sites=[],chests=[],runners=[])
    # Split along the longest side into right prisms. The upper face of the
    # native WedgePart coincides with the source triangle, including on slopes.
    tris=[]
    def triangle(a,b,c,kind,hue):
        tris.append((a,b,c))
        a,b,c=max(((a,b,c),(b,c,a),(c,a,b)),key=lambda t:np.linalg.norm(t[1]-t[0]))
        base=(b-a)/np.linalg.norm(b-a)
        foot=a+base*np.dot(c-a,base)
        rise=np.linalg.norm(c-foot)
        up=(c-foot)/rise
        for end in (a,b):
            depth=np.linalg.norm(foot-end)
            if depth<.002: continue
            back=(foot-end)/depth
            side=np.cross(up,back)
            assert abs(side[1])>.76, (name,side)
            p=(end+c)/2-side*np.sign(side[1])*2.15
            out['ground'].append([kind,'wedge',hue,*p,4.3,rise,depth,*np.stack([side,up,back],axis=1).flatten()])
    rings=[]
    for j,f in enumerate([1,.89,.73,.48,.235]):
        row=[]
        for i,r in enumerate(radii):
            a=i*2*pi/N
            q=f*(1+(r/100-1)*[1,1,.88,.51,.24][j])
            x,z=cx-ax*q*cos(a),az*q*sin(a)
            y=[-2.8,1.8,4.4,9.4,13][j]
            y+=max(0,j-1)*(sin(a*3+.7)+.82*cos(a*2-1)+.55*sin(5*a+.9))
            if sun: y+=max(j-1,0)*2.4
            row.append(np.array((x,y,z)))
        rings.append(row)
    middle=np.array((cx,21.5 if sun else 14,0))
    for j,ring in enumerate(rings):
        for i,p in enumerate(ring):
            n=(i+1)%N
            k,col=[('sand','F6D494'),('sand','ECC882'),('grass','91C951'),('grove','68AE4B'),('grove','549C52')][j]
            if j==1 and i in (5,6,7,12,13,14,16,17,18,19,25,26): k,col='dune','C8CE70'
            if j>=2 and sun: col=['AEC555','93B247','7DA441'][j-2]
            if j>=2 and i%7 in (0,1): col='8FBC47' if sun else '78B948'
            if j==4: triangle(p,ring[n],middle,k,col)
            else:
                inner=rings[j+1]
                triangle(p,ring[n],inner[n],k,col)
                triangle(p,inner[n],inner[i],k,col)
    triangles=np.array(tris)
    a,b,c=triangles[:,0],triangles[:,1],triangles[:,2]
    inverse=np.linalg.inv(np.stack([(b-a)[:,[0,2]],(c-a)[:,[0,2]]],axis=2))
    def height(x,z,a=a,b=b,c=c):
        uv=np.einsum('ijk,ik->ij',inverse,(x,z)-a[:,[0,2]])
        match=np.where((uv.min(axis=1)>=-1e-6)&(uv.sum(axis=1)<=1.000001))[0]
        if not match.size:return -5
        i=match[0]
        return a[i,1]+uv[i]@[b[i,1]-a[i,1],c[i,1]-a[i,1]]
    def slices(z,minimum):
        # Horizontal contour segments for the chart and underwater foundation.
        xs=[]
        for i,p in enumerate(rings[0]):
            b=rings[0][(i+1)%N]
            if min(p[2],b[2])<=z<max(p[2],b[2]):
                xs.append(p[0]+(z-p[2])*(b[0]-p[0])/(b[2]-p[2]))
        xs.sort()
        for l,r in zip(xs[::2],xs[1::2]):
            q=[x for x in range(round(l),round(r)+1,3) if height(x,z)>minimum]
            if len(q)>1: yield min(q),max(q)
    for z in range(-184,185,8):
        for l,r in slices(z,.05): out['profile'].append([z,l,r])
        for l,r in slices(z,-1.25): out['foot'].append([z,l,r])
    out['width'],out['half']=int(max(p[0] for p in rings[0])+6),int(max(abs(p[2]) for p in rings[0])+6)
    out['landmark']=['RainGate',cx-30,0,90] if sun else ['Castaway',cx-22,1,90]
    out['grotto']=['BlackPass',cx+48,42] if sun else ['VeilGrotto',cx+34,-36]
    occupied=[]
    def reserve(x,z,r): occupied.append((x,z,r))
    def available(x,z,r): return all(hypot(x-a,z-b)>w+r for a,b,w in occupied)
    def bar(tag,x,y,z,w,h,d,col,yaw=0,roll=0,pitch=0,shape='box'):
        x1,x2,x3=map(radians,(pitch,yaw,roll))
        rot=np.array([[1,0,0],[0,cos(x1),-sin(x1)],[0,sin(x1),cos(x1)]]) @ np.array(
            [[cos(x2),0,sin(x2)],[0,1,0],[-sin(x2),0,cos(x2)]]) @ np.array(
            [[cos(x3),-sin(x3),0],[sin(x3),cos(x3),0],[0,0,1]])
        out['art'].append([tag,shape,col,x,y,z,w,h,d,*rot.flatten()])
    # Named silhouettes visible across the bay. Keep center and cave approach clear.
    reserve(*out['landmark'][1:3],14)
    gx,gz=out['grotto'][1:]
    reserve(gx-3,gz,21)
    # Leaning sea stacks with asymmetric ledges and wind-cut turf caps.
    cliffs=([(95,-81,32,17),(111,-77,46,14),(117,-94,27,12),(159,95,37,21),(182,105,52,16),
             (289,-67,55,26),(316,-42,68,22),(320,-15,29,18),(338,56,41,22),(344,68,28,18)]
            if sun else [(84,73,51,21),(101,74,74,16),(108,80,32,12),(119,-79,48,20),(134,-94,67,17),
             (147,-69,89,20),(160,-98,38,14),(205,65,59,22),(228,61,80,18),(236,44,45,14),
             (265,-34,46,20),(261,-18,62,14),(274,-41,24,12)])
    detail=random.Random(923 if sun else 531)
    for t,(x,z,h,w) in enumerate(cliffs):
        y=height(x,z)
        assert y>0,(x,z,y)
        reserve(x,z,w*.87)
        angle=rng.uniform(-25,25)
        colors=['755441','946442','B17F50','D79D5D'] if sun else ['334854','43606C','55797C','78958A']
        for j in range(4):
            x0=x+sin(t)*j*1.1
            z0=z+cos(t)*j*1.2
            tilt=4*sin(t*2)+detail.uniform(-5,5) if j<3 else 0
            bar('Strata',x0,y+h*(j+.5)/4-3,z0,w*(1.32-j*.15),h/4+7,w*(1.22-j*.11),colors[j],angle+7*j,tilt,tilt*.65)
        # Overlapping flutes break the corner silhouette. Stagger the axes and
        # cap heights so rocks, moss and crowns never share a coplanar face.
        for j in range(5):
            u=pi*.6+j*1.04+t*.51
            length=h*detail.uniform(.24,.9)
            xx,zz=x+cos(u)*w*.52,z+sin(u)*w*.52
            bar('Strata',xx,y+length/2-3,zz,w*.48,length+4,w*.52,colors[(j+t)%3],
                angle+j*19,detail.uniform(-7,7),detail.uniform(-7,7))
            if j%2==0:
                bar('Rimstone',xx,y+length-2,zz,w*.56,1.83,w*.6,'949F35' if sun else '528642',angle+j*19)
        bar('Rimstone',x0,y+h+.7,z0,w*.96,1.55,w*.93,'ACBF48' if sun else '7BC34C',angle+21)
        for j in range(3):
            bar('Crown',x0+rng.uniform(-5,5),y+h+1.8+j*.68,z0+rng.uniform(-5,5),7,3.56+j*.4,6,
                rng.choice(['529C36','397644','71AB3D']),rng.randrange(180),roll=7*j-5)
        for j in range(4):
            u=radians(angle+21)
            size=detail.uniform(.12,.46)*h
            d=(j-1.45)*w*.19
            bar('Vine',x0-w*.483*cos(u)+d*sin(u),y+h+.72-size/2,z0+w*.483*sin(u)+d*cos(u),
                .83,size,detail.uniform(.58,1.55),detail.choice(['39764D','71AE44','497939']),angle+21,roll=detail.uniform(-4,4))
    if sun:
        x,z=cx+17,-11
        y=height(x,z)
        # Sun wheel over a high lintel. The four paired piers frame an open passage.
        for j in range(4):
            for s in [-1,1]:
                x0,z0=x-31*j,z+s*(18+j*2)
                h0=height(x0,z0)
                reserve(x0,z0,8)
                h=[36,23,17,8][j]-(5 if j==2 and s==1 else 0)
                for dy,w,th,col in [(-1,12,5,'705043'),(2,10,2,'D8A763'),(h*.5,7,h-4,'C58954'),
                                    (h-2,8,1,'793E36'),(h,10,3,'FFD78A'),(h+2,12,1.3,'789D40')]:
                    bar('Pier',x0,h0+dy,z0,w,th,w,col)
                bar('Panel',x0-3.53,h0+h*.51,z0,.25,h*.54,3.2,'873C33')
                bar('Gilt',x0-3.76,h0+h*.55,z0,.38,2.8,2.8,'FFCE63',pitch=45)
        bar('Lintel',x,y+37,z,10,5,54,'AC6942')
        bar('Gilt',x,y+39.45,z,11,1,55,'FFE590')
        for j in range(20):
            u=j*pi/10
            bar('Arch',x,y+57+17*cos(u),z+17*sin(u),5,4,5.92,'F4B550' if j%2 else 'D2833F',pitch=j*18)
            if j%2==0:
                bar('Gilt',x,y+57+21*cos(u),z+21*sin(u),3,6,3,'FFDB76',pitch=j*18)
        for j in range(18):
            # Worn sandstone thresholds in the avenue of the observatory.
            xx=x-7-j*5.8
            zz=z+5*sin(.22*j)+detail.uniform(-1.6,1.6)
            for a in (-1,1):
                at=zz+4.4*a
                bar('Trail',xx,height(xx,at)-.11,at,detail.uniform(3.8,5.1),.39,detail.uniform(6.5,8.1),
                    detail.choice(['CCA270','EDBD77','D5A45F']),detail.uniform(-8,8))
        bar('Crystal',x,y+57,z,3.5,11,11,'FFD464',pitch=45)
        for s in (-1,1):
            bar('Gilt',x,y+57,z+10*s,2,1.5,13,'FFDC84')
            bar('Canvas',x-5,y+27,z+s*15,.48,18,5,'C93F23')
            bar('Gilt',x-5,y+19,z+s*15,.58,1,5.2,'FFA941')
    else:
        # Arched span joining twin karsts, waterfall and a pool lined with boulders.
        x,z=cx+6,26
        y=height(x,z)
        for s in (-1,1):
            reserve(x,z+s*23,12)
            for j in range(4):
                bar('Strata',x,y-1+10*j,z+s*(24-j),19-j,15,16,'456B70' if j%2 else '648880',9*s)
        bar('Vault',x,y+37,z,19,8,60,'527573')
        bar('Rimstone',x,y+41,z,20,2.1,61,'7EB945')
        for j in range(9):
            bar('Crown',x+sin(7*j)*5,y+42.6+cos(j),z-23+6.4*j,11,4+sin(j),8,
                detail.choice(['2D8555','89C848','569443']),19*j,roll=j-3)
        for j in range(8):
            bar('Vine',x-9.8,y+37-(j%3),z+7+j*2.7,.57,8+2*(j%3),.87,'3E8751',pitch=j-4)
        px,pz=x-12,z-6
        reserve(px,pz,13)
        for j in range(6):
            bar('Falls',px+2+sin(j)*.26,y+20,pz+j*1.85,3.3,43,1.96,['33CBDB','81F8E1','47CDE0'][j%3],roll=5)
            bar('Foam',px-1,height(px-1,pz+j*1.85)+.4,pz+j*1.85,5,.95,2.35,'DEFDF7',j*9)
        for j in range(12):
            a=2*pi*j/12
            xx,zz=px-3+cos(a)*8,pz+4+sin(a)*9
            bar('Rock',xx,height(xx,zz)+.28,zz,4.5,detail.uniform(1.8,3.6),3.3,'567779',j*17,roll=j-6)
        for j in range(3):
            yy=height(px-3,pz+4)
            bar('Falls',px-3,yy+.28-j*.14,pz+4,15,.82,12,'2FC8C5',j*49)
    # Reserve encounters, routes, and the flat cache sockets before decor.
    for x,z in ([(71,-3),(145,41),(210,-10),(261,-48),(293,29),(361,2)] if sun else
                [(65,5),(109,-35),(133,30),(197,2),(231,-57),(267,16)]):
        assert height(x,z)>1 and available(x,z,3),(x,z)
        out['runners'].append([x,z])
        reserve(x,z,7)
    def pick(r,low,high,region=None,flat=False):
        for attempt in range(2000):
            x,z=rng.randint(15,ax*2),rng.randint(-az,az)
            if region: x,z=region[0]+rng.randint(-26,26),region[1]+rng.randint(-26,26)
            if region and hypot(x-region[0],z-region[1])>region[2]:continue
            if not available(x,z,r):continue
            y=height(x,z)
            if low<=y<=high:
                if flat and max(abs(y-height(x+a,z+b)) for a in [-2.6,2.6] for b in [-2.6,2.6])>.55: continue
                reserve(x,z,r)
                return x,z
        raise ValueError((name,region,r,low,high))
    for point in out['runners'][1:]:
        x,z=pick(3,2,28,(*point,26),True)
        out['chests'].append([x,z,rng.randrange(360)])
    for j in range(32): out['sites'].append(list(pick(3,1,22)))
    # Groves share understory and lean towards clearings. Keep the landing open.
    for k,count,r,lo,hi,scale in [('Palm',15,7,1,4.5,1.62),('Breadfruit',24,7,4,23,2.12),
                                 ('Slate',11,6,1,12,1.48),('Basalt',10,6,2,18,1.75)]:
        for i in range(count):
            x,z=pick(r,lo,hi)
            out[k].append([x,z,round(rng.uniform(.66,1.26)*scale,2),rng.randrange(360)])
    for i,p in enumerate(out['Palm']+out['Breadfruit']):
        for j in range(2):
            angle=rng.random()*2*pi
            x,z=round(p[0]+10*cos(angle)),round(p[1]+10*sin(angle))
            if height(x,z)<1 or not available(x,z,1.2):continue
            key='BeachGrass' if i<15 else 'FanFern' if j==1 else 'flowers'
            out[key].append([x,z,round(rng.uniform(1.3,2.3),2),rng.randrange(360)])
    # Low-cost, multicolour trees beyond the harvestable stands.
    for j in range(21):
        x,z=pick(6,4,22)
        y=height(x,z)
        h=rng.uniform(10,21)
        bar('Trunk',x,y+h*.4-1,z,2.7,h*.92+2,2.7,'76452D',20*j)
        bar('Fork',x+1.16,y+h*.54,z,1.65,h*.44,1.83,'955232',32*j,roll=-26)
        palette=['B63932','EF6135','FFA539'] if sun else ['2A7460','269874','6BC758']
        for k in range(3):
            bar('Crown',x+4*sin(j+k*3),y+h*.7+k*3,z+3*cos(j+k*3),16-2*k,7.2,14-2*k,palette[k],23*j+k*13,roll=6*k-5,shape='stud')
    # Irregular shore outcrops and short strands of reef edging.
    for j in (2,3,6,7,9,12,14,17,18,21,23,25,27,29):
        a,b=rings[0][j],rings[0][j+1]
        for k in range(3):
            xx,_,zz=a+(b-a)*(.17+.29*k)
            w=detail.uniform(5,12)
            bar('Strata',xx,-1.78,zz,w,w*.77,w*.9,'8D7765' if sun else '59747A',j*18+13*k,roll=detail.uniform(-21,21))
    # Keep the eastern pickup off the buttress of the southern sun pillar.
    if sun:
        out['sites']=[[200,83] if point==[197,90] else point for point in out['sites']]
    print(name,out['width'],out['half'],len(out['ground']),len(out['art']))
    return out

if __name__=='__main__':
    for sun,name in enumerate(('Needles','Sundial')):
        data=coast(sun)
        (ROOT/'src'/(name+'.luau')).write_text('-- Generated by raft/art/highlands.py\nreturn '+lua(data)+'\n')
