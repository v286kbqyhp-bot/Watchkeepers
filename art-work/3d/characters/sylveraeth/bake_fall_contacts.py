"""Original-mesh corrective shapes for cape/hair contact; NOT cloth simulation.

The unstable cloth trial is deliberately excluded. Body, face, and limb
animation comes from the fitted rig with anatomical ground corrections.
"""
import bpy,numpy as np,json,hashlib
from pathlib import Path
W=Path(__file__).resolve().parent
bpy.ops.wm.open_mainfile(filepath=str(W/'druid-fall-body-trial.blend'),load_ui=False);s=bpy.context.scene;body=bpy.data.objects[s['body']]
masks=np.load(W/'fall-region-masks.npz');v=masks['rest'];cape=masks['cape'];n=len(v)
def smooth(a,b,x):t=np.clip((x-a)/(b-a),0,1);return t*t*(3-2*t)
r=np.linalg.norm((v-[-.13,-.18,1.51])/[.17,.20,.18],axis=1)
hair=smooth(1.20,2.60,r)*np.maximum(smooth(1.34,1.48,v[:,2]),smooth(-.02,.10,v[:,1])*smooth(1.28,1.38,v[:,2]))
# Back locks are close to the head pivot but sit behind the actual skull.
# Include their roots in the contact region; preserve the front facial shell.
hair=np.maximum(hair,smooth(-.12,-.08,v[:,1])*smooth(1.27,1.33,v[:,2]))
free=np.maximum(cape,hair);frames=[];metrics=[]
for f in range(121):
 s.frame_set(f);dg=bpy.context.evaluated_depsgraph_get();dg.update();ev=body.evaluated_get(dg);p=np.empty(n*3,np.float32);ev.data.vertices.foreach_get('co',p);p=p.reshape(-1,3);m=np.array(body.matrix_world);world=p@m[:3,:3].T+m[:3,3];before=world.copy()
 # Release the cape's elevated sculpted flare after impact. Pinned shoulders
 # remain on the original skin; folds retain their horizontal coordinates.
 settle=float(smooth(42,96,f));target=.012+.15*np.maximum(world[:,2],0)
 world[:,2]+=(target-world[:,2])*cape*settle
 # Exact floor contacts for cape edges and hair tips, with a narrow smooth
 # transition into the pinned skin. No corrective displacement of the face.
 influence=smooth(0,.04,free)
 world[:,2]+=np.maximum(.006-world[:,2],0)*influence
 local=(world-m[:3,3])@np.linalg.inv(m[:3,:3]).T;frames.append(local.astype(np.float32))
 face=(r<.8)&(v[:,2]>1.44)&(v[:,1]<-.15)
 metrics.append({'frame':f,'minimum_world_z':float(world[:,2].min()),'face_minimum_world_z':float(world[face,2].min()),'face_corrective_error_m':float(np.abs(world[face]-before[face]).max()),'max_contact_displacement_m':float(np.linalg.norm(world-before,axis=1).max())})
np.savez_compressed(W/'fall-corrective-cache.npz',frames=np.array(frames),free=free)
for mod in list(body.modifiers):body.modifiers.remove(mod)
body.shape_key_clear();body.shape_key_add(name='Original source rest geometry')
for f,p in enumerate(frames):
 k=body.shape_key_add(name=f'Fall contact baked {f:03}');k.data.foreach_set('co',p.ravel())
 for fr,val in ([(f-1,0),(f,1)] if f==120 else [(f-1,0),(f,1),(f+1,0)]):k.value=val;k.keyframe_insert(data_path='value',frame=fr)
 k.value=0
for l in body.data.shape_keys.animation_data.action.layers:
 for st in l.strips:
  for bag in st.channelbags:
   for c in bag.fcurves:
    for k in c.keyframe_points:k.interpolation='LINEAR'
s['status']='Corrective contact review; not cloth simulation; pending visual verification';s.frame_set(0)
file=W/'druid-fall-review.blend';bpy.ops.wm.save_as_mainfile(filepath=str(file),compress=True)
(W/'fall-corrective-report.json').write_text(json.dumps({'sha256':hashlib.sha256(file.read_bytes()).hexdigest(),'method':'Original source mesh contact corrective shapes; no unstable cloth simulation','source_vertices':n,'frames':metrics},indent=2));print('SAVED',file,flush=True)
