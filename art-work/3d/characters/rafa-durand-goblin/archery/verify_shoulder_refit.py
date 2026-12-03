import bpy,json,hashlib,numpy as np
from pathlib import Path
from mathutils import Vector
O=Path(__file__).resolve().parent;source=O/'goblin-archery-low-memory-review.blend';target=O/'goblin-archery-shoulder-refit-review.blend';frames=[0,12,25,70,105,110,128,144]
def mesh(ob):
 e=ob.evaluated_get(bpy.context.evaluated_depsgraph_get());m=e.to_mesh();a=np.array([v.co[:] for v in m.vertices]);e.to_mesh_clear();return a
bpy.ops.wm.open_mainfile(filepath=str(source));body=bpy.data.objects['GOBLIN'];raw=np.array([v.co[:] for v in body.data.vertices]);ids=np.where((raw[:,2]<1.19)&(np.abs(raw[:,0])<.19))[0];base={}
for f in frames:bpy.context.scene.frame_set(f);base[f]=mesh(body)[ids]
bpy.ops.wm.open_mainfile(filepath=str(target));body=bpy.data.objects['GOBLIN'];s=bpy.context.scene;r=bpy.data.objects['rafa-durand-goblin fitted rig'];bow=bpy.data.objects['Kevin bow - goblin grip'];st=bpy.data.objects['Bowstring - tips and nocking point'];errors=[];grips=[];nocks=[]
for f in frames:
 s.frame_set(f);bpy.context.view_layer.update();errors.append(float(np.max(np.abs(mesh(body)[ids]-base[f]))));g=r.matrix_world@r.pose.bones['hand_l'].matrix@r.data.bones['hand_l'].matrix_local.inverted()@Vector((.275,-.055,1.065));grips.append((g-bow.location).length)
 if f<=105:
  n=r.matrix_world@r.pose.bones['hand_r'].matrix@r.data.bones['hand_r'].matrix_local.inverted()@Vector((-.275,-.055,1.065));nocks.append((n-Vector(st.data.splines[0].points[1].co[:3])).length)
result={'sha256':hashlib.sha256(target.read_bytes()).hexdigest(),'frames':frames,'original_vertex_coords_max_difference':float(np.max(np.abs(raw-np.array([v.co[:] for v in body.data.vertices])))),'lower_body_evaluated_max_difference_m':max(errors),'bow_grip_error_m':max(grips),'draw_string_contact_error_m':max(nocks),'visual':'six views at 0/25/70/105/110/144 and back-side continuous samples every 3 frames; native author review pending','limitations':'necklace/neck contact retained as a minor close-up intersection; no game export'}
(O/'shoulder-refit-qa'/'verification.json').write_text(json.dumps(result,indent=2));print(json.dumps(result,indent=2))
