"""Goblin only: body heat skin + calibrated source motion, editable review file."""
import bpy,json,math,hashlib
import numpy as np
from pathlib import Path
from mathutils import Matrix,Vector
R=Path(__file__).resolve().parents[4];W=R/'art-work/3d/characters/rafa-durand-goblin';O=R/'art-work/2d/characters/rafa-durand-goblin/repair-review';O.mkdir(parents=True,exist_ok=True)
bpy.ops.wm.open_mainfile(filepath=str(W/'body-heat-trial.blend'),load_ui=False)
s=bpy.context.scene;rig=bpy.data.objects['rafa-durand-goblin fitted rig'];src=bpy.data.objects['rafa-durand-goblin source rig'];body=bpy.data.objects['GOBLIN']
ids=np.array(json.loads(Path(__file__).with_name('goblin-original-components.json').read_text())['indices']['2396'])
# Keep the original face/head rigid; blend only across the neck below the jaw.
for i in ids:
 v=body.data.vertices[int(i)];z=v.co.z
 if z<=1.55:continue
 blend=min(1,(z-1.55)/.06);blend=blend*blend*(3-2*blend)
 old=[(g.group,g.weight) for g in v.groups];head_index=body.vertex_groups['Head'].index
 for gi,w in old:body.vertex_groups[gi].add([int(i)],w*(1-blend),'REPLACE')
 previous=sum(w for gi,w in old if gi==head_index)
 body.vertex_groups['Head'].add([int(i)],previous*(1-blend)+blend,'REPLACE')
visible=[o for o in s.objects if o.type=='MESH' and not o.hide_render]
src.hide_set(False);src.animation_data_create()
for t in list(src.animation_data.nla_tracks):src.animation_data.nla_tracks.remove(t)
a=bpy.data.actions['Death01'];src.animation_data.action=a;src.animation_data.action_slot=a.slots[0]
rest={b.name:b.matrix_local.copy() for b in rig.data.bones};samples=[]
for f in range(73):
 s.frame_set(f);bpy.context.view_layer.update();samples.append({b.name:b.matrix.copy() for b in src.pose.bones})
# Align longitudinal directions in the FIRST SOURCE POSE, retaining target anatomical roll.
# Subsequent source deltas now act on the correct segment directions, not on a straight-legged rest pose.
reference={}
for n,rm in rest.items():
 swing=rm.to_3x3().col[1].rotation_difference(samples[0][n].to_3x3().col[1]);reference[n]=swing@rm.to_quaternion()
rig.animation_data_clear();rig.animation_data_create();action=bpy.data.actions.new('Goblin Defeat - calibrated Death01');action.use_fake_user=True;rig.animation_data.action=action
scale=rig.data.bones['pelvis'].head_local.z/src.data.bones['pelvis'].head_local.z
prev={};report=[]
for f,pose in enumerate(samples):
 s.frame_set(f);rig.location=(0,0,0);world={}
 for pb in rig.pose.bones:
  b=pb.bone;n=b.name
  q=pose[n].to_quaternion()@samples[0][n].to_quaternion().inverted()@reference[n]
  if n.startswith('clavicle_'):
   # Preserve fitted shoulder-girdle roll relative to chest; source clavicle axes differ.
   q=world[b.parent.name].to_quaternion()@rest[b.parent.name].to_quaternion().inverted()@rest[n].to_quaternion()
  if n=='root':head=(pose[n].translation-samples[0][n].translation)*scale
  elif n=='pelvis':head=b.head_local+(pose[n].translation-samples[0][n].translation)*scale
  else:head=world[b.parent.name]@b.parent.matrix_local.inverted()@b.head_local
  m=Matrix.Translation(head)@q.to_matrix().to_4x4();world[n]=m
  kw={'parent_matrix':world[b.parent.name],'parent_matrix_local':b.parent.matrix_local} if b.parent else {}
  pb.matrix_basis=b.convert_local_to_pose(m,b.matrix_local,invert=True,**kw);pb.rotation_mode='QUATERNION';pb.scale=(1,1,1)
  if n not in ['root','pelvis']:pb.location=(0,0,0)
  if n in prev:pb.rotation_quaternion.make_compatible(prev[n])
  prev[n]=pb.rotation_quaternion.copy()
  for prop in ['location','rotation_quaternion']:pb.keyframe_insert(data_path=prop,frame=f)
 bpy.context.view_layer.update();dg=bpy.context.evaluated_depsgraph_get();ev=body.evaluated_get(dg);v=np.empty(len(ev.data.vertices)*3,dtype=np.float32);ev.data.vertices.foreach_get('co',v);v=v.reshape(-1,3);m=np.array(ev.matrix_world);v=v@m[:3,:3].T+m[:3,3]
 low=float(v[ids,2].min());rig.location.z=-low;rig.keyframe_insert(data_path='location',frame=f)
 report.append({'frame':f,'body_ground_correction_m':-low})
for l in action.layers:
 for st in l.strips:
  for bag in st.channelbags:
   for c in bag.fcurves:
    for k in c.keyframe_points:k.interpolation='LINEAR'
src.hide_set(True);s.frame_start=0;s.frame_end=96;s.render.fps=30;s.render.fps_base=1;s.frame_set(0)
s.timeline_markers.clear()
for name,f in [('Start - source motion',0),('Fall',18),('Impact',30),('Stay down',72)]:s.timeline_markers.new(name,frame=f)
# Neutral QA ground: a contact reference only, not a game asset or substitute art.
bpy.ops.mesh.primitive_plane_add(size=200,location=(0,0,-.003));ground=bpy.context.object;ground.name='QA Ground - contact reference only';ground['purpose']='Review floor only; exclude from game exports'
mat=bpy.data.materials.new('QA neutral ground');mat.diffuse_color=(.16,.16,.16,1);mat.use_nodes=True;mat.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value=(.16,.16,.16,1);ground.data.materials.append(mat)
s.render.resolution_x=640;s.render.resolution_y=640;s.render.resolution_percentage=100;s.cycles.samples=12;s.cycles.use_denoising=True
s['status']='Goblin structure repair, pending multi-angle inspection';s['source_action']='Quaternius UAL1 Death01 (CC0), full 0-72 frames'
s.camera.location=(3,-6,3);s.camera.rotation_euler=(Vector((0,.4,.75))-s.camera.location).to_track_quat('-Z','Y').to_euler();s.camera.data.ortho_scale=3.1
bpy.ops.wm.save_as_mainfile(filepath=str(W/'goblin-defeat-repaired.blend'),compress=True)
(W/'repair-report.json').write_text(json.dumps({'method':'source first-pose direction calibration retaining fitted rest roll, then full source deltas','source':'Quaternius UAL1 Death01','source_frames':[0,72],'review_frames':[0,96],'fps':30,'body_weight_source':'body-heat-trial.blend','ground_correction':report,'status':'pending multi-angle review'},indent=2))
for view,loc in {'front45':(-4,-4,2.4),'left':(-6,.4,1.2)}.items():
 s.camera.location=loc;s.camera.rotation_euler=(Vector((0,.4,.75))-s.camera.location).to_track_quat('-Z','Y').to_euler()
 for f in [0,18,30,36,72]:
  s.frame_set(f);s.render.filepath=str(O/f'{view}-{f:03}.png');bpy.ops.render.render(write_still=True)
print('GOBLIN REPAIR RENDERED',flush=True)
