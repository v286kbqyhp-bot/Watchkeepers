import bpy,numpy as np,json,hashlib,math
from pathlib import Path
from mathutils import Vector
W=Path(__file__).resolve().parent;FILE=W/'elf-archery-complete-review.blend'
def signature(ob):
 raw=np.empty(len(ob.data.vertices)*3,np.float32);ob.data.vertices.foreach_get('co',raw);h=hashlib.sha256(raw.tobytes())
 for v in ob.data.vertices:
  for g in v.groups:h.update(f'{g.group}:{g.weight:.9g};'.encode())
 return h.hexdigest()
bpy.ops.wm.open_mainfile(filepath=str(W/'elf-kevin-archery-review.blend'),load_ui=False)
names=['ArmChest','Bag','Belt','Cloth','Chest','Boat','EyeHair','Eyes','Face','DarkNik Wavy Bob.001']
baseline={n:signature(bpy.data.objects[n]) for n in names};rig=bpy.data.objects['Elf Quaternius fitted rig'];lengths={b.name:b.length for b in rig.data.bones}
bpy.ops.wm.open_mainfile(filepath=str(FILE),load_ui=False);s=bpy.data.scenes['Elf - Complete archery'];bpy.context.window.scene=s;rig=bpy.data.objects['Elf Quaternius fitted rig'];bow=bpy.data.objects['Kevin bow - elf grip'];arrow=bpy.data.objects['Kevin arrow - nocked then released'];curve=bpy.data.objects['Bowstring - tips and nocking point'];bm=bpy.data.objects['Human_BowMesh']
assert all(signature(bpy.data.objects[n])==baseline[n] for n in names)
max_len=0.;max_scale=0.;grip_error=0.;nock_error=0.;tip_error=0.;lengths_live=[];prev={};steps={};snap={}
for f in range(146):
 s.frame_set(f);bpy.context.view_layer.update();dg=bpy.context.evaluated_depsgraph_get()
 for b in rig.pose.bones:
  max_len=max(max_len,abs(b.length-lengths[b.name]));max_scale=max(max_scale,max(abs(a-1) for a in b.scale))
  if b.name in ['upperarm_l','lowerarm_l','upperarm_r','lowerarm_r']:
   q=b.matrix.to_quaternion()
   if b.name in prev:
    ang=q.rotation_difference(prev[b.name]).angle;ang=min(ang,2*math.pi-ang)
    if ang>steps.get(b.name,{}).get('radians',-1):steps[b.name]={'frame':f,'radians':ang}
   prev[b.name]=q.copy()
 points=[Vector(p.co[:3]) for p in curve.data.splines[0].points]
 lengths_live.append((points[0]-points[1]).length+(points[1]-points[2]).length)
 ev=bm.evaluated_get(dg)
 for inds,point in [([0,1,14,15],points[0]),([60,61,74,75],points[2])]:
  actual=sum((ev.matrix_world@ev.data.vertices[i].co for i in inds),Vector())/4;tip_error=max(tip_error,(actual-point).length)
 g=rig.matrix_world@rig.pose.bones['hand_l'].matrix@rig.data.bones['hand_l'].matrix_local.inverted()@Vector((.575,-.072,1.018));grip_error=max(grip_error,(g-bow.location).length)
 if f<=105:
  n=((rig.matrix_world@rig.pose.bones['index_03_r'].head)+(rig.matrix_world@rig.pose.bones['middle_03_r'].head))*.5;nock_error=max(nock_error,(n-points[1]).length,(arrow.location-points[1]).length)
 if f in [0,145]:snap[f]={'body':{b.name:np.array(b.matrix) for b in rig.pose.bones},'bow':np.array(bow.matrix_world),'string':np.array(points),'arrow':np.array(arrow.matrix_world)}
assert max_len<1e-5 and max_scale<1e-6 and grip_error<1e-5 and nock_error<1e-5 and tip_error<1e-4
seams={'body':max(float(np.max(np.abs(snap[0]['body'][n]-snap[145]['body'][n]))) for n in snap[0]['body']),'bow':float(np.max(np.abs(snap[0]['bow']-snap[145]['bow']))),'string':float(np.max(np.abs(snap[0]['string']-snap[145]['string']))),'arrow':float(np.max(np.abs(snap[0]['arrow']-snap[145]['arrow'])))}
assert max(seams.values())<1e-4
report={'sha256':hashlib.sha256(FILE.read_bytes()).hexdigest(),'all_character_meshes_and_weights_unchanged':True,'max_bone_length_error_m':max_len,'max_bone_scale_error':max_scale,'bow_grip_error_m':grip_error,'draw_hand_arrow_string_error_m':nock_error,'string_to_mesh_tip_error_m':tip_error,'string_length_range_m':[min(lengths_live),max(lengths_live)],'largest_arm_frame_steps':steps,'loop_seams':seams,'frames_checked':146,'status':'numeric readback only; requires rendered visual inspection'}
(W/'archery-complete-readback.json').write_text(json.dumps(report,indent=2));print(json.dumps(report),flush=True)
