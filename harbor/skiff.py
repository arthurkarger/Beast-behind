# blender -b -P harbor/skiff.py
import bpy,json,math
from pathlib import Path
bpy.ops.wm.read_factory_settings(use_empty=True)
pieces=[]
def beam(name,x,y,z,w,h,d,color,angle=0,roll=0):
    bpy.ops.mesh.primitive_cube_add(size=1,location=(x,-z,y),rotation=(0,math.radians(-roll),math.radians(angle)))
    o=bpy.context.object
    o.name=name
    o.dimensions=(w,d,h)
    mat=bpy.data.materials.get(color) or bpy.data.materials.new(color)
    mat.diffuse_color=tuple((c/255)**2.2 for c in bytes.fromhex(color))+(1,)
    o.data.materials.append(mat)
    bpy.context.view_layer.update()
    pieces.append([name,[o.location.x,o.location.z,-o.location.y],[o.dimensions.x,o.dimensions.z,o.dimensions.y],color,angle,roll])
beam('Keel',0,.22,0,4,.7,8,'793B27')
for s in (-1,1):
    for z,l,x,a in [(0,8,2,0),(-5.5,3.8,1.18,29),(4.78,1.95,1.55,-28)]:
        beam('Hull',s*x,.8,z,.37,1.3,l,'18A3A6',s*a)
        beam('Rail',s*x,1.5,z,.48,.24,l,'FFE6AB',s*a)
beam('Transom',0,.82,5.52,2.5,1.35,.3,'935336')
for z in (-3,0,3):beam('Bench',0,1,z,4,.28,1,'E69850')
beam('Mast',0,4.7,-2,.28,9,.28,'6D3F2F')
for i in range(6):
    w=4.9-i*.76
    beam('Canvas',w/2,2.9+i,-2,w,1.04,.16,'FFF5D2' if i%3 else 'FF6751')
beam('Pennant',-.84,8.8,-2,1.6,.8,.18,'FFCA40')
Path(__file__).with_name('skiff.json').write_text(json.dumps(pieces))
