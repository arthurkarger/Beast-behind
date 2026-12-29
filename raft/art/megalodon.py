"""Megalodon sculpt in armature rest space, shared by Blender and the Roblox rig.
+Y faces the nose. Each fin facet and tooth splits into native right prisms.
"""
from math import cos, sin, sqrt
from mathutils import Matrix, Vector as V


def sculpt(part):
    ink, navy, deep, steel = '102238', '182E48', '20415E', '356384'
    blue, mist, pearl, ivory = '4983A0', '88B8C6', 'C9E1DD', 'FAF1D7'
    gum, inside, throat = 'C15054', '792939', '35192A'

    def triangle(j, tag, a, b, c, width, color):
        pts = [V(p) for p in (a, b, c)]
        i = max(range(3), key=lambda k: (pts[k-1]-pts[(k+1)%3]).length)
        tip, p, q = pts[i], pts[i-1], pts[(i+1)%3]
        edge = (q-p).normalized()
        foot = p + edge * (tip-p).dot(edge)
        z = (tip-foot).normalized()
        for end in (p, q):
            if (end-foot).length < .012:
                continue
            y = (end-foot).normalized()
            basis = Matrix((y.cross(z), y, z)).transposed()
            size = (width, (end-foot).length, (tip-foot).length)
            part(j, (end+tip)*.5, size, color, 'wedge', basis.to_quaternion(), tag)

    def blade(j, tag, coords, panels, thickness, plane=lambda y,z: (0,y,z)):
        points = [plane(a,b) for a,b in coords]
        for a,b,c,color in panels:
            triangle(j, tag, points[a], points[b], points[c], thickness, color)

    # Long, high shoulders. The light underside narrows into a caudal keel.
    part(1, (0,.25,.06), (8.06,14.5,7.23), steel, tag='Flank')
    part(1, (0,.27,1.04), (7.96,14.64,5.82), deep, tag='Mantle')
    part(1, (0,.35,1.83), (7.12,13.9,4.62), navy, tag='Saddle')
    part(1, (0,.04,-.92), (7.87,14.35,5.37), blue, tag='Shallows')
    part(1, (0,.23,-1.49), (7.6,14.25,4.8), pearl, tag='Belly')
    part(1, (0,1.72,-2.08), (6.45,11.6,3.51), ivory, tag='Keel')
    part(4, (0,-4.13,.28), (6.86,12.8,6.19), steel, angles=(-5,0,0))
    part(4, (0,-4.10,1.03), (6.73,12.84,5.12), deep)
    part(4, (0,-4.1,-.89), (6.45,12.6,4.38), pearl, angles=(-8,0,0))
    part(5, (0,-8.49,.32), (3.86,9.28,3.54), steel)
    part(5, (0,-8.55,.84), (3.84,9.25,2.82), deep)
    part(5, (0,-8.50,-.24), (3.8,9.2,2.5), pearl, angles=(-5,0,0))
    part(6, (0,-11.98,.42), (2.05,4.0,2.12), deep)
    part(6, (0,-11.88,.14), (2.63,4.25,.53), blue, tag='CaudalKeel')

    # Broken trailing edge on the main dorsal. Visible even at water level.
    blade(1,'Dorsal',
          [(2.36,3.56),(.63,6.06),(-1.17,7.57),(-2.58,7.94),
           (-2.15,6.59),(-1.74,6.16),(-2.11,6.02),(-2.01,4.81),
           (-3.42,3.39),(-.65,3.43)],
          [(0,1,9,deep),(1,2,9,navy),(2,3,4,ink),(2,4,5,navy),
           (2,5,9,navy),(5,6,7,deep),(5,7,9,deep),(7,8,9,steel)], .47)
    part(1,(0,-.34,3.77),(1.53,6.44,1.11),navy,tag='DorsalRoot')
    blade(5,'Dorsal', [(-7.42,1.92),(-9.62,3.82),(-9.24,2.47),(-9.89,1.76)],
          [(0,1,2,navy),(0,2,3,deep)], .27)
    blade(5,'Anal', [(-7.72,-.95),(-10.04,-2.16),(-9.72,-.48)],
          [(0,1,2,blue)], .24)

    # Crescent tail with a longer upper lobe and pale flashes at the tips.
    blade(6,'Fluke',
          [(-11.66,.51),(-12.87,3.48),(-14.79,5.93),(-16.62,6.71),
           (-15.54,5.12),(-15.36,4.75),(-15.01,4.96),(-14.32,2.95),
           (-13.91,.48),(-14.54,-2.38),(-16.03,-4.61),(-14.62,-4.17),
           (-12.99,-2.47),(-13.29,.51)],
          [(0,1,13,deep),(1,2,7,navy),(2,3,4,mist),(2,4,6,navy),(6,5,7,steel),
           (2,6,7,deep),(1,7,13,deep),(13,7,8,steel),(0,13,12,deep),
           (13,8,9,steel),(12,13,9,deep),(12,9,11,navy),(11,9,10,mist)], .42)

    for s in (-1,1):
        bone = 7 if s<0 else 8
        blade(bone,'Pectoral',
              [(2.68,1.96),(6.32,.40),(8.89,-1.75),(10.27,-4.07),
               (8.23,-3.36),(6.18,-2.27),(4.37,-1.85),(2.85,-2.03)],
              [(0,1,6,deep),(1,2,5,navy),(2,3,4,mist),(2,4,5,deep),
               (1,5,6,steel),(0,6,7,steel)], .39,
              lambda x,y: (s*x,y,-.95-.135*(x-3)))
        part(bone,(s*4.09,-.14,-1.09),(4.69,2.62,1.04),deep,
             angles=(0,s*8,-s*22),tag='PectoralRoot')
        blade(4,'Pelvic', [(1.03,-4.86),(3.75,-7.99),(2.32,-7.51),(1.1,-7.9)],
              [(0,1,2,steel),(0,2,3,blue)], .26, lambda x,y: (s*x,y,-1.11-.26*x))

        # Wrap five raked gill folds around the changing radius of each flank.
        for i in range(5):
            y = 1.74+.55*i
            x = 4.03*sqrt(1-((y-.25)/7.25)**2)
            h = 2.21+.21*i
            part(1,(s*(x-.19),y,.05),(.59,.24,h),ink,
                 angles=(-18,2*s,s*(y-.25)*4.8),tag='Gill')
            part(1,(s*(x-.18),y-.15,.04),(.56,.12,h*.92),blue,
                 angles=(-18,2*s,s*(y-.25)*4.8),tag='GillRim')
        for j,y,z,x,l,w in [(1,.64,-.38,4.01,1.19,.13),(1,-.43,-.23,4,.56,.18),
                            (1,-1.16,-.50,3.925,.46,.21),(1,-1.78,-.25,3.85,.24,.15),
                            (4,-3.97,-.26,3.39,1.78,.15),(4,-5.50,-.16,3.32,.74,.17),
                            (4,-6.29,.04,3.23,.31,.12)]:
            part(j,(s*(x-.097),y,z),(.31,l,w),mist,angles=(-6,0,s*(y-(.25 if j==1 else -4.13))*5),tag='Fleck')

        # Short dorsal bars fade towards the lateral line.
        for j,x,y,z,rake,roll,l in [(1,3.11,1.12,2.73,-22,49,2.26),
                                    (1,3.23,-.23,2.63,-29,47,2.99),
                                    (1,3.04,-1.38,2.60,-31,44,2.40),
                                    (4,2.75,-4.01,2.15,-33,40,2.64),
                                    (4,2.68,-5.19,2.06,-34,42,2.12),
                                    (4,2.54,-6.18,1.92,-34,46,1.63)]:
            part(j,(s*(x-.11),y,z-.063),(.55,.45,l*.92),'172F49',
                 angles=(rake,-s*roll,0),tag='Bar')

    # The tooth rows rake up toward the nose above the hinge.
    def arch(j,p,size,color,tag,tilt=0):
        x,y,z = p
        part(j,(x,y,z+(y-7.6)*.134),size,color,angles=(7.6+tilt,0,0),tag=tag)

    # Keep the blue crown above the palate even at the maximum gape.
    part(2,(0,5.22,1.83),(7.25,12.15,3.56),deep,angles=(-7,0,0),tag='Crown')
    part(2,(0,5.95,1.55),(7.19,12.15,2.65),steel,angles=(-2,0,0),tag='Bridge')
    part(2,(0,8.14,1.37),(6.25,8.2,1.73),steel,angles=(-1,0,0),tag='Rostrum')
    arch(2,(0,7.16,.58),(6.97,9.67,1.67),pearl,'Lip')
    arch(2,(0,7.75,.26),(6.66,7.68,1.12),ivory,'Lip')
    arch(2,(0,7.64,-.04),(6.31,6.95,.85),gum,'Gum')
    arch(2,(0,7.45,-.17),(5.63,6.24,.94),inside,'Palate')
    arch(2,(0,7.25,-.30),(4.85,5.58,.89),throat,'Palate')

    # The throat and corners follow half the opening of the mandible.
    part(9,(0,6.23,-.93),(6.11,3.56,3.98),inside,tag='Throat')
    part(9,(0,6.54,-.99),(5.76,3.62,3.47),throat,tag='Throat')
    arch(3,(0,6.26,-1.94),(6.47,7.07,2.39),pearl,'Mandible',1)
    arch(3,(0,7.24,-1.84),(6.42,6.91,2.02),ivory,'Chin',3)
    arch(3,(0,7.24,-1.35),(6.04,6.65,1.11),gum,'Gum')
    arch(3,(0,7.2,-1.26),(5.61,6.26,1.14),inside,'Gum')
    arch(3,(0,7.36,-1.04),(4.43,5.24,.9),'D36565','Tongue')
    for s in (-1,1):
        part(9,(s*2.65,6.15,-.95),(1.03,3.65,3.22),'9B3943',angles=(-2,0,0),tag='Hinge')
        part(9,(s*2.89,4.92,-.92),(.99,5.27,2.38),pearl,angles=(9,0,6*s),tag='Cheek')
        part(9,(s*2.27,6.49,-.9),(.99,3.1,3.62),inside,tag='Lining')
        # Deep eye socket, amber ring and brow ridge. No local point light.
        part(2,(s*3.08,7.46,1.34),(.86,2.55,1.56),deep,angles=(-17,0,s*14),tag='Mask')
        part(2,(s*3.22,7.73,1.37),(.68,1.22,1.13),ink,angles=(-12,0,s*21),tag='Eye')
        part(2,(s*3.41,7.87,1.37),(.35,.81,.75),'EC661E',angles=(0,0,s*32),tag='Iris')
        part(2,(s*3.48,7.93,1.37),(.29,.64,.59),'FFB82D',angles=(0,0,s*32),tag='Iris')
        part(2,(s*3.54,7.99,1.37),(.19,.32,.52),'120F1C',angles=(0,0,s*32),tag='Pupil')
        part(2,(s*3.53,8.11,1.47),(.14,.15,.15),'FFFFEB',tag='Catchlight')
        part(2,(s*3.10,7.68,1.77),(.95,2.42,.62),navy,angles=(-26,0,s*19),tag='Brow')
        part(2,(s*1.69,11.45,1.36),(.73,.30,.22),ink,angles=(6,-8*s,-s*40),tag='Nostril')
    # A healed rake descending across one eye; the opposite side stays clean.
    for i in range(3):
        y = 5.55+.47*i
        part(2,(3.53-.019*i,y,1.59-.06*i),(.27,.145,2.3-.42*i),'B6BBB3',
             angles=(-28,2,6),tag='Scar')

    # Stagger broad triangular teeth so the two arches interleave at rest.
    for top in (True,False):
        count = 17 if top else 16
        for i in range(count):
            u = (i-(count-1)/2)*.194
            r = 3.02 if top else 2.86
            y = (7.63 if top else 7.21)+(r+.26)*cos(u)
            center = V((r*sin(u),y,(-.197 if top else -1.27)+(y-7.6)*.134))
            tangent = V((cos(u),-sin(u),-.134*sin(u)))
            normal = V((sin(u),cos(u),0))
            half = .284 if top else .258
            length = (.62+.57*cos(u)+.127*cos(i*3))*(1 if top else .895)
            if top and i==4:length *= .57
            apex = center + V((0,-.14 if top else -.05,length*(-1 if top else 1))) - .07*normal
            triangle(2 if top else 3,'Fang',center-tangent*half,center+tangent*half,
                     apex,.205,'FFF8DF' if top else 'FFF2CC')
