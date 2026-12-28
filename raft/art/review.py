"""Render the Blender action board and optional reel into a temporary directory."""
import bpy,json,sys
from pathlib import Path
scene=bpy.context.scene
rig=bpy.data.objects.get('Deckhand') or bpy.data.objects['Angler']
clips=json.loads(rig['clips'])
scene.render.resolution_x=640
scene.render.resolution_y=400
scene.cycles.samples=3
scene.cycles.max_bounces=1
dest=Path(sys.argv[sys.argv.index('--')+1])
dest.mkdir(exist_ok=True,parents=True)
sequence='reel' in sys.argv
keys=['idle','walk','run','jump','fall','land','swim','equip','charge','throw','pull','axe','pick','hammer','spear','harpoon','hurt','eat','drink','bandage','plant','chest','revive','death']
if rig.name=='Angler':keys=['windup','cast','bite','strike','reel','land','show','stow']
index=0
for i,key in enumerate(keys):
    start,length,*hit=clips[key]
    for f in (range(0,length,2) if sequence else [hit[0] if hit and hit[0] else length//3]):
        scene.frame_set(start+f)
        scene.render.filepath=str(dest/('%04d.png'%index))
        bpy.ops.render.render(write_still=True)
        index+=1
