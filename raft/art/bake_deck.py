"""Re-bake edited R6 and crab rigs with Blender. Quaternion order for CFrame is XYZW."""
import bpy,json
from pathlib import Path
scene=bpy.context.scene
out=['-- Baked from Blender at 60fps. Root position and XYZW rotations (1/10000).','return {']
for rig in [o for o in scene.objects if o.type=='ARMATURE' and 'bones' in o]:
    names=json.loads(rig['bones'])
    for clip,(start,duration,hit) in json.loads(rig['clips']).items():
        out.append(f'    {clip}={{hit={hit},')
        for t in sorted(set([0,hit,duration]+list(range(0,duration,5 if clip=='idle' else 2)))):
            scene.frame_set(start+t)
            p=rig.pose.bones[names[0]].location
            a=[p.x,p.z,-p.y]
            for bone in names:
                q=rig.pose.bones[bone].matrix_basis.to_quaternion().normalized()
                a.extend([q.x,q.z,-q.y,q.w])
            out.append('        {'+str(t)+','+','.join(str(round(x*10000)) for x in a)+'},')
        out.append('    },')
out.append('}')
(Path(__file__).resolve().parents[1]/'src'/'DeckClips.luau').write_text('\n'.join(out)+'\n')
