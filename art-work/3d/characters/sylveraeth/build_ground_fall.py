"""Reuse the approved Druid Death01/contact procedure from a standing rest."""
import bpy,json,math,hashlib
import numpy as np
from pathlib import Path
from mathutils import Matrix,Vector,Quaternion
W=Path(__file__).resolve().parent;BASE=W/'druid-ground-motion-base.blend'
bpy.ops.wm.open_mainfile(filepath=str(BASE),load_ui=False);s=bpy.context.scene;s.name='Druid - Ground fall';s.frame_set(0)
body=bpy.data.objects[s['body']];rig=bpy.data.objects[s['rig']];src=bpy.data.objects['Quaternius casting source - reference only'];bob=body.parent;root=bob.parent
for o in [rig,bob,root]:o.animation_data_clear();o.location=(0,0,0)
body.data.shape_keys.animation_data_clear()
for k in body.data.shape_keys.key_blocks:k.value=0
for p in rig.pose.bones:p.matrix_basis.identity()
src.hide_set(False);a=bpy.data.actions['Death01'];src.animation_data.action=a;src.animation_data.action_slot=a.slots[0];samples=[]
for f in range(73):s.frame_set(f);samples.append({p.name:p.matrix.copy() for p in src.pose.bones})
src.hide_set(True);names=[b.name for b in rig.data.bones]
v=np.empty(len(body.data.vertices)*3,np.float32);body.data.vertices.foreach_get('co',v);v=v.reshape(-1,3);x,y,z=v.T
def smooth(a,b,x):t=np.clip((x-a)/(b-a),0,1);return t*t*(3-2*t)
def distance(n):
 b=rig.data.bones[n];h=np.array(b.head_local);d=np.array(b.tail_local)-h;t=np.clip((v-h)@d/(d@d),0,1);return np.linalg.norm(v-h-t[:,None]*d,axis=1)
masks=np.load(W/'fall-region-masks.npz');skin=masks['body'];arms=np.minimum.reduce([distance(n) for n in ['upperarm_r','lowerarm_r','hand_r','upperarm_l','lowerarm_l','hand_l']])
# Execute only the existing source-retarget/contact stage. The previously
# approved source file is read-only; all output names below are independent.
source=W/'build_fall_body.py';code=source.read_text();tail=code[code.index('rest={b.name:b.matrix_local.copy()'):]
assert 'height=.18*' in tail
tail=tail.replace('height=.18*','height=0.*').replace('druid-fall-body-trial.blend','druid-ground-fall-body-trial.blend').replace('fall-body-build.json','ground-fall-body-build.json').replace('Original hover','Ground standing').replace('Lose hover / Death01 begins','Ground Death01 begins').replace('loss of hover','grounded')
exec(compile(tail,str(source)+' [ground derivative]','exec'),globals())
source=W/'bake_fall_contacts.py';code=source.read_text();code=code.replace('druid-fall-body-trial.blend','druid-ground-fall-body-trial.blend').replace('druid-fall-review.blend','druid-ground-fall-review.blend').replace('fall-corrective-cache.npz','ground-fall-corrective-cache.npz').replace('fall-corrective-report.json','ground-fall-corrective-report.json')
exec(compile(code,str(source)+' [ground derivative]','exec'),globals())
s=bpy.context.scene;s['review_frames']=[0,15,24,36,48,60,72,96,120];s['review_continuous_range']=[15,96];s['review_center']=(-.1,.35,.65);s['review_scale']=3.3
bpy.ops.wm.save_as_mainfile(filepath=str(W/'druid-ground-fall-review.blend'),compress=True)
report_path=W/'ground-fall-corrective-report.json';report=json.loads(report_path.read_text());report['sha256']=hashlib.sha256((W/'druid-ground-fall-review.blend').read_bytes()).hexdigest();report_path.write_text(json.dumps(report,indent=2))
