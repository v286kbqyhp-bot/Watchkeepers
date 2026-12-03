"""Retarget the selected CC0 Death01 using the elf's existing calibrated rig."""
import bpy,json,hashlib
import numpy as np
from pathlib import Path
from mathutils import Matrix,Vector
W=Path(__file__).resolve().parent;R=W.parents[3]
bpy.ops.wm.open_mainfile(filepath=str(W/'elf-wavy-bob-review.blend'),load_ui=False)
s=bpy.context.scene;s.name='Elf - Defeat review'
for sc in list(bpy.data.scenes):
 if sc!=s:bpy.data.scenes.remove(sc)
rig=bpy.data.objects['Elf Quaternius fitted rig'];src=bpy.data.objects['Quaternius original motion']
meshes=[o for o in s.objects if o.type=='MESH' and not o.hide_render and o.get('source_asset')]
for o in s.objects:
 if o.type=='MESH' and o not in meshes:o.hide_render=True;o.hide_set(True)
src.hide_set(False);src.animation_data_create()
for t in list(src.animation_data.nla_tracks):src.animation_data.nla_tracks.remove(t)
a=bpy.data.actions.get('Death01')
assert a,'Missing selected source Death01'
src.animation_data.action=a;src.animation_data.action_slot=a.slots[0]
rest={b.name:b.matrix_local.copy() for b in src.data.bones};samples=[]
for f in range(73):
 s.frame_set(f);bpy.context.view_layer.update();samples.append({b.name:b.matrix.copy() for b in src.pose.bones})
rig.animation_data_clear();rig.animation_data_create();a=bpy.data.actions.new('Elf Defeat - Quaternius Death01 fitted');a.use_fake_user=True;rig.animation_data.action=a
arm_names={n for n in rest if n.startswith(('upperarm','lowerarm','hand','index','middle','ring','pinky','thumb'))};ratio=rig.data.bones['pelvis'].head_local.z/src.data.bones['pelvis'].head_local.z
prev={};reports=[]
for f,pose in enumerate(samples):
 s.frame_set(f);rig.location=(0,0,0);world={}
 for pb in rig.pose.bones:
  b=pb.bone;n=b.name;q=pose[n].to_quaternion()
  if n not in arm_names:q=q@rest[n].to_quaternion().inverted()@b.matrix_local.to_quaternion()
  if n=='root':head=pose[n].translation.copy()
  elif n=='pelvis':head=b.head_local+(pose[n].translation-rest[n].translation)*ratio
  else:head=world[b.parent.name]@b.parent.matrix_local.inverted()@b.head_local
  M=Matrix.Translation(head)@q.to_matrix().to_4x4();world[n]=M
  kw={'parent_matrix':world[b.parent.name],'parent_matrix_local':b.parent.matrix_local} if b.parent else {}
  pb.matrix_basis=b.convert_local_to_pose(M,b.matrix_local,invert=True,**kw);pb.rotation_mode='QUATERNION';pb.scale=(1,1,1)
  if n not in ['root','pelvis']:pb.location=(0,0,0)
  if n in prev:pb.rotation_quaternion.make_compatible(prev[n])
  prev[n]=pb.rotation_quaternion.copy()
  for prop in ['location','rotation_quaternion']:pb.keyframe_insert(data_path=prop,frame=f)
 bpy.context.view_layer.update();dg=bpy.context.evaluated_depsgraph_get();lows={}
 for o in meshes:
  ev=o.evaluated_get(dg);v=np.empty(len(ev.data.vertices)*3);ev.data.vertices.foreach_get('co',v);v=v.reshape(-1,3);m=np.array(ev.matrix_world);lows[o.name]=float((v@m[2,:3]+m[2,3]).min())
 # Keep actual surface support, without pinning feet after the character falls.
 rig.location.z=-min(lows.values());rig.keyframe_insert(data_path='location',frame=f);reports.append({'frame':f,'correction':rig.location.z,'lowest_mesh':min(lows,key=lows.get)})
for l in a.layers:
 for st in l.strips:
  for bag in st.channelbags:
   for c in bag.fcurves:
    for k in c.keyframe_points:k.interpolation='LINEAR'
src.hide_set(True);src.hide_render=True
bpy.ops.mesh.primitive_plane_add(size=200,location=(0,0,-.002));floor=bpy.context.object;floor.name='QA Ground - contact reference only';floor['purpose']='Contact inspection, not game asset'
mat=bpy.data.materials.new('QA neutral ground');mat.diffuse_color=(.15,.16,.17,1);floor.data.materials.append(mat)
s.frame_start=0;s.frame_end=96;s.render.fps=30;s.render.fps_base=1;s.sync_mode='FRAME_DROP';s.timeline_markers.clear()
for name,f in [('Death01 starts',0),('Fall impact',30),('Stay down',72)]:s.timeline_markers.new(name,frame=f)
s.camera.location=(-3,-6,2.6);s.camera.rotation_euler=(Vector((0,.3,.72))-s.camera.location).to_track_quat('-Z','Y').to_euler();s.camera.data.ortho_scale=2.65
s.render.engine='CYCLES';s.cycles.samples=8;s.cycles.use_denoising=True;s.render.resolution_x=s.render.resolution_y=480;s.render.resolution_percentage=100
# Preserve optional missing source maps as their existing scalar defaults.
missing=[]
for o in meshes:
 for mat in o.data.materials:
  if not mat.node_tree:continue
  for nd in mat.node_tree.nodes:
   if nd.type=='TEX_IMAGE' and nd.image and not nd.image.packed_file and nd.image.filepath and not Path(bpy.path.abspath(nd.image.filepath)).is_file():
    missing.append(nd.image.filepath)
    for output in nd.outputs:
     for link in list(output.links):mat.node_tree.links.remove(link)
s.frame_set(0);s['source_action']='Quaternius UAL1 Death01 (CC0)';s['status']='Elf defeat contact and cloth repair draft'
bpy.ops.wm.save_as_mainfile(filepath=str(W/'elf-defeat-body-review.blend'),compress=True)
(W/'defeat-body-report.json').write_text(json.dumps({'method':'same absolute arm / rest-corrected body retarget as elf hit and cast; existing weights unchanged','ground':reports,'missing_optional_maps':missing},indent=2))
print('ELF BODY SAVED',flush=True)
