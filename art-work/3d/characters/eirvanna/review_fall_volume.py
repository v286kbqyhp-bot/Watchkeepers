import bpy,numpy as np,json,hashlib
from pathlib import Path
from mathutils import Vector
W=Path(__file__).resolve().parent;file=W/'eirvanna-fall-review.blend';bpy.ops.wm.open_mainfile(filepath=str(file),load_ui=False)
out=W.parents[3]/'art-work/2d/characters/eirvanna/fall-volume-review';out.mkdir(parents=True,exist_ok=True);r={'sha256':hashlib.sha256(file.read_bytes()).hexdigest(),'scenes':[]}
views={'front':(0,-7,2),'front45':(3,-7,2.4),'right':(7,0,1.4),'left':(-7,0,1.4),'back':(0,7,2),'back45':(-4,7,2.4)}
for s in bpy.data.scenes:
 bpy.context.window.scene=s;body=bpy.data.objects[s['body']];name='air' if 'hover' in s.name else 'ground';folder=out/name;folder.mkdir(exist_ok=True);rec={'scene':s.name,'min_z':100,'face_rigid_error_m':0,'frames':[]}
 v=np.empty(len(body.data.vertices)*3,np.float32);body.data.vertices.foreach_get('co',v);v=v.reshape(-1,3);ids=np.flatnonzero(v[:,2]>1.58)[::20];ref=None
 for f in range(s.frame_end+1):
  s.frame_set(f);ev=body.evaluated_get(bpy.context.evaluated_depsgraph_get());p=np.empty(len(ev.data.vertices)*3,np.float32);ev.data.vertices.foreach_get('co',p);p=p.reshape(-1,3);M=np.array(ev.matrix_world);p=p@M[:3,:3].T+M[:3,3];rec['min_z']=min(rec['min_z'],float(p[:,2].min()));pf=p[ids];pc=pf-pf.mean(0)
  if ref is None:ref=pc.copy()
  U,_,V=np.linalg.svd(ref.T@pc);rec['face_rigid_error_m']=max(rec['face_rigid_error_m'],float(np.linalg.norm(ref@(U@V)-pc,axis=1).max()))
 assert rec['min_z']>-.0001,rec
 assert rec['face_rigid_error_m']<.0001,rec
 for vn,pos in views.items():
  s.camera.location=pos;s.camera.rotation_euler=(Vector((.15,.35,.65))-s.camera.location).to_track_quat('-Z','Y').to_euler();s.camera.data.ortho_scale=2.8;s.render.resolution_x=s.render.resolution_y=650
  for f in [0,18,36,54,72,s.frame_end]:
   s.frame_set(f);s.render.filepath=str(folder/f'{vn}-{f:03}.png');bpy.ops.render.render(write_still=True);rec['frames'].append({'view':vn,'frame':f})
 s.camera.location=views['front45'];s.camera.rotation_euler=(Vector((.15,.35,.65))-s.camera.location).to_track_quat('-Z','Y').to_euler();s.render.resolution_x=s.render.resolution_y=400
 for f in range(s.frame_end+1):
  s.frame_set(f);s.render.filepath=str(folder/f'continuous-{f:03}.png');bpy.ops.render.render(write_still=True)
 r['scenes'].append(rec)
(out/'receipt.json').write_text(json.dumps(r,indent=2));(W/'fall-volume-verification.json').write_text(json.dumps(r,indent=2));print('FALL VOLUME REVIEW COMPLETE',flush=True)
