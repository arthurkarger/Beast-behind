"""blender -b raft/art/ReefShark.blend -P raft/art/bake_shark.py"""
import bpy,json
from pathlib import Path
from mathutils import Matrix as Mat, Vector as V
scene=bpy.context.scene
rig=bpy.data.objects['Breakwater']
order=json.loads(rig['order'])
A=Mat(((1,0,0),(0,0,-1),(0,1,0)))
def row(values):
    return '{'+json.dumps(values,separators=(',',':'))[1:-1]+'},'
def fmt(v):
    return [round(x,6) if abs(x)>1e-6 else 0 for x in v]
out=['-- Blender: Breakwater. Joint offsets, rigid geometry and bone-local clips.',
     'return {','    joints={']
for key in order:
    b=rig.data.bones[key]
    parent=order.index(b.parent.name)+1 if b.parent else 0
    offset=b.head_local-(b.parent.head_local if parent else V((0,0,0)))
    out.append('        '+row([key,parent]+fmt(A.transposed()@offset)))
out+=['    },','    shapes={']
for o in scene.objects:
    if o.parent!=rig or 'kind' not in o:continue
    b=rig.data.bones[o.parent_bone]
    point=A.transposed()@(o.location+V((0,b.length,0)))
    mat=A.transposed()@o.rotation_quaternion.to_matrix()
    data=[order.index(o.parent_bone)+1,o['part'],o['kind'],o.material_slots[0].material.name]+fmt(point)+fmt(o.scale)+fmt([x for r in mat for x in r])
    out.append('        '+row(data))
out+=['    },','    clips={']
for clip,(start,length) in json.loads(rig['clips']).items():
    out.append('        '+clip+'={')
    for f in range(0,length+1,2):
        scene.frame_set(start+f)
        values=list(A.transposed()@rig.pose.bones[order[0]].location)
        for key in order:
            q=rig.pose.bones[key].matrix_basis.to_quaternion()
            values.extend((q.x,q.z,-q.y,q.w))
        out.append('            '+row([round(x*10000) for x in values]))
    out.append('        },')
out+=['    },','}']
(Path(__file__).resolve().parents[1]/'src'/'SharkRig.luau').write_text('\n'.join(out)+'\n')
