"""Use absolute shape-key timing for the same evaluated vertex frames."""
import bpy,numpy as np,json,hashlib
from pathlib import Path
W=Path(__file__).resolve().parent;src=W/'druid-fall-review.blend'
bpy.ops.wm.open_mainfile(filepath=str(src),load_ui=False);s=bpy.context.scene;b=bpy.data.objects[s['body']];keys=b.data.shape_keys;keys.animation_data_clear();keys.use_relative=False
for k in keys.key_blocks:k.interpolation='KEY_LINEAR'
for f,k in enumerate(list(keys.key_blocks)[1:]):
 keys.eval_time=k.frame;keys.keyframe_insert(data_path='eval_time',frame=f)
for l in keys.animation_data.action.layers:
 for st in l.strips:
  for bag in st.channelbags:
   for c in bag.fcurves:
    for k in c.keyframe_points:k.interpolation='LINEAR'
expected=np.load(W/'fall-corrective-cache.npz')['frames'];errors=[]
for f in range(121):
 s.frame_set(f);dg=bpy.context.evaluated_depsgraph_get();e=b.evaluated_get(dg);p=np.empty(len(b.data.vertices)*3,np.float32);e.data.vertices.foreach_get('co',p);errors.append(float(np.abs(p.reshape(-1,3)-expected[f]).max()))
assert max(errors)<1e-6,max(errors)
s['status']='Exact vertex-equivalent absolute-key playback of druid-fall-review';s.frame_set(0);out=W/'druid-fall-playback.blend';bpy.ops.wm.save_as_mainfile(filepath=str(out),compress=True)
report={'source_sha256':hashlib.sha256(src.read_bytes()).hexdigest(),'output_sha256':hashlib.sha256(out.read_bytes()).hexdigest(),'maximum_local_vertex_error_m':max(errors),'frames_compared':121,'note':'Only shape key evaluation changes. Geometry, material, transforms and all visible integer frame outputs are unchanged.'};(W/'fall-playback-equivalence.json').write_text(json.dumps(report,indent=2));print(json.dumps(report))
