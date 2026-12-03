import bpy,numpy as np,json,hashlib
from pathlib import Path
W=Path(__file__).resolve().parent;f=W/'eirvanna-actions-review.blend';bpy.ops.wm.open_mainfile(filepath=str(f),load_ui=False);out={'sha256':hashlib.sha256(f.read_bytes()).hexdigest(),'scenes':[],'missing_images':[]}
for im in bpy.data.images:
 if im.source=='FILE' and not im.packed_file and im.filepath and not Path(bpy.path.abspath(im.filepath)).exists():out['missing_images'].append(im.name)
for s in sorted(bpy.data.scenes,key=lambda a:a.name):
 bpy.context.window.scene=s;body=bpy.data.objects[s['body']];num=int(s.name[:2]);row={'scene':s.name,'frames':0,'min_z':1e6,'max_face_nonrigid_error':0};v=np.empty(len(body.data.vertices)*3,np.float32);body.data.vertices.foreach_get('co',v);v=v.reshape(-1,3);face=np.flatnonzero(v[:,2]>1.58)[::20];reference=None;sample0=None;stepmax=0;prev=None
 for fr in range(s.frame_end+2):
  s.frame_set(fr);bpy.context.view_layer.update();ev=body.evaluated_get(bpy.context.evaluated_depsgraph_get());p=np.empty(len(ev.data.vertices)*3,np.float32);ev.data.vertices.foreach_get('co',p);p=p.reshape(-1,3);M=np.array(ev.matrix_world);p=p@M[:3,:3].T+M[:3,3];row['min_z']=min(row['min_z'],float(p[:,2].min()));row['frames']+=1
  pf=p[face];center=pf.mean(0);pc=pf-center
  if reference is None:reference=pc.copy();sample0=p.copy()
  U,_,V=np.linalg.svd(reference.T@pc);rot=U@V;error=float(np.linalg.norm(reference@rot-pc,axis=1).max());row['max_face_nonrigid_error']=max(row['max_face_nonrigid_error'],error)
  if prev is not None:stepmax=max(stepmax,float(np.linalg.norm(p-prev,axis=1).max()))
  prev=p.copy()
  if fr==s.frame_end+1 and num not in [11,12]:row['seam_error_m']=float(np.abs(p-sample0).max())
 row['max_frame_step_m']=stepmax;out['scenes'].append(row)
 print(row,flush=True)
 assert row['min_z']>-.0001,row
 assert row['max_face_nonrigid_error']<.0001,row
 if num not in [11,12]:assert row['seam_error_m']<.0001,row
assert not out['missing_images'],out['missing_images']
(W/'actions-verification.json').write_text(json.dumps(out,indent=2));print('FINAL CHECK COMPLETE',flush=True)
