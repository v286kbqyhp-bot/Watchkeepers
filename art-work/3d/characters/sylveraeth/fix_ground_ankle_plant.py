"""Author-directed posterior ankle correction, preserving the forefoot and sole."""
import bpy,numpy as np,json,hashlib
from pathlib import Path
W=Path(__file__).resolve().parent;src=W/'druid-ground-idle-anatomy-refit-fast-review.blend';out=W/'druid-ground-idle-heel-planted-review.blend'
bpy.ops.wm.open_mainfile(filepath=str(src),load_ui=False);s=bpy.context.scene;s.frame_set(0);b=bpy.data.objects[s['body']];v=np.array([x.co[:] for x in b.data.vertices],np.float32);m=np.load(W/'ground-idle-anatomy-refit-masks.npz');build=json.loads((W/'ground-idle-anatomy-refit-build.json').read_text())
def points():
 b.data.update();bpy.context.view_layer.update();dg=bpy.context.evaluated_depsgraph_get();dg.update();ev=b.evaluated_get(dg);a=np.empty(len(v)*3,np.float32);ev.data.vertices.foreach_get('co',a);return a.reshape(-1,3)
def sm(a,c,x):
 t=np.clip((x-a)/(c-a),0,1);return t*t*(3-2*t)
base=points().copy();root=b.parent.parent;root.location.z-=.03;delta=np.zeros_like(base);weights=np.zeros(len(v),np.float32)
for side in ['r','l']:
 ids=m[side];p=base[ids];ank=np.array(build['foot_targets'][side]);w=(1-sm(.16,.35,p[:,2]))*sm(ank[1]-.13,ank[1]-.06,p[:,1]);weights[ids]=w;delta[ids,1]=.03*w;gate=sm(ank[1]-.13,ank[1]-.06,p[:,1]);delta[ids,2]=.03*(1-sm(.012,.075,p[:,2])*gate)*(1-sm(.14,.25,p[:,2]));weights[ids]=np.maximum(w,abs(delta[ids,2])/.03)
cape=np.load(W/'fall-region-masks.npz')['cape'];ci=np.flatnonzero((cape>.1)&(base[:,2]<.033));delta[ci,2]=np.maximum(delta[ci,2],.033-base[ci,2]);weights[ci]=1
ids=np.flatnonzero(weights>1e-6);key=b.shape_key_add(name='Ground standing - ankle back and lowered');key.value=1.;jac=np.zeros((len(ids),3,3),np.float32)
for axis in range(3):
 q=v.copy();q[ids,axis]+=.001;key.data.foreach_set('co',q.ravel());jac[:,:,axis]=(points()[ids]-base[ids])/.001
correction=np.linalg.solve(jac.astype(float),delta[ids].astype(float)[...,None])[...,0];q=v.copy();q[ids]+=correction;key.data.foreach_set('co',q.ravel());actual=points();err=float(np.linalg.norm(actual-base-delta,axis=1).max());assert err<1e-5,err
s['status']='Author-directed ankle-back standing revision, pending visual review'
for screen in bpy.data.screens:
 for area in screen.areas:
  if area.type=='VIEW_3D':area.spaces.active.shading.show_shadows=True
bpy.ops.wm.save_as_mainfile(filepath=str(out),compress=True)
report={'source':src.name,'source_sha256':hashlib.sha256(src.read_bytes()).hexdigest(),'file':out.name,'sha256':hashlib.sha256(out.read_bytes()).hexdigest(),'requested_ankle_back_m':.03,'requested_ankle_down_m':.03,'root_lowered_m':.03,'corrected_vertices':len(ids),'maximum_deformation_solve_error_m':err,'source_basis_unchanged':True,'status':'pending six-angle and author review'};(W/'ground-idle-heel-planted-build.json').write_text(json.dumps(report,indent=2));np.savez(W/'ground-idle-heel-planted-delta.npz',before=base,after=actual,weights=weights);print(json.dumps(report),flush=True)
