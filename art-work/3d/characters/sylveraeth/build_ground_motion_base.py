"""Rebase the corrected standing mesh and rig together, preserving secondary keys.

The ankle correction was pose-specific. Bake that fixed standing state into a
separate rest mesh before attempting locomotion; do not animate through the
old inverse-pose correction.
"""
import bpy,numpy as np,json,hashlib
from pathlib import Path
W=Path(__file__).resolve().parent;BASE=W/'druid-ground-idle-heel-planted-review.blend'
bpy.ops.wm.open_mainfile(filepath=str(BASE),load_ui=False);s=bpy.context.scene;s.frame_set(0);body=bpy.data.objects[s['body']];rig=bpy.data.objects[s['rig']];keys=body.data.shape_keys;action=keys.animation_data.action
names=[k.name for k in keys.key_blocks if not k.name.startswith(('Basis','Ground standing'))]
keys.animation_data_clear()
for n in names:keys.key_blocks[n].value=0
def points():
 body.data.update();bpy.context.view_layer.update();dg=bpy.context.evaluated_depsgraph_get();e=body.evaluated_get(dg);a=np.empty(len(e.data.vertices)*3,np.float32);e.data.vertices.foreach_get('co',a);return a.reshape(-1,3)
base=points();posed={}
for n in names:
 key=keys.key_blocks[n];key.value=1;posed[n]=points();key.value=0
matrices={p.name:p.matrix.copy() for p in rig.pose.bones};lengths={b.name:b.length for b in rig.data.bones}
body.shape_key_clear();body.data.vertices.foreach_set('co',base.ravel());body.shape_key_add(name='Basis - corrected standing rest')
for n in names:k=body.shape_key_add(name=n);k.data.foreach_set('co',posed[n].ravel());k.value=0
rig.animation_data_clear()
bpy.ops.object.select_all(action='DESELECT');rig.hide_set(False);rig.select_set(True);bpy.context.view_layer.objects.active=rig;bpy.ops.object.mode_set(mode='EDIT')
for b in rig.data.edit_bones:b.matrix=matrices[b.name];b.length=lengths[b.name];b.use_connect=False
bpy.ops.object.mode_set(mode='OBJECT')
for p in rig.pose.bones:p.matrix_basis.identity()
err=float(np.abs(points()-base).max());assert err<1e-5,err
body.data.shape_keys.animation_data_create();body.data.shape_keys.animation_data.action=action;body.data.shape_keys.animation_data.action_slot=action.slots[0]
s.name='Druid Ground - corrected rest for locomotion';s.frame_set(0)
out=W/'druid-ground-motion-base.blend';bpy.ops.wm.save_as_mainfile(filepath=str(out),compress=True)
(W/'ground-motion-base.json').write_text(json.dumps({'file':out.name,'sha256':hashlib.sha256(out.read_bytes()).hexdigest(),'source_sha256':hashlib.sha256(BASE.read_bytes()).hexdigest(),'rest_equivalence_m':err,'retained_secondary_keys':names,'status':'derived standing rest; not an animation approval'},indent=2))
