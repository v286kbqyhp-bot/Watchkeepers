import bpy,numpy as np,json,hashlib
from pathlib import Path
W=Path(__file__).resolve().parent;p=W/'druid-ground-fall-legs-fixed-low-memory-review.blend';cache=np.load(W/'ground-fall-legs-fixed-cache.npz');expected=cache['frames'];alpha=cache['alpha'];bpy.ops.wm.open_mainfile(filepath=str(p),load_ui=False);s=bpy.context.scene;b=bpy.data.objects[s['body']];errs=[];minz=[];steps=[];prev=None
for f in range(121):
 s.frame_set(f);e=b.evaluated_get(bpy.context.evaluated_depsgraph_get());v=np.empty(len(e.data.vertices)*3,np.float32);e.data.vertices.foreach_get('co',v);v=v.reshape(-1,3);M=np.array(e.matrix_world);v=v@M[:3,:3].T+M[:3,3];errs.append(float(np.abs(v-expected[f]).max()));minz.append(float(v[alpha>.99,2].min()))
 if prev is not None:steps.append(float(np.linalg.norm(v[alpha>.99]-prev[alpha>.99],axis=1).max()))
 prev=v
assert max(errs)<1e-5;assert min(minz)>0
report={'sha256':hashlib.sha256(p.read_bytes()).hexdigest(),'frames':121,'saved_world_vertex_max_error_m':max(errs),'leg_min_z_m':min(minz),'max_leg_vertex_step_m':max(steps),'status':'numeric check only; visual review separate'};(W/'ground-fall-legs-readback.json').write_text(json.dumps(report,indent=2));print(report)
