"""Approved floating-weapon gestures on the current planted standing baseline."""
import bpy,json,hashlib
from pathlib import Path
from mathutils import Matrix,Vector
W=Path(__file__).resolve().parent;BASE=W/'druid-ground-idle-heel-planted-review.blend';CAST=W/'druid-floating-attacks-review.blend'
# Sample exact approved arm rotations and the placement correction before
# opening the standing file, so no source geometry is modified or blended.
bpy.ops.wm.open_mainfile(filepath=str(CAST),load_ui=False)
s=bpy.data.scenes['01 Druid - Floating staff'];bpy.context.window.scene=s
r=bpy.data.objects['Druid shared casting rig'];names=['upperarm_r','lowerarm_r','hand_r'];src_rest={n:r.data.bones[n].matrix_local.copy() for n in names};samples=[]
for f in range(181):
 s.frame_set(f);samples.append({n:r.pose.bones[n].matrix.copy() for n in names})
s.frame_set(0);source_hand=r.matrix_world@r.pose.bones['hand_r'].head
bpy.ops.wm.open_mainfile(filepath=str(BASE),load_ui=False);s=bpy.context.scene;s.frame_set(0)
body=bpy.data.objects[s['body']];r=bpy.data.objects[s['rig']];pose={p.name:p.matrix.copy() for p in r.pose.bones};local={p.name:p.matrix_basis.copy() for p in r.pose.bones};rest={b.name:b.matrix_local.copy() for b in r.data.bones}
offset=r.matrix_world@r.pose.bones['hand_r'].head-source_hand
r.animation_data_clear();r.animation_data_create();a=bpy.data.actions.new('Druid Ground - approved common casting gesture');a.use_fake_user=True;r.animation_data.action=a;prev={}
for f in range(181):
 s.frame_set(f)
 for p in r.pose.bones:p.matrix_basis=local[p.name]
 world={n:M.copy() for n,M in pose.items()}
 for n in names:
  b=r.data.bones[n];p=r.pose.bones[n];pn=b.parent.name
  q=samples[f][n].to_quaternion()@src_rest[n].to_quaternion().inverted()@pose[n].to_quaternion()
  h=world[pn]@rest[pn].inverted()@b.head_local;world[n]=Matrix.Translation(h)@q.to_matrix().to_4x4()
  p.matrix_basis=b.convert_local_to_pose(world[n],b.matrix_local,invert=True,parent_matrix=world[pn],parent_matrix_local=rest[pn])
 for p in r.pose.bones:
  p.rotation_mode='QUATERNION';p.scale=(1,1,1)
  if p.name in prev:p.rotation_quaternion.make_compatible(prev[p.name])
  prev[p.name]=p.rotation_quaternion.copy()
  for prop in ['location','rotation_quaternion']:p.keyframe_insert(data_path=prop,frame=f)
for l in a.layers:
 for st in l.strips:
  for bag in st.channelbags:
   for c in bag.fcurves:
    for k in c.keyframe_points:k.interpolation='LINEAR'
    c.modifiers.new('CYCLES')
data=json.loads((W/'selected-weapon-motion.json').read_text());scenes=[]
for i,kind in enumerate(['staff','sword','bow']):
 sc=s if i==0 else s.copy()
 if i:
  # Copying the first scene also copies its weapon links; remove those links.
  for obj in list(sc.objects):
   if obj.get('ground_attack_prop'):sc.collection.objects.unlink(obj)
  camera=sc.camera.copy();camera.data=sc.camera.data.copy();sc.collection.objects.unlink(sc.camera);sc.collection.objects.link(camera);sc.camera=camera
 sc.name=f'{i+1:02} Druid - Ground {kind}';sc.use_fake_user=True;bpy.context.window.scene=sc
 requested=data[kind]['objects']
 with bpy.data.libraries.load(str(CAST),link=False) as (lib,dst):dst.objects=requested
 objs=list(dst.objects);assert all(objs)
 placement=bpy.data.objects.new('Ground '+kind+' - approved weapon height offset',None);sc.collection.objects.link(placement);placement.location=offset;placement['ground_attack_prop']=True
 for ob in objs:
  sc.collection.objects.link(ob);ob['ground_attack_prop']=True
  if ob.parent not in objs:
   ob.parent=placement;ob.matrix_parent_inverse=Matrix.Identity(4)
 sc.frame_start=0;sc.frame_end=179;sc.render.fps=30;sc.sync_mode='FRAME_DROP';sc.timeline_markers.clear()
 for label,f in [('Ready',0),('Reach',15),('Hold',32),('Release',95),('Recover',111),('Ready',140)]:sc.timeline_markers.new(label,frame=f)
 sc.camera.location=(3.6,-7,2.4);sc.camera.rotation_euler=(Vector((-.1,-.4,.9))-sc.camera.location).to_track_quat('-Z','Y').to_euler();sc.camera.data.ortho_scale=3.05
 sc['review_center']=(-.1,-.4,.9);sc['review_scale']=3.05;sc['review_frames']=[0,15,31,65,95,100,111,125,179];sc['review_continuous_range']=[15,140];sc['status']='Ground stance plus approved upper-body / weapon motion; pending review';sc.frame_set(0);scenes.append(sc)
bpy.context.window.scene=scenes[0]
out=W/'druid-ground-attacks-review.blend';bpy.ops.wm.save_as_mainfile(filepath=str(out),compress=True)
(W/'ground-attacks-build.json').write_text(json.dumps({'file':out.name,'sha256':hashlib.sha256(out.read_bytes()).hexdigest(),'base_sha256':hashlib.sha256(BASE.read_bytes()).hexdigest(),'approved_attack_sha256':hashlib.sha256(CAST.read_bytes()).hexdigest(),'weapon_offset_m':list(offset),'scenes':[sc.name for sc in scenes],'status':'pending checks and author review'},indent=2))
