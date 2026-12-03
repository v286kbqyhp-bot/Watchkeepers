"""Read back the delivered Blender file and check contacts and facial rigidity."""
import bpy,numpy as np,json,hashlib
from pathlib import Path
W=Path(__file__).resolve().parent

def digest(b):
 v=np.empty(len(b.data.vertices)*3,np.float32);b.data.vertices.foreach_get('co',v)
 li=np.empty(len(b.data.loops),np.int32);b.data.loops.foreach_get('vertex_index',li)
 uv=np.empty(len(b.data.uv_layers.active.data)*2,np.float32);b.data.uv_layers.active.data.foreach_get('uv',uv)
 return {'vertices':len(b.data.vertices),'polygons':len(b.data.polygons),'rest_sha256':hashlib.sha256(v.tobytes()).hexdigest(),'topology_sha256':hashlib.sha256(li.tobytes()).hexdigest(),'uv_sha256':hashlib.sha256(uv.tobytes()).hexdigest()}
bpy.ops.wm.open_mainfile(filepath=str(W/'druid-reactions-review.blend'),load_ui=False);s=bpy.data.scenes['01 Druid - Hit_Chest'];original=digest(bpy.data.objects[s['body']])
file=W/'druid-fall-review.blend';bpy.ops.wm.open_mainfile(filepath=str(file),load_ui=False);s=bpy.context.scene;b=bpy.data.objects[s['body']];rig=bpy.data.objects[s['rig']];current=digest(b)
rest=np.load(W/'fall-region-masks.npz')['rest'];r=np.linalg.norm((rest-[-.13,-.18,1.51])/[.17,.20,.18],axis=1);face=(r<.8)&(rest[:,2]>1.44)&(rest[:,1]<-.15);a=rest[face].astype(float);a-=a.mean(axis=0)
rows=[];prev=None;last=None
for f in range(151):
 s.frame_set(f);ev=b.evaluated_get(bpy.context.evaluated_depsgraph_get());p=np.empty(len(rest)*3,np.float32);ev.data.vertices.foreach_get('co',p);p=p.reshape(-1,3);m=np.array(ev.matrix_world);p=p@m[:3,:3].T+m[:3,3]
 c=p[face].astype(float);c-=c.mean(axis=0);u,_,vt=np.linalg.svd(a.T@c);rot=u@vt;residual=float(np.linalg.norm(a@rot-c,axis=1).max())
 row={'frame':f,'finite':bool(np.isfinite(p).all()),'floor_min_m':float(p[:,2].min()),'face_rigid_residual_m':residual,'max_bone_scale_error':max(max(abs(v-1) for v in pb.scale) for pb in rig.pose.bones),'max_step_m':float(np.linalg.norm(p-prev,axis=1).max()) if prev is not None else 0}
 if f==120:last=p.copy()
 if f>120:row['end_hold_error_m']=float(np.abs(p-last).max())
 rows.append(row);prev=p.copy()
report={'file':str(file),'sha256':hashlib.sha256(file.read_bytes()).hexdigest(),'source_reactions_sha256':hashlib.sha256((W/'druid-reactions-review.blend').read_bytes()).hexdigest(),'original_geometry':original,'current_geometry':current,'rest_topology_uv_unchanged':original==current,'face_vertex_count':int(face.sum()),'face_scope':'front facial shell; back hair excluded','minimum_world_z_m':min(x['floor_min_m'] for x in rows),'maximum_face_rigid_residual_m':max(x['face_rigid_residual_m'] for x in rows),'maximum_bone_scale_error':max(x['max_bone_scale_error'] for x in rows),'maximum_end_hold_error_m':max(x.get('end_hold_error_m',0) for x in rows),'all_finite':all(x['finite'] for x in rows),'frames':rows}
(W/'fall-verification.json').write_text(json.dumps(report,indent=2));print(json.dumps({k:v for k,v in report.items() if k!='frames'},indent=2))
