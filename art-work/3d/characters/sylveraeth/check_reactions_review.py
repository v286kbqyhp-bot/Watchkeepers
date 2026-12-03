import bpy,json,hashlib,numpy as np
from pathlib import Path
W=Path(__file__).resolve().parent;file=W/'druid-reactions-review.blend'
bpy.ops.wm.open_mainfile(filepath=str(file),load_ui=False)
report={'sha256':hashlib.sha256(file.read_bytes()).hexdigest(),'scenes':[]}
for s in bpy.data.scenes:
 bpy.context.window.scene=s;body=bpy.data.objects[s['body']];rig=bpy.data.objects[s['rig']]
 n=len(body.data.vertices);v=np.empty(n*3,np.float32);body.data.vertices.foreach_get('co',v);v=v.reshape(-1,3)
 e=np.empty(len(body.data.edges)*2,np.int32);body.data.edges.foreach_get('vertices',e);e=e.reshape(-1,2);base=np.linalg.norm(v[e[:,0]]-v[e[:,1]],axis=1);valid=base>.001
 shape_data=[]
 for k in body.data.shape_keys.key_blocks:
  co=np.empty(n*3,np.float32);k.data.foreach_get('co',co);shape_data.append(co.reshape(-1,3))
 keys=body.data.shape_keys.key_blocks;length_error=scale_error=leg_error=head_error=0.;frames=[];endpoints=[]
 # Only fully head-weighted skull vertices; this verifies the rigid face region
 # separately from the neck blend, not all hair or cloth.
 face=(v[:,2]>1.445)&(v[:,2]<1.65)&(v[:,1]<-.12)&(np.abs(v[:,0]+.13)<.11)
 for f in range(181):
  s.frame_set(f);dg=bpy.context.evaluated_depsgraph_get();dg.update();ev=body.evaluated_get(dg);deformed=np.empty(n*3,np.float32);ev.data.vertices.foreach_get('co',deformed);deformed=deformed.reshape(-1,3);assert np.isfinite(deformed).all()
  shaped=shape_data[0].copy()
  for i,k in enumerate(keys):
   if i:shaped+=(shape_data[i]-shape_data[0])*k.value
  # Below 0.85 m excludes the lowered hand, which reaches the waist in this sculpt.
  leg_error=max(leg_error,float(np.abs(deformed[v[:,2]<.85]-shaped[v[:,2]<.85]).max()))
  hm=np.array(rig.pose.bones['Head'].matrix@rig.data.bones['Head'].matrix_local.inverted());expected=shaped[face]@hm[:3,:3].T+hm[:3,3]
  head_error=max(head_error,float(np.max(np.abs(expected-deformed[face]))))
  for b in rig.pose.bones:
   length_error=max(length_error,abs((b.tail-b.head).length-b.bone.length));scale_error=max(scale_error,max(abs(x-1) for x in b.scale))
  edge=np.linalg.norm(deformed[e[:,0]]-deformed[e[:,1]],axis=1)
  if 25<=f<=75:frames.append({'frame':f,'max_edge_extension_m':float((edge-base).max()),'edge_ratio_p99':float(np.percentile(edge[valid]/base[valid],99))})
  if f in [0,180]:endpoints.append(deformed)
 seam=float(np.abs(endpoints[0]-endpoints[1]).max());assert scale_error<1e-6 and length_error<1e-5 and leg_error<1e-5 and head_error<1e-5 and seam<1e-5,(length_error,leg_error,head_error,seam)
 report['scenes'].append({'scene':s.name,'frames_checked':181,'bone_length_error_m':length_error,'bone_scale_error':scale_error,'lower_body_added_deformation_m':leg_error,'rigid_face_residual_m':head_error,'loop_mesh_seam_m':seam,'edge_samples':frames})
report['status']='numerical checks only; visual and native playback checks separate'
(W/'reactions-readback.json').write_text(json.dumps(report,indent=2))
print(json.dumps({**report,'scenes':[{k:v for k,v in r.items() if k!='edge_samples'} for r in report['scenes']]},indent=2),flush=True)
