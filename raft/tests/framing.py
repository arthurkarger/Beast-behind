"""Projection regression for the wide travel shot in VoyageCamera."""
import math
from itertools import product

def dot(a,b): return sum(x*y for x,y in zip(a,b))
def unit(v): return tuple(x/math.sqrt(dot(v,v)) for x in v)
def ease(t):
    t=max(0,min(1,t))
    return t*t*(3-2*t)
for size in [(18,9,18),(64,28,32),(48,44,88),(22,60,30)]:
    corners=list(product(*[(-x/2,x/2) for x in size]))
    for aspect in [16/9,4/3,9/19.5]:
        for frame in range(29,287):
            t=frame/60
            angle=-.29+.58*ease((t-.4)/5.2)
            tilt=.24+.14*math.sin(math.pi*t/6)
            tan=math.tan(math.radians(55+6*ease((t-1)/3))/2)
            s,c=math.sin(angle),math.cos(angle)
            back=unit((s,tilt,c))
            right=(c,0,-s)
            up=unit((-s*tilt,1,-c*tilt))
            d=max([10]+[dot(q,back)+max(abs(dot(q,right))/aspect,abs(dot(q,up))*1.19)/tan for q in corners])
            d=(d*1.17+2)*(.94+.18*ease((t-.42)/2))
            eye=[x*d for x in back]
            actual=unit((eye[0],eye[1]-1,eye[2]))
            vertical=unit((-s*actual[1],math.hypot(actual[0],actual[2]),-c*actual[1]))
            for corner in corners:
                delta=[a-b for a,b in zip(eye,corner)]
                distance=dot(delta,actual)
                assert distance>1
                assert abs(dot(delta,right))/(tan*distance*aspect)<1
                assert abs(dot(delta,vertical))/(tan*distance)<.862
print('OK: projected bounds, 4 hull shapes, 3 aspect ratios, letterbox clearance')
