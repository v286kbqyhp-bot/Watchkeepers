import bpy,numpy as np,json,hashlib
from pathlib import Path
W=Path(__file__).resolve().parent;file=W/'eirvanna-hit-review.blend'
def raw(o):
 a=np.empty(len(o.data.vertices)*3,np.float32);o.data.vertices.foreach_get('co',a);return a.reshape(-1,3)
def signature(o):
 h=hashlib.sha256(raw(o).tobytes())
 for v in o.data.vertices:
  for g in v.groups:h.update(f'{o.vertex_groups[g.group].name}:{g.weight:.9g};'.encode())
 for uv in o.data.uv_layers:
  a=np.empty(len(uv.data)*2,np.float32);uv.data.foreach_get('uv',a);h.update(a.tobytes())
 return h.hexdigest()
bpy.ops.wm.open_mainfile(filepath=str(W/'eirvanna-walk-body-trial.blend'),load_ui=False);expected=signature(bpy.data.objects['Mesh_0'])
bpy.ops.wm.open_mainfile(filepath=str(file),load_ui=False);rows=[]
for s in sorted(bpy.data.scenes,key=lambda x:x.name):
 bpy.context.window.scene=s;b=bpy.data.objects[s['body']];r=bpy.data.objects[s['rig']];v=raw(b);head=np.flatnonzero(v[:,2]>1.58);lower=np.flatnonzero(v[:,2]<.80);edges=np.array([e.vertices[:] for e in b.data.edges]);edge0=np.linalg.norm(v[edges[:,0]]-v[edges[:,1]],axis=1)
 assert signature(b)==expected
 maxlow=maxhead=maxbone=maxscale=maxstep=maxedge=0.;prev=None
 for f in range(91):
  s.frame_set(f);dg=bpy.context.evaluated_depsgraph_get();ev=b.evaluated_get(dg);a=raw(ev);assert np.isfinite(a).all()
  if f==0:start=a.copy()
  maxlow=max(maxlow,float(np.abs(a[lower]-v[lower]).max()))
  M=np.array(r.pose.bones['Head'].matrix@r.data.bones['Head'].matrix_local.inverted());want=v[head]@M[:3,:3].T+M[:3,3];maxhead=max(maxhead,float(np.abs(a[head]-want).max()))
  maxbone=max(maxbone,max(abs((p.tail-p.head).length-p.bone.length) for p in r.pose.bones));maxscale=max(maxscale,max(abs(x-1) for p in r.pose.bones for x in p.scale))
  maxedge=max(maxedge,float((np.linalg.norm(a[edges[:,0]]-a[edges[:,1]],axis=1)-edge0).max()))
  if prev is not None:maxstep=max(maxstep,float(np.linalg.norm(a-prev,axis=1).max()))
  prev=a
 seam=float(np.abs(a-start).max());assert maxlow<1e-5 and maxhead<1e-5 and maxbone<1e-5 and maxscale<1e-6 and seam<1e-5,(maxlow,maxhead,maxbone,seam)
 rows.append({'scene':s.name,'frames':91,'geometry_weights_uv_unchanged':True,'lower_robe_change_m':maxlow,'head_rigid_error_m':maxhead,'bone_length_error_m':maxbone,'bone_scale_error':maxscale,'seam_m':seam,'max_vertex_step_m':maxstep,'max_edge_extension_m':maxedge})
out={'file':file.name,'sha256':hashlib.sha256(file.read_bytes()).hexdigest(),'scenes':rows,'status':'numeric checks only; visual review separate'};(W/'hit-verification.json').write_text(json.dumps(out,indent=2));print(json.dumps(out),flush=True)
