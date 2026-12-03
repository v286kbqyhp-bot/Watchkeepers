"""Ground entry correction into the exact already-approved settled fall.

Keep the approved final silhouette and contact bake. Transport the standing
entry correction with the existing bones, fading it out during the first 24
source frames; do not retarget the accepted ending a second time.
"""
import bpy,numpy as np,json,hashlib
from pathlib import Path
from mathutils import Vector
W=Path(__file__).resolve().parent;STAND=W/'druid-ground-idle-heel-planted-review.blend';FALL=W/'druid-fall-review.blend'
def evaluated(body):
 dg=bpy.context.evaluated_depsgraph_get();ev=body.evaluated_get(dg);v=np.empty(len(ev.data.vertices)*3,np.float32);ev.data.vertices.foreach_get('co',v);v=v.reshape(-1,3);M=np.array(ev.matrix_world);return v@M[:3,:3].T+M[:3,3],M
def sm(a,b,x):t=np.clip((x-a)/(b-a),0,1);return t*t*(3-2*t)
bpy.ops.wm.open_mainfile(filepath=str(STAND),load_ui=False);s=bpy.context.scene;s.frame_set(0);target,_=evaluated(bpy.data.objects[s['body']])
bpy.ops.wm.open_mainfile(filepath=str(FALL),load_ui=False);s=bpy.context.scene;s.frame_set(0);body=bpy.data.objects[s['body']];rig=bpy.data.objects[s['rig']];start,_=evaluated(body);start[:,2]-=.18;delta=target-start
head_weight=body.vertex_groups['Head'].index;headids=[v.index for v in body.data.vertices if any(g.group==head_weight and g.weight>.999 for g in v.groups)];global_delta=np.median(delta[headids],axis=0);regional=delta-global_delta
ref={p.name:p.matrix.to_3x3().copy() for p in rig.pose.bones};weights={}
for v in body.data.vertices:
 for g in v.groups:
  name=body.vertex_groups[g.group].name
  if name in ref:weights.setdefault(name,[]).append((v.index,g.weight))
groups={n:(np.array([i for i,w in pairs]),np.array([w for i,w in pairs])) for n,pairs in weights.items()}
cape=np.load(W/'fall-region-masks.npz')['cape'];frames=[];metrics=[]
for f in range(121):
 s.frame_set(f);p,M=evaluated(body);original=p.copy();sf=max(0,f-15);p[:,2]-=.18*(1-float(sm(0,22,sf)));strength=1-float(sm(0,24,sf));change=np.zeros_like(delta)
 for n,(ids,ws) in groups.items():
  rotation=np.array(rig.pose.bones[n].matrix.to_3x3()@ref[n].inverted());change[ids]+=(regional[ids]@rotation.T)*ws[:,None]
 p+=(global_delta+change)*strength
 # Preserve the source contact policy: only free hem can be corrected.
 p[:,2]+=np.maximum(.006-p[:,2],0)*sm(0,.04,cape)*strength
 if f>=39:assert float(np.abs(p-original).max())<1e-5
 local=(p-M[:3,3])@np.linalg.inv(M[:3,:3]).T;frames.append(local.astype(np.float32));metrics.append({'frame':f,'min_z':float(p[:,2].min()),'approved_pose_error_m':float(np.abs(p-original).max()),'entry_strength':strength})
body.shape_key_clear();body.shape_key_add(name='Original source rest geometry')
for f,p in enumerate(frames):
 k=body.shape_key_add(name=f'Ground entry and approved fall {f:03}');k.data.foreach_set('co',p.ravel())
 for fr,val in ([(f-1,0),(f,1)] if f==120 else [(f-1,0),(f,1),(f+1,0)]):k.value=val;k.keyframe_insert(data_path='value',frame=fr)
 k.value=0
for l in body.data.shape_keys.animation_data.action.layers:
 for st in l.strips:
  for bag in st.channelbags:
   for c in bag.fcurves:
    for k in c.keyframe_points:k.interpolation='LINEAR'
s.name='Druid - Ground fall';s['review_frames']=[0,15,24,30,36,48,60,96,120];s['review_continuous_range']=[15,96];s['review_center']=(-.1,.35,.65);s['review_scale']=3.3;s['status']='Corrected grounded entry, exact approved ending from frame 39; pending visual review';s.frame_set(0)
out=W/'druid-ground-fall-review.blend';bpy.ops.wm.save_as_mainfile(filepath=str(out),compress=True)
(W/'ground-fall-approved-ending.json').write_text(json.dumps({'file':out.name,'sha256':hashlib.sha256(out.read_bytes()).hexdigest(),'standing_source_sha256':hashlib.sha256(STAND.read_bytes()).hexdigest(),'approved_fall_sha256':hashlib.sha256(FALL.read_bytes()).hexdigest(),'exact_approved_ending_from':39,'rows':metrics,'status':'pending review'},indent=2))
