import bpy,json
from pathlib import Path
scene=bpy.context.scene
rig=bpy.data.objects['Angler']
joints=['RootJoint','Neck','Right Shoulder','Left Shoulder','Right Hip','Left Hip','Rod','Bend','Reel','Catch','Tail']
out=['-- Blender R6 bake. Time in frames at 60 Hz, root position then eleven XYZW rotations.','return {']
def quant(x):return str(round(x*10000))
for clip,(start,dur) in json.loads(rig['clips']).items():
    out.append('    '+clip+'={')
    step=3 if clip in ('cast','strike','land','reel','escape','show','stow') else 6 if dur<100 else 10
    for f in sorted(set(list(range(0,dur+1,step))+[dur])):
        scene.frame_set(start+f)
        p=rig.pose.bones['RootJoint'].location
        values=[p.x,p.z,-p.y]
        for name in joints:
            q=rig.pose.bones[name].matrix_basis.to_quaternion()
            values.extend((q.x,q.z,-q.y,q.w))
        out.append('        {'+str(f)+','+','.join(map(quant,values))+'},')
    out.append('    },')
out.append('}')
(Path(__file__).resolve().parent.parent/'src'/'AnglerClips.luau').write_text('\n'.join(out)+'\n')
