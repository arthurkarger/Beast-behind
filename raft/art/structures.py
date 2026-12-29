"""blender -b -t 3 --python-exit-code 1 -P art/structures.py
Build a reusable parts kit in Blender and export evaluated transforms for Roblox.
"""
import bpy, math, json
from pathlib import Path
from mathutils import Matrix, Vector
out=Path(__file__).resolve().parents[1]
bpy.ops.wm.read_factory_settings(use_empty=True)
scene=bpy.context.scene
axes=Matrix(((1,0,0),(0,0,-1),(0,1,0)))
palette=['AE5831','C8723A','E49648','BF6634','D8833F','E5A052']
timber,shadow,iron,sun,cord,white,teal,red='844228','542F28','353847','FFB936','FFCF79','FFE7AE','159998','EE5725'
materials={}
meshes={}
groups={}
def group(name):
    global parent
    parent=bpy.data.collections.new(name)
    scene.collection.children.link(parent)
    groups[name]=parent
    parent.instance_offset=Vector(((len(groups)-1)%4*12,(len(groups)-1)//4*13,0))
def part(name,x,y,z,w,h,d,c,rx=0,ry=0,rz=0,shape='box'):
    if c not in materials:
        mat=bpy.data.materials.new(c)
        mat.diffuse_color=tuple((int(c[i:i+2],16)/255)**2.2 for i in (0,2,4))+(1,)
        materials[c]=mat
    if shape not in meshes:
        if shape=='tube':
            bpy.ops.mesh.primitive_cylinder_add(vertices=12,radius=.5,depth=1)
            bpy.context.object.data.transform(Matrix.Rotation(math.pi/2,4,'Y'))
        else: bpy.ops.mesh.primitive_cube_add(size=1)
        obj=bpy.context.object
        meshes[shape]=obj.data
        obj.data.materials.append(materials[c])
        bpy.data.objects.remove(obj,do_unlink=True)
    o=bpy.data.objects.new(name,meshes[shape])
    parent.objects.link(o)
    o.material_slots[0].link='OBJECT'
    o.material_slots[0].material=materials[c]
    o['part']=name
    o['form']=shape
    r=axes@Matrix.Rotation(math.radians(rx),3,'X')@Matrix.Rotation(math.radians(ry),3,'Y')@Matrix.Rotation(math.radians(rz),3,'Z')
    o.rotation_mode='QUATERNION'
    o.rotation_quaternion=r.to_quaternion()
    o.scale=(w,h,d)
    o.location=parent.instance_offset+axes@Vector((x,y,z))
for name in ['Foundation','Reinforced','Floor','Flat']:
    group(name)
    for i in range(4):
        part('Board',0,-.28,2*i-3,8,.56,2,palette[(i*5+(name=='Floor'))%6] if name!='Flat' else ['319C91','208C8B'][i%2],shape='stud')
    for s in (-1,1):
        part('Beam',s*3.21,-.63,0,.66,.44,8,timber)
        if name=='Reinforced':
            part('Armour',s*3.72,-.44,0,.56,.94,8,iron)
            part('Armour',0,-.44,s*3.72,6.88,.94,.56,iron)
            for t in (-1,1): part('Bolt',s*3.7,.069,t*3.55,.08,.31,.31,sun,rz=90,shape='tube')
        if name in ('Foundation','Reinforced'):
            part('Buoy',s*2.22,-1.37,0,6.8,1.64,1.64,red,ry=90,shape='tube')
            for t in (-1,1):
                part('Band',s*2.22,-1.37,t*2.8,.48,1.71,1.71,white,ry=90,shape='tube')
                part('Join',s*3.21,.016,t*3,.07,.26,.26,iron,rz=90,shape='tube')
for name,height in [('Wall',8),('Half',4),('Fence',2.9)]:
    group(name)
    for s in (-1,1):
        part('Stud',s*3.35,height/2,0,.5,height,.62,timber)
        if name=='Fence': part('Knot',s*3.35,2.42,0,.5,.42,.71,cord)
    n=2 if name=='Fence' else int(height/2)
    for i in range(n):
        part('Slat',0,(i+.5)*height/n,0,7.24,.56 if name=='Fence' else height/n,.38,palette[i+1])
    if name!='Fence':
        part('Brace',0,height*.5,.247,math.hypot(height-1.1,6),.44,.13,timber,rz=math.degrees(math.atan((height-1.1)/6)))
    part('Cap',0,height-.15,0,7.24,.3,.68,palette[5])
for name,height in [('Seam',8),('RailEnd',2.9),('HalfEnd',4)]:
    group(name)
    part('Timber',0,height/2,0,.8,height,.8,timber)
    part('Cap',0,height-.15,0,.8,.3,.8,palette[5])
group('Frame')
for s in (-1,1):
    part('Side',s*3.05,3.44,0,1.1,6.88,.48,palette[1])
    part('Trim',s*2.66,3.44,0,.32,6.88,.64,timber)
    part('Boot',s*3.05,.42,0,1.1,.84,.7,shadow)
part('Lintel',0,7.44,0,7.2,1.12,.66,palette[4])
part('Header',0,7.06,0,5.56,.36,.78,timber)
group('Door')
for i in range(4): part('Panel',(i-1.5)*1.25,3.44,0,1.25,6.88,.32,['209A94','27AFA3'][i%2])
for s in (-1,1):
    part('Batten',0,3.4+2.28*s,0,4.94,.55,.46,timber)
    part('Hinge',-1.98,3.4+2.28*s,0,1,.33,.54,iron)
    part('Handle',1.74,3.18,.33*s,.43,.55,.55,sun,ry=90,shape='tube')
part('Latch',1.74,3.18,0,.66,1,.42,iron)
group('Post')
part('Spar',0,4,0,.8,8,.8,palette[1])
for s in (-1,1):
    part('Collar',0,4+3.6*s,0,.8,.72,.8,timber)
    part('Lashing',0,4+3.02*s,0,.58,.8,.8,cord,rz=90,shape='tube')
group('Stairs')
for i in range(10):
    part('Tread',0,.8*i+.4,3.6-i*.8,5.9,.8,.8,palette[(i*5)%6],shape='stud')
for s in (-1,1):
    part('Rail',s*2.46,3.82,0,.53,.5,10.78,timber,rx=45)
    part('Rope rail',s*2.83,5.68,0,.2,.2,10.45,cord,rx=45)
    for t in (-1,1): part('Support',s*2.83,4.77+t*3.57,-3.57*t,.33,2.2,.33,shadow)
group('Roof')
for i in range(5):
    part('Shingle',0,.4+i*.8,3.2-i*1.6,8,.39,math.sqrt(80)/5,['158891','21A59E','38B3A2'][i%3],rx=math.degrees(math.atan(.5)))
for s in (-1,1):
    part('Trim',s*3.7,1.78,0,.48,.6,8.91,timber,rx=math.degrees(math.atan(.5)))
    part('Fascia',0,2+1.89*s,-3.82*s,8,.46,.38,cord)
group('Chest')
part('Base',0,1.03,0,4.38,2.06,3.15,palette[1])
part('Rim',0,2.03,0,4.49,.26,3.25,shadow)
part('Lid',0,2.52,0,4.48,.78,3.24,palette[5],shape='stud')
for s in (-1,1):
    part('Strap',s*1.55,1.5,0,.45,3,3.33,iron)
    part('Rivet',s*1.55,1.3,1.69,.1,.21,.21,sun,ry=90,shape='tube')
    part('Handle',s*2.28,1.33,0,.22,.39,1.1,iron)
part('Lock',0,1.93,1.71,.87,.88,.23,sun)
part('Keyhole',0,1.93,1.84,.22,.38,.07,shadow)
group('Net')
for s in (-1,1):
    part('Rail',s*3.56,-.31,0,.88,.62,8,palette[3])
    part('Rail',0,-.31,s*3.56,6.24,.62,.88,palette[5])
    for t in (-1,1): part('Wrap',s*3.56,-.32,t*3.5,.96,.75,.43,cord)
for i in range(-2,3):
    part('Weft',i*1.18,-.53,0,.115,.15,6.47,white)
    part('Warp',0,-.6,i*1.18,6.47,.15,.115,cord)
group('Grill')
for s in (-1,1):
    for t in (-1,1):
        part('Leg',s*1.28,.84,t*.9,.29,1.78,.3,timber,rz=s*8)
        part('Shoe',s*1.36,.14,t*.9,.4,.28,.4,iron)
    part('Handle',s*1.89,1.92,0,.53,.22,.85,cord)
    part('Rim',0,2.21,s*1.17,3.56,.24,.18,iron)
part('Kiln',0,1.78,0,3.55,.8,2.39,'C64529')
part('Embers',0,2.19,0,3.31,.09,2.08,'542F28')
for i in range(-4,5):
    part('Rack',i*.375,2.34,0,.14,.14,2.42,'777481')
for i in (-1,0,1):
    part('Vent',i*.48,1.78,1.21,.26,.33,.07,iron)
part('Meal',0,2.54,0,1.94,.32,.92,'FFAC53',ry=-12)
part('Fin',1.03,2.54,.23,.55,.28,.78,'E85940',ry=24)
for i in (-1,0,1):
    part('Sear',i*.43,2.715,i*.094,.085,.04,.66,'A34425',ry=-25)
group('Purifier')
part('Sled',0,.22,0,3.86,.44,2.44,timber,shape='stud')
for s in (-1,1):
    part('Foot',s*1.63,.46,0,.22,.24,2.51,cord)
part('Stove',-.77,.88,0,1.75,.86,1.8,iron)
part('Embers',-.77,.89,.91,1.14,.45,.07,shadow)
def upright(name,x,y,z,height,diameter,c):
    part(name,x,y,z,height,diameter,diameter,c,rz=90,shape='tube')
upright('Tank',-.77,2,0,1.48,1.94,teal)
for h in (1.39,2.69): upright('Band',-.77,h,0,.15,2.03,white)
upright('Hood',-.77,2.88,0,.24,1.69,sun)
upright('Riser',-.77,3.16,0,.44,.28,palette[4])
part('Pipe',.2,3.34,0,2.2,.29,.29,palette[4],shape='tube')
upright('Spout',1.18,3.03,0,.69,.28,palette[4])
upright('Nozzle',1.18,2.73,0,.25,.44,cord)
upright('Cup',1.12,.99,0,1.1,1.03,'2997C5')
upright('Lip',1.12,1.53,0,.12,1.12,white)
upright('Meal',1.12,1.61,0,.05,.94,'48F8FA')
part('Gauge',-.77,2,.986,.45,.85,.08,iron)
part('Meter',-.77,1.95,1.04,.22,.52,.065,'54EAF0')
group('Rod')
upright('Handle',0,0,0,1.42,.27,shadow)
upright('Wrap',0,0,0,.85,.29,cord)
upright('Pole',0,2,0,2.81,.18,'E28B39')
upright('Reed',0,4.42,0,2.14,.115,white)
for h in (.66,1.35,3.39,4.88):
    upright('Tie',0,h,0,.16,.23,red)
part('Spool',0,.56,.27,.45,.58,.58,teal,shape='tube')
part('Crank',.28,.56,.27,.21,.2,.2,iron,shape='tube')
upright('Tip',0,5.45,0,.21,.21,iron)
group('Bobber')
upright('Float',0,.03,0,.64,.56,white)
upright('BobTop',0,.31,0,.39,.58,red)
upright('Pin',0,.64,0,.35,.105,sun)
group('Coconut')
upright('Fruit',0,.58,0,1.08,1.32,'945025')
upright('Rind',0,.97,0,.32,1.27,'BC7538')
upright('Crown',0,1.16,0,.15,1.04,'D39956')
for x,z in ((-.2,0),(.14,-.2),(.14,.21)):
    upright('Eye',x,1.25,z,.055,.22,shadow)
part('Sprout',.48,1.22,-.23,.89,.14,.35,'8BBF35',ry=19,rz=18)
group('Mango')
part('Fruit',0,.56,0,1.12,1.16,.92,'FF9F22',rz=22)
part('Blush',-.19,.89,0,.87,.66,.86,'F46925',rz=22)
part('Stalk',-.29,1.27,0,.16,.42,.16,timber,rz=19)
part('Leaf',.18,1.39,0,.99,.19,.55,'48B535',rz=-8,ry=12)

group('Planter')
part('Bed',0,.39,0,4.96,.78,3.05,timber)
part('Soil',0,.94,0,4.5,.42,2.55,'623826')
for s in (-1,1):
    part('Side',0,.96,s*1.4,5,.63,.27,palette[2])
    part('End',s*2.37,.96,0,.26,.63,2.53,palette[1])
    for t in (-1,1): part('Binding',2*s,.73,t*1.43,.32,1.17,.29,cord)
for x in (-1.32,0,1.32):
    for a in (-1,1):
        part('Shoot',x+a*.23,1.48,0,.77,.24,.45,'74BE39',rz=34*a)
    part('Crop',x,1.6,.24,.79,.84,.8,'F44C31',ry=x*25)
    part('Calyx',x,2.05,.18,.47,.2,.55,'439C40',ry=25)
for name in ('Cup','SaltCup','FreshCup'):
    group(name)
    upright('Grip',0,0,0,1.1,.82,'2EAFC7')
    upright('Lip',0,.51,0,.14,.93,white)
    upright('Inside',0,.59,0,.04,.74,{'Cup':'215068','SaltCup':'488BC7','FreshCup':'4FFFF3'}[name])
    for y in (.23,-.26): part('Handle',.51,y,0,.38,.14,.19,white)
    part('Handle',.64,-.02,0,.14,.58,.19,white)
for name in ('Axe','Pick','Spear','Hammer'):
    group(name)
    upright('Shaft',0,.45,0,5.5 if name=='Spear' else 3.07,.24 if name=='Spear' else .31,palette[2])
    upright('Grip',0,0,0,.74,.36,timber)
    y=2.9 if name=='Spear' else 1.55
    for t in (-1,0,1): upright('Twine',0,y+t*.115,0,.09,.39,cord)
    if name=='Spear':
        part('Point',0,3.59,0,.35,.36,1.23,white,rx=-90,shape='wedge')
        part('Barb',0,3.25,.22,.22,.67,.22,palette[4],rx=-27)
    elif name=='Pick':
        part('Bar',0,1.87,0,.44,.34,1.7,timber)
        for s in (-1,1): part('Tooth',0,1.69,s*1,.38,.29,.81,palette[5],rx=30*s)
    elif name=='Hammer':
        part('Head',0,1.86,0,.73,.74,1.48,iron)
        for s in (-1,1): part('Cap',0,1.86,s*.69,.81,.81,.18,'9AB3BD')
    else:
        part('Axehead',0,1.91,-.31,.46,.66,1.15,timber)
        part('Blade',0,1.87,-.87,.31,.88,.45,'E89749',rx=-10)
        part('Edge',0,1.84,-1.11,.18,.92,.12,white,rx=-10)
group('Bandage')
part('Gauze',0,0,0,.87,.98,.98,'FFF5D4',shape='tube')
part('Stripe',0,0,0,.28,1,1,red,shape='tube')
part('Flap',0,-.41,-.62,.86,.18,.81,white)
for name,c,fin,length,h in [('Sardine','69BEC6','376D91',1.48,.51),('Snapper','E55C61','AA2543',1.58,.94),
        ('Mackerel','70AFA2','19626C',1.92,.66),('Tuna','3A70AF','234172',2.14,1.06),('Dorado','FFC834','E97C20',1.94,.82)]:
    group(name)
    part('Back',0,0,0,length,h,.57,c)
    part('Belly',0,-.35*h,0,length-.12,h*.42,.6,'FFF2D6')
    for s in (-1,1):
        part('Eye',length*.35,h*.09,s*.3,.14,.17,.08,iron)
        part('Fork',-length*.59,s*.14,0,.56,.27,.32,fin,rz=-31*s)
        part('Fin',-.12,-.04,s*.36,.41,.18,.23,fin,rz=23)
    part('Top',-.14,h*.55,0,length*.43,.19,.21,fin,rz=13)
    if name in ('Mackerel','Dorado'):
        for i in range(3): part('Bar',i*.28-.65,h*.28,0,.12,.33,.6,fin,rz=18)
# Nose points toward -Z. Tail pivots at the caudal peduncle.
group('Shark')
part('Back',0,0,.15,2.53,1.88,4.41,'416E8B')
part('Flank',0,-.43,-.18,2.59,1.07,4.14,'6298AE')
part('Belly',0,-.91,-.49,2.36,.52,4.04,'F5F1D9')
part('Snout',0,-.03,-2.27,2.27,1.17,1.52,'5E93AC',rx=-10)
part('Nose',0,-.18,-3.04,1.88,.62,.48,'79AAC0',rx=-11)
part('Mouth',0,-.58,-2.71,2.04,.44,.78,'44283E')
part('Jaw',0,-.92,-2.55,2.08,.42,1.4,'FFEDCF',rx=5)
for i in range(-2,3): part('Tooth',i*.36,-.5,-3.14,.22,.29,.12,'FFFFED',rz=45)
part('Dorsal',0,1.42,.41,.38,1.66,1.66,'365D80',shape='wedge')
part('Tip',0,2.08,1.11,.39,.29,.34,'73B4BE')
for s in (-1,1):
    part('Fin',s*1.88,-.41,.23,1.97,.26,1.04,'325A77',ry=-s*24,rz=-s*16)
    part('Eye',1.14*s,.12,-2.49,.26,.59,.58,white)
    part('Pupil',1.28*s,.13,-2.59,.08,.39,.32,'10283F')
    part('Glint',1.33*s,.2,-2.66,.05,.12,.09,'FFFFFF')
    for i in range(3): part('Gill',s*1.31,0,-1.41+.23*i,.066,.72,.088,'29485E',rx=-14)
part('Taper',0,-.04,2.28,1.52,1.46,1.65,'437B98')
group('SharkTail')
part('Fin',0,.12,.86,.47,1.97,.63,'3C6588',rx=31)
part('Tip',0,.96,1.37,.35,1.04,.45,'3C6588',rx=36)
part('Lobe',0,-.48,1.11,.36,1.23,.49,'5588A6',rx=-53)
part('Root',0,0,.22,.92,.92,1.3,'487C94')

# Release kit. Local Y is up, local origin rests on the socket / shelf.
for name,tint in [('Bench',teal),('Press','B6615B'),('Forge','32739B')]:
    group(name)
    for side in (-1,1):
        for end in (-1,1):
            part('Timber',side*1.8,1.13,end*.91,.39,2.26,.42,timber)
            part('Collar',side*1.8,.29,end*.91,.44,.26,.47,iron)
        part('Brace',side*1.8,.62,0,.25,.25,2.42,shadow)
        part('Board',side*1.02,1.66,1.05,1.96,.61,.19,tint)
        part('Latch',side*1.02,1.68,1.18,.5,.13,.12,sun)
    for i in range(4):
        part('Board',0,2.23,-.99+.66*i,4.6,.32,.66,palette[i])
    part('Beam',0,.66,0,4,.21,1.76,timber)
    part('Canvas',-.22,2.42,.12,2.32,.055,1.64,tint)
    if name=='Bench':
        for i in range(3):
            part('Roll',1.39,2.53+i*.21,-.3,.22,.23,1.5,cord,ry=90,shape='tube')
        part('Shaft',-.5,2.55,0,1.58,.18,.16,timber,ry=28)
        part('GripMetal',-1.11,2.56,.3,.42,.36,.93,iron,ry=28)
        for i in range(4):part('Bolt',.31+i*.16,2.53,.67,.22,.09,.09,sun,rz=90,shape='tube')
    elif name=='Press':
        for side in (-1,1): part('Brace',side,3.12,-.12,.22,1.55,.28,iron)
        part('Beam',0,3.97,-.12,2.5,.27,.49,timber)
        part('Bolt',0,3.71,-.12,1.34,.21,.21,iron,rz=90,shape='tube')
        part('Shaft',0,4.33,-.12,1.22,.2,.2,sun)
        for y in (2.56,3.06):part('Rim',0,y,-.12,.17,1.48,1.48,cord,rz=90,shape='tube')
        part('Crystal',0,2.83,-.12,.99,.32,.81,'76E2E4',ry=32)
    else:
        for i in range(4):part('Barrel',1.45,2.56+.23*i,-.54,.24,.8,.8,iron if i%2 else sun,rz=90,shape='tube')
        part('GripMetal',-.37,2.7,0,1.44,.62,1.15,'466073')
        part('GripMetal',-.37,3.11,0,2.32,.29,1.2,iron)
        part('Gilt',-.37,3.29,0,2.22,.08,1.15,sun)
        for i in range(3):part('Blade',-.8+i*.64,.99,0,.58,.43,1.29,'658CA8')
group('HarborLight')
part('Timber',0,2.3,0,.55,4.6,.55,timber)
for y,r in [(.29,1.4),(.72,.85),(4.26,1.25),(5.57,1.22),(5.82,.83)]:
    part('Collar',0,y,0,.31,r,r,iron if y<5 else teal,rz=90,shape='tube')
part('Wick',0,4.9,0,.84,1.1,.84,'99FFF5')
for a in range(4):
    part('Gilt',.45*math.cos(a*1.57),4.9,.45*math.sin(a*1.57),.1,1.2,.1,sun)
group('Sunken')
for i in range(4):
    part('Board',0,.17+.28*i,0,2.76,.277,1.62,palette[i])
for i in range(5):
    a=math.radians(-72+36*i)
    part('Lid',0,1.08+.68*math.cos(a),.68*math.sin(a),2.79,.3,.52,teal,rx=36*i-72)
for side in (-1,1):
    part('Collar',side*1.03,.62,0,.23,1.21,1.76,iron)
    part('Collar',side*1.03,1.08,0,.25,1.74,1.74,sun,shape='tube')
    part('Bolt',side*1.03,.32,.915,.14,.14,.14,cord)
part('Latch',0,1.06,.9,.54,.54,.19,sun,rz=45)
part('Crystal',0,1.06,1.02,.23,.23,.14,'75FFF1',rz=45)
group('Pearl')
for i in range(-3,4):
    part('Rim',i*.176,.22+abs(i)*.063,0,.31,.21,1.38-.11*abs(i),'ED8B80' if i%2 else 'FFCEAB',ry=i*10,rz=i*8)
    part('Rim',i*.176,.62,-.36,.3,.21,1.21-.08*abs(i),'FFA795' if i%2 else 'FFD9A4',rx=53,ry=9*i)
part('Crystal',0,.56,.22,.59,.58,.58,'FCFBDC',rz=44,ry=23,shape='tube')
# Offset pockets with nested mineral strata and three distinct coral silhouettes.
for bank in range(3):
    group('Grotto'+str(bank+1))
    rng=__import__('random').Random(32+bank)
    # Continue each shelf down to the voxel sand instead of hanging over a gap.
    bottom=-16.32-[-10.16,-11.42,-12.68][bank]
    part('KeelStone',0,(bottom-2.46)/2,0,12.8,-2.46-bottom,10.45,'2C536C',ry=8)
    for j in range(4):
        part('Strata' if j<3 else 'Sand',0,-2.4+.61*j,0,12-j*1.5,.93,9.5-j*1.3,
             ['355872','47728B','739396','E7CB99'][j],ry=(-1)**j*(6+j*2))
    for s in [-1,1]:
        for j in range(3):
            part('Rock',3.8*s,j*.83-.24,-1.8,2.3-.21*j,1.28,3-j*.3,['40778B','62909A','88A8A0'][j],ry=s*(14+j*8),rz=s*6)
    for j in [-1,0,1]:
        part('Vault',2.6*j,3.17-abs(j)*.45,-1.8,3.5,1.25,2.7,'487987',ry=j*6,rz=-j*16)
        part('Sand',2.6*j,3.86-abs(j)*.45,-1.8,3.25,.21,2.55,'BAAF84',ry=j*6,rz=-j*16)
    branch,tip=[('D74865','FFAD82'),('6550A8','DE98F7'),('D67524','FFCD53')][bank]
    for i in range(3):
        x,z=(-2.31,1.14) if i==0 else (2.49,.94) if i==1 else (.31,-1.73)
        y=-.13 if i!=2 else 3.88
        for j in range(-2,3):
            a=math.radians(18*j)
            h=rng.uniform(.85,1.68)
            if bank==0:
                part('Branch',x-math.sin(a)*h*.5,y+math.cos(a)*h*.5,z,.18,h,.2,branch,rz=18*j)
                part('Leaf',x-math.sin(a)*h,y+math.cos(a)*h,z,.24,.33,.24,tip,rz=18*j)
            elif bank==1:
                part('Tube',x+j*.25,y+h*.5,z+math.sin(j*2)*.26,h,.31,.31,branch,rz=90,shape='tube')
                part('Rim',x+j*.25,y+h,z+math.sin(j*2)*.26,.14,.4,.4,tip,rz=90,shape='tube')
            else:
                part('Leaf',x+math.sin(j*2)*.28,y+.17*(j+3),z+math.cos(j*3)*.24,.14,h,h,branch if j%2 else tip,rz=90+j*6,shape='tube')
        for j in range(4):
            h=rng.uniform(1.14,2.35)
            part('Frond',x+(j-1.5)*.23,y+h*.43,z-.49,.24,h,.16,['278D84','53CB95'][j%2],ry=j*40,rz=28-17*j)
    for j in range(11):
        part('Rubble',rng.uniform(-3.5,3.5),-.1,rng.uniform(1.5,2.26),rng.uniform(.27,.8),.35,.5,'899494',ry=j*28,rz=j*13)

m=meshes['wedge']
m.clear_geometry()
m.from_pydata([(x,y,z) for x in (-.5,.5) for y,z in [(-.5,-.5),(-.5,.5),(.5,.5)]],[],[(0,1,2),(5,4,3),(0,3,4,1),(1,4,5,2),(2,5,3,0)])
m.update()
bpy.context.view_layer.update()
rows=['-- Generated from the Blender kit in art/structures.py.','return {']
for name,g in groups.items():
    rows.append('    '+name+'={')
    for o in g.objects:
        loc,rot,size=o.matrix_world.decompose()
        xyz=axes.transposed()@(loc-g.instance_offset)
        mat=axes.transposed()@rot.to_matrix()
        data=[o['part'],o['form'],o.material_slots[0].material.name]+[round(n,5) if abs(n)>1e-5 else 0 for n in [*xyz,*size,*sum([list(r) for r in mat],[])]]
        rows.append('        {'+json.dumps(data,separators=(',',':'))[1:-1]+'},')
    rows.append('    },')
rows.append('}')
(out/'src'/'Structures.luau').write_text('\n'.join(rows)+'\n')
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(out/'art'/'Structures.blend'),compress=True)
print('Exported',len(groups),'models',len(bpy.data.objects),'parts')
