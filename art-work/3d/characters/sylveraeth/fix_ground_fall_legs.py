"""Reuse the approved standing leg binding for the existing Death01 trajectory.
Only anatomical leg surface vertices are replaced in the baked review mesh.
"""
import bpy,json,numpy as np,hashlib,math
from pathlib import Path
from mathutils import Matrix,Vector,Quaternion
W=Path(__file__).resolve().parent
GROUND=W/'druid-ground-fall-review.blend';RAW=W/'druid-fall-body-trial.blend';STAND=W/'druid-ground-idle-heel-planted-review.blend'
input_sha={p.name:hashlib.sha256(p.read_bytes()).hexdigest() for p in [GROUND,RAW,STAND]}
def sm(a,b,x):
 t=np.clip((x-a)/(b-a),0,1);return t*t*(3-2*t)
def evaluate(ob):
 bpy.context.view_layer.update();e=ob.evaluated_get(bpy.context.evaluated_depsgraph_get());v=np.empty(len(e.data.vertices)*3,np.float32);e.data.vertices.foreach_get('co',v);v=v.reshape(-1,3);M=np.array(e.matrix_world);return v@M[:3,:3].T+M[:3,3]
bpy.ops.wm.open_mainfile(filepath=str(GROUND),load_ui=False);s=bpy.context.scene;b=bpy.data.objects[s['body']];original=[]
for f in range(121):s.frame_set(f);original.append(evaluate(b))
original=np.array(original)
bpy.ops.wm.open_mainfile(filepath=str(RAW),load_ui=False);s=bpy.context.scene;r=bpy.data.objects[s['rig']];motions=[]
for f in range(121):
 s.frame_set(f);motions.append({n:r.matrix_world@r.pose.bones[n].matrix for n in ['pelvis','thigh_r','calf_r','foot_r','thigh_l','calf_l','foot_l']})
bpy.ops.wm.open_mainfile(filepath=str(STAND),load_ui=False);s=bpy.context.scene;s.frame_set(0);b=bpy.data.objects[s['body']];r=bpy.data.objects[s['rig']];base=evaluate(b)
restpose={p.name:(r.matrix_world@p.matrix).copy() for p in r.pose.bones};r.animation_data_clear()
for o in [b,b.parent,b.parent.parent]:
 if o:o.animation_data_clear()
if b.data.shape_keys:b.data.shape_keys.animation_data_clear()
for p in r.pose.bones:p.rotation_mode='QUATERNION'
maskfile=np.load(W/'ground-idle-anatomy-refit-masks.npz');masks={side:maskfile[side] for side in ['r','l']}
raw=np.empty(len(b.data.vertices)*3,np.float32);b.data.vertices.foreach_get('co',raw);raw=raw.reshape(-1,3)
alpha=np.zeros(len(raw))
for ids in masks.values():alpha[ids]=1-sm(.84,.94,raw[ids,2])
frames=[];metrics=[]
for f in range(121):
 s.frame_set(f);strength=float(sm(0,24,max(0,f-15)));old=motions[f]
 for side in ['r','l']:
  names=['thigh_'+side,'calf_'+side,'foot_'+side]
  # Match the source's thigh/calf directions using the anatomically fitted
  # pivot lengths and the approved stance's axial orientation.
  out={}
  hip=old[names[0]].translation+(restpose[names[0]].translation-motions[0][names[0]].translation)*(1-strength)
  ankle=old[names[2]].translation+(restpose[names[2]].translation-motions[0][names[2]].translation)*(1-strength)
  qcalf0=restpose[names[1]].to_quaternion();qcalf_target=(qcalf0@Vector((0,1,0))).rotation_difference(old[names[1]].to_quaternion()@Vector((0,1,0)))@qcalf0
  qfoot=qcalf0.slerp(qcalf_target,strength)@qcalf0.inverted()@restpose[names[2]].to_quaternion()
  # Use the actual approved sole volume for contact, rotating it rigidly.
  foot_ids=[int(i) for i in masks[side] if raw[i,2] < (.20 if side=='r' else .30)]
  inv=restpose[names[2]].inverted();sole_local=np.array([list(inv@Vector(base[i])) for i in foot_ids])
  sole_rot=sole_local@np.array(qfoot.to_matrix()).T
  ankle.z=max(ankle.z,.004-float(sole_rot[:,2].min()))
  L1=r.data.bones[names[0]].length;L2=r.data.bones[names[1]].length
  dv=ankle-hip;dist=min(dv.length,L1+L2-.0001);axis=dv.normalized();ankle=hip+axis*dist
  hint=old[names[1]].translation-hip;pole=hint-axis*hint.dot(axis)
  if pole.length<1e-5:pole=Vector((0,-1,0))-axis*axis.dot(Vector((0,-1,0)))
  pole.normalize();along=(L1*L1-L2*L2+dist*dist)/(2*dist);height=math.sqrt(max(0,L1*L1-along*along));knee=hip+axis*along+pole*height
  for n,h,t in [(names[0],hip,knee),(names[1],knee,ankle)]:
   q0=restpose[n].to_quaternion();q=(q0@Vector((0,1,0))).rotation_difference((t-h).normalized())@q0
   out[n]=Matrix.Translation(h)@q.to_matrix().to_4x4()
  out[names[2]]=Matrix.Translation(ankle)@qfoot.to_matrix().to_4x4()
  for n in names:
   r.pose.bones[n].matrix=r.matrix_world.inverted()@out[n];bpy.context.view_layer.update()
 p=evaluate(b)
 result=original[f]*(1-alpha[:,None])+p*alpha[:,None]
 # Record contact defects; do not hide them by globally lifting the model.
 metrics.append({'frame':f,'leg_min_z':float(result[alpha>.99,2].min()),'nonleg_error':float(np.abs(result[alpha==0]-original[f][alpha==0]).max())})
 frames.append(result.astype(np.float32))
np.savez_compressed(W/'ground-fall-legs-fixed-cache.npz',frames=np.array(frames),alpha=alpha)
bpy.ops.wm.open_mainfile(filepath=str(GROUND),load_ui=False);s=bpy.context.scene;b=bpy.data.objects[s['body']];M=np.array(b.matrix_world)
for f,p in enumerate(frames):
 s.frame_set(f);bpy.context.view_layer.update();M=np.array(b.matrix_world)
 k=b.data.shape_keys.key_blocks[f+1];local=(p-M[:3,3])@np.linalg.inv(M[:3,:3]).T;k.data.foreach_set('co',local.astype(np.float32).ravel())
s.name='Druid - Ground fall legs corrected';s['status']='Leg binding correction pending review';s['review_frames']=[0,24,30,40,48,118];s['review_continuous_range']=[15,65];s.frame_set(0)
out=W/'druid-ground-fall-legs-fixed-low-memory-review.blend';bpy.ops.wm.save_as_mainfile(filepath=str(out),compress=True)
report={'file':out.name,'sha256':hashlib.sha256(out.read_bytes()).hexdigest(),'inputs':input_sha,'modified_vertices':int(np.count_nonzero(alpha)),'metrics':metrics,'status':'internal trial pending visual check'}
(W/'ground-fall-legs-fixed-check.json').write_text(json.dumps(report,indent=2))
print('RESULT',out,'minimum',min(x['leg_min_z'] for x in metrics),flush=True)
