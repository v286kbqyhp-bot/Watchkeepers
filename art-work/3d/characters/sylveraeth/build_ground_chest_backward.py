"""Reverse the existing chest clip's sagittal recoil, retaining the planted legs."""
import bpy,json,hashlib
from pathlib import Path
from mathutils import Matrix,Quaternion,Vector
W=Path(__file__).resolve().parent
src=W/'druid-ground-hits-review.blend';sha=hashlib.sha256(src.read_bytes()).hexdigest()
bpy.ops.wm.open_mainfile(filepath=str(src),load_ui=False)
s=bpy.data.scenes['01 Druid - Ground Hit_Chest'];bpy.context.window.scene=s
r=bpy.data.objects[s['rig']];body=bpy.data.objects[s['body']]
seq=[]
for f in range(181):
 s.frame_set(f);seq.append({p.name:p.matrix.copy() for p in r.pose.bones})
ref=seq[0];order=[b.name for b in r.data.bones];torso={'spine_01','spine_02','spine_03','neck_01','Head'}
r.animation_data_clear();r.animation_data_create();a=bpy.data.actions.new('Druid chest hit - backward recoil');r.animation_data.action=a;a.use_fake_user=True
previous={};rows=[];legerr=0
for f in range(181):
 s.frame_set(f);world={}
 for n in order:
  b=r.data.bones[n];p=r.pose.bones[n];pn=b.parent.name if b.parent else None
  if n in torso:
   d=seq[f][n].to_quaternion()@ref[n].to_quaternion().inverted()
   # Reverse only sagittal pitch; preserve side tilt and turn components.
   d=Quaternion((d.w,-d.x,d.y,d.z));q=d@ref[n].to_quaternion()
   h=world[pn]@seq[f][pn].inverted()@seq[f][n].translation
   world[n]=Matrix.Translation(h)@q.to_matrix().to_4x4()
  elif pn:world[n]=world[pn]@seq[f][pn].inverted()@seq[f][n]
  else:world[n]=seq[f][n].copy()
  kw={'parent_matrix':world[pn],'parent_matrix_local':b.parent.matrix_local} if pn else {}
  p.matrix_basis=b.convert_local_to_pose(world[n],b.matrix_local,invert=True,**kw)
  p.rotation_mode='QUATERNION';p.scale=(1,1,1)
  if n in previous:p.rotation_quaternion.make_compatible(previous[n])
  previous[n]=p.rotation_quaternion.copy()
  for prop in ['location','rotation_quaternion']:p.keyframe_insert(data_path=prop,frame=f)
 for n in ['root','pelvis','thigh_r','calf_r','foot_r','thigh_l','calf_l','foot_l']:
  legerr=max(legerr,max(abs(world[n][i][j]-seq[f][n][i][j]) for i in range(4) for j in range(4)))
 rows.append({'frame':f,'head_y':world['Head'].translation.y,'old_head_y':seq[f]['Head'].translation.y})
for l in a.layers:
 for st in l.strips:
  for bag in st.channelbags:
   for fc in bag.fcurves:
    for k in fc.keyframe_points:k.interpolation='LINEAR'
for other in list(bpy.data.scenes):
 if other!=s:bpy.data.scenes.remove(other)
s.name='Druid - Ground Hit_Chest backward';s['status']='Backward chest recoil; pending author review';s['review_frames']=[0,34,40,50,65];s['review_continuous_range']=[30,68]
s.camera.location=(3.6,-7,2.7);s.camera.rotation_euler=(Vector((-.1,-.1,.9))-s.camera.location).to_track_quat('-Z','Y').to_euler();s.camera.data.ortho_scale=2.8
s.frame_set(0);bpy.data.orphans_purge(do_recursive=True)
out=W/'druid-ground-chest-backward-low-memory-review.blend';bpy.ops.wm.save_as_mainfile(filepath=str(out),compress=True)
assert legerr<1e-5
assert rows[40]['head_y']>rows[0]['head_y']+.10
assert hashlib.sha256(src.read_bytes()).hexdigest()==sha
report={'file':out.name,'sha256':hashlib.sha256(out.read_bytes()).hexdigest(),'source_sha256':sha,'polygons':len(body.data.polygons),'leg_matrix_max_error':legerr,'head_recoil_m':rows[40]['head_y']-rows[0]['head_y'],'status':'pending author review','samples':rows}
(W/'ground-chest-backward-check.json').write_text(json.dumps(report,indent=2))
print('RESULT', {k:v for k,v in report.items() if k!='samples'})
