"""Render a physical sample of the same Luau field as the client.
blender -b raft/art/Pelagic.blend -P raft/art/shelf.py -- /tmp/shelf.tsv
"""
import bpy,sys,math,random
from pathlib import Path
from mathutils import Vector as V
root=Path(__file__).resolve().parent
sc=bpy.context.scene
models={}
for obj in list(sc.objects):
    if obj.type=='ARMATURE':models[obj.name]=obj
for name,rig in models.items():
    rig.hide_render=True
    for o in rig.children:o.hide_render=True
groups={}
def add(name,x,y,z,s,yaw):
    if name not in groups:
        col=bpy.data.collections.new(name+' copies')
        for p in models[name].children:
            cp=p.copy();cp.parent=None;cp.modifiers.clear();cp.hide_render=False
            col.objects.link(cp)
        groups[name]=col
    obj=bpy.data.objects.new(name+' instance',None)
    obj.instance_type='COLLECTION';obj.instance_collection=groups[name]
    obj.location=(x,y,z)
    obj.rotation_euler[2]=yaw;obj.scale=(s,s,s)
    sc.collection.objects.link(obj)
verts=[];faces=[];tints=[]
for line in Path(sys.argv[-1]).read_text().splitlines():
    name,*row=line.split()
    x,y,z,s,yaw,shade=map(float,row)
    if name=='terrain':
        n=len(verts)
        verts.append((x,y,z));tints.append((s,yaw,shade))
        if n>=73 and n%73:faces.append([n-74,n-73,n,n-1][::-1])
    else:add(name,x,y,z-.085*s,s,yaw)
mesh=bpy.data.meshes.new('Shelf');mesh.from_pydata(verts,[],faces)
o=bpy.data.objects.new('Reef floor',mesh);sc.collection.objects.link(o)
sand=bpy.data.materials.new('Ripples')
sand.use_nodes=True
nt=sand.node_tree
n=nt.nodes.new('ShaderNodeTexNoise');n.inputs['Scale'].default_value=.94;n.inputs['Detail'].default_value=4
vec=nt.nodes.new('ShaderNodeTexCoord')
nt.links.new(vec.outputs['Object'],n.inputs[0])
r=nt.nodes.new('ShaderNodeValToRGB')
r.color_ramp.elements[0].color=(.17,.17,.127,1);r.color_ramp.elements[1].color=(.94,.76,.464,1)
nt.links.new(n.outputs[0],r.inputs[0]);nt.links.new(r.outputs[0],nt.nodes.get('Principled BSDF').inputs[0])
mesh.materials.append(sand)
for f in mesh.polygons:f.use_smooth=True
sc.world.node_tree.nodes['Background'].inputs[0].default_value=(.022,.25,.37,1)
sc.world.node_tree.nodes['Background'].inputs[1].default_value=1
random.seed(48)
for j in range(14):add('Tang' if j%5 else 'Wrasse',random.uniform(-8,6),random.uniform(0,6),random.uniform(5.3,8),random.uniform(.78,1.48),-1.68+random.random()*.47)
add('Turtle',2,-4,5.35,1.36,1.09)
cam=sc.camera
cam.data.type='PERSP';cam.data.lens=34;cam.location=(-16,-20,8.4)
cam.rotation_euler=(V((-1,0,3.9))-cam.location).to_track_quat('-Z','Y').to_euler()
bpy.ops.object.light_add(type='SUN',location=(0,0,58))
sun=bpy.context.object;sun.data.energy=2.6;sun.data.color=(.64,1,.96)
sun.rotation_euler=(.33,-.46,.2)
sc.render.resolution_x=1440;sc.render.resolution_y=810
sc.cycles.samples=17
sc.view_layers[0].use_pass_mist=True
sc.world.mist_settings.start=16
sc.world.mist_settings.depth=49
sc.world.mist_settings.falloff='LINEAR'
sc.use_nodes=True
nt=sc.node_tree;nt.nodes.clear()
r=nt.nodes.new('CompositorNodeRLayers')
mix=nt.nodes.new('CompositorNodeMixRGB')
mix.inputs[2].default_value=(.023,.23,.319,1)
nt.links.new(r.outputs['Mist'],mix.inputs[0]);nt.links.new(r.outputs['Image'],mix.inputs[1])
out=nt.nodes.new('CompositorNodeComposite');nt.links.new(mix.outputs[0],out.inputs[0])
sc.render.image_settings.file_format='JPEG';sc.render.image_settings.quality=93
sc.render.filepath=str(root/'Shelf.jpg')
bpy.ops.render.render(write_still=True)
