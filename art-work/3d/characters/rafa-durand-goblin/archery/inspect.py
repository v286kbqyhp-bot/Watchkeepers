import bpy,json
from pathlib import Path
O=Path(__file__).resolve().parent
bpy.ops.wm.open_mainfile(filepath=str(O.parent/'goblin-walk-review.blend'))
s=bpy.context.scene;s.frame_set(0);r=bpy.data.objects['rafa-durand-goblin fitted rig']
print('OBJECTS',[(o.name,o.type,len(o.data.vertices) if o.type=='MESH' else 0,o.hide_render) for o in s.objects]);print('RIG',len(r.data.bones),list(r.matrix_world))
print('BONES',[(b.name,list(b.head_local),list(b.tail_local)) for b in r.data.bones if any(b.name.startswith(n) for n in ['upperarm','lowerarm','hand','index','middle','Head'])])
for o in s.objects:
 if o.type=='MESH':print('MOD',o.name,[(m.name,m.type) for m in o.modifiers], 'shapes',len(o.data.shape_keys.key_blocks) if o.data.shape_keys else 0)
