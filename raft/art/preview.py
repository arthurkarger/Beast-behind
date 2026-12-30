"""blender -b raft/art/Deckhand.blend -P raft/art/preview.py -- /tmp/poses"""
from pathlib import Path
import sys,json,bpy,re,math
from mathutils import Vector as V,Quaternion as Q,Matrix
base=Path(__file__).resolve().parent
scene=bpy.context.scene
rig=bpy.data.objects['Deckhand']
crab=bpy.data.objects['Reef runner']
out=Path(sys.argv[sys.argv.index('--')+1])
combat='--combat' in sys.argv
out.mkdir(exist_ok=True,parents=True)
scene.render.resolution_x=768
scene.render.resolution_y=432
scene.cycles.samples=4
scene.cycles.max_bounces=2
scene.cycles.use_denoising=False
scene.camera.data.ortho_scale=12.6
scene.camera.location=(12,10,2.6)
scene.camera.rotation_euler=(V((0,.77,-.46))-scene.camera.location).to_track_quat('-Z','Y').to_euler()
crab.location=(0,0,-3)
# Use the same named equipment and frame basis as the runtime.
src=(base.parent/'src'/'Structures.luau').read_text()
tools={}
axis=Matrix(((1,0,0),(0,0,-1),(0,1,0)))
for key in ['Spear','Axe','Hammer','Pick','Bandage','IronSpear','Harpoon','DepthGun','CoralBlade','Fang']:
    if '    '+key+'={' in src:
        section=src.split('    '+key+'={')[1].split('    },')[0]
    else:
        data=(base.parent/'src'/'SalvageKit.luau').read_text()
        section=data.split('\n'+key+'={')[1].split('\n},')[0]
    parent=bpy.data.objects.new(key,None)
    scene.collection.objects.link(parent)
    tools[key]=parent
    for line in section.splitlines():
        if not line.strip().startswith('{'):continue
        row=json.loads(line.strip().rstrip(',').replace('{','[').replace('}',']'))
        bpy.ops.mesh.primitive_cube_add(size=1)
        obj=bpy.context.object
        obj.parent=parent
        obj.location=axis@V(row[3:6])
        obj.scale=V((row[6],row[8],row[7]))
        obj.rotation_mode='QUATERNION'
        obj.rotation_quaternion=(axis@Matrix([row[9:12],row[12:15],row[15:18]])@axis.transposed()).to_quaternion()
        mat=bpy.data.materials.get(row[2]) or bpy.data.materials.new(row[2])
        mat.diffuse_color=tuple((v/255)**2.2 for v in bytes.fromhex(row[2]))+(1,)
        obj.data.materials.append(mat)
def hide(parent,flag):
    for ob in parent.children:ob.hide_render=flag
index=0
playlist=[('idle',None,1),('walk',None,2),('run',None,3),('jump',None,1),('fall',None,1),('land',None,1),('equip','Axe',1),('axe','Axe',2),('pick','Pick',2),('hammer','Hammer',2),('spear','Spear',3),('bandage','Bandage',1),('revive',None,1),('hurt',None,1),('death',None,1),('scuttle',None,3),('snap',None,2),('flinch',None,1),('topple',None,1)]
if combat:
    playlist=[]
    for k in ['Spear','IronSpear','CoralBlade','Fang','Harpoon','DepthGun']:
        for n in range(1,2 if k in ('Harpoon','DepthGun') else 4):
            playlist.append((('dive' if k in ('Fang','DepthGun') else 'deck')+k+str(n),k,1))
    scene.render.resolution_x,scene.render.resolution_y=640,360
    scene.camera.data.ortho_scale=11.4
    scene.cycles.samples=5
for key,tool,repeats in playlist:
    isCrab=key in ('scuttle','snap','flinch','topple')
    hide(crab,not isCrab)
    hide(rig,isCrab)
    for name,t in tools.items():hide(t,name!=tool)
    if isCrab:
        scene.camera.location=(4,9,1.6)
        scene.camera.rotation_euler=(V((0,.27,-1.98))-scene.camera.location).to_track_quat('-Z','Y').to_euler()
        scene.camera.data.ortho_scale=8.7
    start,length,_=json.loads((crab if isCrab else rig)['clips'])[key]
    if key=='idle':length=50
    for _ in range(repeats):
        for t in range(0,length,2):
            scene.frame_set(start+t)
            if tool:
                obj=tools[tool]
                obj.location=rig.pose.bones['Right Shoulder'].matrix@V((.5,.16,-1.32))
                obj.rotation_mode='QUATERNION'
                obj.rotation_quaternion=rig.pose.bones['Rod'].matrix_basis.to_quaternion()
            scene.render.filepath=str(out/('%04d.png'%index))
            bpy.ops.render.render(write_still=True)
            index+=1
