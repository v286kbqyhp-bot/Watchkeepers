import bpy,numpy as np,json,hashlib
from pathlib import Path
W=Path(__file__).resolve().parent;f=W/'eirvanna-static-actions-review.blend';bpy.ops.wm.open_mainfile(filepath=str(f),load_ui=False)
build=json.loads((W/'static-actions-build.json').read_text());rows=[]
for s in bpy.data.scenes:
 bpy.context.window.scene=s;body=bpy.data.objects[s['body']];m=body.data
 raw=np.empty(len(m.vertices)*3,np.float32);m.vertices.foreach_get('co',raw);assert hashlib.sha256(raw.tobytes()).hexdigest()==build['original_geometry_sha256'];v=raw.reshape(-1,3);delta=np.empty(len(v)*3,np.float32);m.shape_keys.key_blocks[1].data.foreach_get('co',delta);delta=delta.reshape(-1,3)-v
 assert np.abs(delta[v[:,2]<.96]).max()==0;assert np.max(np.abs(delta[v[:,2]>1.53]-[0,0,.004]))<3e-7;assert not body.modifiers
 record={'scene':s.name,'range':[s.frame_start,s.frame_end],'original_pose_preserved':True,'face_rigid':True,'max_breath_m':float(np.linalg.norm(delta,axis=1).max()),'min_z':1e9}
 for fr in range(s.frame_end+2):
  s.frame_set(fr);bpy.context.view_layer.update();mw=np.array(body.matrix_world);assert np.max(np.abs(mw[:3,:3]-np.eye(3)))<1e-7
  z=(v[:,2]+delta[:,2]*m.shape_keys.key_blocks[1].value).min()+mw[2,3];record['min_z']=min(record['min_z'],float(z))
  assert z>=-.00001
 rows.append(record)
report={'sha256':hashlib.sha256(f.read_bytes()).hexdigest(),'rows':rows,'status':'technical readback; visual review separate'};(W/'static-actions-verification.json').write_text(json.dumps(report,indent=2));print(report)
