"""blender -b -P harbor/preview.py after building Lobby.rbxlx."""
import bpy,math,xml.etree.ElementTree as ET
from mathutils import Matrix, Vector
bpy.ops.wm.read_factory_settings(use_empty=True)
scene=bpy.context.scene
bpy.ops.mesh.primitive_cube_add(size=1)
cube=bpy.context.object
bpy.ops.mesh.primitive_cylinder_add(vertices=48,radius=.5,depth=1)
cyl=bpy.context.object
cyl.data.transform(Matrix.Rotation(math.pi/2,4,'Y'))
M=Matrix(((1,0,0),(0,0,-1),(0,1,0)))
mats={}
for item in ET.parse('Lobby.rbxlx').iter('Item'):
    if item.get('class')!='Part':continue
    def prop(k):return item[0].find('*[@name="'+k+'"]')
    name=prop('Name').text
    x,y,z,*R=[float(v.text) for v in prop('CFrame')]
    size=[float(v.text) for v in prop('size')]
    o=(cyl if prop('shape').text=='2' else cube).copy()
    o.data=o.data.copy()
    scene.collection.objects.link(o)
    o.name=name
    o.matrix_world=Matrix.Translation(M@Vector((x,y,z)))@(M@Matrix([R[i:i+3] for i in range(0,9,3)])@Matrix.Diagonal(size)).to_4x4()
    key=int(prop('Color3uint8').text)
    if key not in mats:
        mat=mats[key]=bpy.data.materials.new(hex(key))
        mat.diffuse_color=tuple((((key>>i)&255)/255)**2.2 for i in (16,8,0))+(1,)
        mat.roughness=.85
    o.data.materials.append(mats[key])
for o in (cube,cyl):bpy.data.objects.remove(o,do_unlink=True)
scene.world=bpy.data.worlds.new("Daylight")
scene.world.color=(.68,.8,1.0)
sun=bpy.data.lights.new('Sun','SUN')
sun.energy=2.25
sun.angle=.16
s=bpy.data.objects.new("Sun",sun)
scene.collection.objects.link(s)
s.rotation_euler=(.53,-.42,-.45)
cam=bpy.data.objects.new('Overview',bpy.data.cameras.new('View'))
scene.collection.objects.link(cam)
scene.camera=cam
cam.location=(-17,-107,94)
cam.rotation_euler=(Vector((0,5,2))-cam.location).to_track_quat('-Z','Y').to_euler()
cam.data.type='ORTHO'
cam.data.ortho_scale=146
scene.render.engine='CYCLES'
scene.cycles.samples=12
scene.cycles.max_bounces=2
scene.cycles.use_denoising=False
scene.view_settings.view_transform='Standard'
scene.render.resolution_x=1280
scene.render.resolution_y=800
scene.render.resolution_percentage=100
scene.render.image_settings.file_format='JPEG'
scene.render.image_settings.quality=93
scene.render.filepath='harbor/Quay.jpg'
bpy.ops.render.render(write_still=True)
