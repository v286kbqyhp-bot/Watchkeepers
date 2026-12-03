import bpy,json
from pathlib import Path
import numpy as np
R=Path(__file__).resolve().parents[4];W=R/'art-work/3d/characters/rafa-durand-goblin'
bpy.ops.wm.open_mainfile(filepath=str(W/'bound-review.blend'),load_ui=False)
body=bpy.data.objects['GOBLIN'];rig=bpy.data.objects['rafa-durand-goblin fitted rig']
# Restore the unchanged body's original binding; repair separate clothing/armor components independently.
with bpy.data.libraries.load(str(W/'bound-review.blend1'),link=False) as (a,b):b.objects=['GOBLIN']
ref=b.objects[0];assert len(ref.data.vertices)==len(body.data.vertices)
for g in list(body.vertex_groups):body.vertex_groups.remove(g)
for g in ref.vertex_groups:body.vertex_groups.new(name=g.name)
for v in ref.data.vertices:
 for g in v.groups:body.vertex_groups[g.group].add([v.index],g.weight,'REPLACE')
bpy.data.objects.remove(ref,do_unlink=True)
cs=json.loads(Path('/tmp/goblin-components.json').read_text());rep=[]
for c in cs['components']:
 if c['id']==2396:continue
 x,y,z=c['mean'];lo=c['min'];hi=c['max'];side='l' if x>0 else 'r'
 if c['id'] in [34058,34362,35174]:bone='pelvis'
 elif z>1.61:bone='Head'
 elif z>1.48:bone='neck_01'
 elif abs(x)>.19 and z>1.0:bone=('upperarm_' if z>1.32 else 'lowerarm_' if z>1.13 else 'hand_')+side
 elif z<.29:bone='foot_'+side
 elif z<.72:bone='calf_'+side
 elif z<1.03 and (hi[0]-lo[0])<.25:bone='thigh_'+side
 else:bone='pelvis' if z<1.27 else 'spine_03'
 ids=cs['indices'][str(c['id'])]
 for g in body.vertex_groups:g.remove(ids)
 group=body.vertex_groups.get(bone) or body.vertex_groups.new(name=bone);group.add(ids,1.,'REPLACE');rep.append({'component':c['id'],'vertices':len(ids),'bone':bone})
bpy.context.scene.frame_set(0)
bpy.ops.wm.save_as_mainfile(filepath=str(W/'bound-review.blend'),compress=True)
(W/'component-binding.json').write_text(json.dumps({'body_preserved_from_previous_binding':True,'separate_original_components':rep,'method':'cloth flaps follow pelvis; armor parts rigidly follow their anatomical segment; no new geometry'},indent=2))
print('COMPONENT_FIX',len(rep),flush=True)
