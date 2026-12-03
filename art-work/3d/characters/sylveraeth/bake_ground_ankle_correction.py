import bpy,numpy as np,json,hashlib
from pathlib import Path
W=Path(__file__).resolve().parent;src=W/'druid-ground-idle-anatomy-refit-review.blend';out=W/'druid-ground-idle-anatomy-refit-fast-review.blend';bpy.ops.wm.open_mainfile(filepath=str(src),load_ui=False);s=bpy.context.scene;b=bpy.data.objects[s['body']];cs=b.modifiers['Ground ankle volume correction'];v=np.array([x.co[:] for x in b.data.vertices],np.float32)
def points():
 b.data.update();bpy.context.view_layer.update();dg=bpy.context.evaluated_depsgraph_get();dg.update();ev=b.evaluated_get(dg);a=np.empty(len(v)*3,np.float32);ev.data.vertices.foreach_get('co',a);return a.reshape(-1,3)
refs={}
for f in [0,15,30,45,60,75,89]:s.frame_set(f);refs[f]=points().copy()
s.frame_set(0);desired=refs[0];cs.show_viewport=False;cs.show_render=False;base=points().copy();delta=desired-base;ids=np.flatnonzero(np.linalg.norm(delta,axis=1)>1e-8);key=b.shape_key_add(name='Ground standing - ankle correction baked');key.value=1.;jac=np.zeros((len(ids),3,3),np.float32)
for axis in range(3):
 q=v.copy();q[ids,axis]+=.001;key.data.foreach_set('co',q.ravel());jac[:,:,axis]=(points()[ids]-base[ids])/.001
correction=np.linalg.solve(jac.astype(float),delta[ids].astype(float)[...,None])[...,0];q=v.copy();q[ids]+=correction;key.data.foreach_set('co',q.ravel());b.modifiers.remove(cs);errors={}
for f,ref in refs.items():
 s.frame_set(f);actual=points();errors[f]=float(np.max(np.linalg.norm(actual-ref,axis=1)))
assert max(errors.values())<1e-5,errors
s.frame_set(0);bpy.ops.wm.save_as_mainfile(filepath=str(out),compress=True)
report={'source':src.name,'source_sha256':hashlib.sha256(src.read_bytes()).hexdigest(),'file':out.name,'sha256':hashlib.sha256(out.read_bytes()).hexdigest(),'corrected_vertices':len(ids),'maximum_source_offset_m':float(np.linalg.norm(correction,axis=1).max()),'sampled_equivalence_errors_m':errors,'status':'same current standing pose geometry; pose-specific corrective bake'};(W/'ground-idle-anatomy-refit-fast-bake.json').write_text(json.dumps(report,indent=2));print(json.dumps(report),flush=True)
