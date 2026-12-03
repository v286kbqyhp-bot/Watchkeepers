"""User-approved rigid hovering: retain original sculpt pose, separate travel and bob."""
import bpy,json,math,hashlib
import numpy as np
from pathlib import Path
from mathutils import Vector,Matrix
W=Path(__file__).resolve().parent;BASE=W/'binding-intake.blend'
bpy.ops.wm.open_mainfile(filepath=str(BASE),load_ui=False);s=bpy.context.scene;s.name='01 Druid - Hover idle';body=bpy.data.objects['Mesh_0'];body.animation_data_clear();assert not body.modifiers,'Intake should have no deformation modifiers'
raw=np.empty(len(body.data.vertices)*3,dtype=np.float32);body.data.vertices.foreach_get('co',raw);rawhash=hashlib.sha256(raw.tobytes()).hexdigest()
root=bpy.data.objects.new('Druid placement - height and travel',None);s.collection.objects.link(root);root.location=(0,0,.18)
bob=bpy.data.objects.new('Druid hover - shared loop',None);s.collection.objects.link(bob);bob.parent=root
body.parent=bob;body.matrix_parent_inverse=Matrix.Identity(4);body.matrix_basis=Matrix.Identity(4)
for f in range(91):
 bob.location=(0,0,.025*math.sin(2*math.pi*f/90));bob.keyframe_insert(data_path='location',frame=f)
a=bob.animation_data.action;a.name='Druid Hover - shared idle and movement';a.use_fake_user=True;a['period_seconds']=3.;a['amplitude_m']=.025
for layer in a.layers:
 for strip in layer.strips:
  for bag in strip.channelbags:
   for c in bag.fcurves:
    for k in c.keyframe_points:k.interpolation='LINEAR'
    c.modifiers.new('CYCLES')
bpy.ops.mesh.primitive_plane_add(size=200,location=(0,0,0));floor=bpy.context.object;floor.name='QA Ground - height reference only';floor['purpose']='Inspection floor, not game asset';mat=bpy.data.materials.new('QA neutral ground');mat.diffuse_color=(.15,.16,.17,1);floor.data.materials.append(mat)
s.frame_start=0;s.frame_end=89;s.render.fps=30;s.render.fps_base=1;s.sync_mode='FRAME_DROP';s.timeline_markers.clear();s.timeline_markers.new('Hover - 3 second loop',frame=0)
s.camera.location=(2.8,-7,2.8);s.camera.rotation_euler=(Vector((0,0,1.07))-s.camera.location).to_track_quat('-Z','Y').to_euler();s.camera.data.ortho_scale=3.2
s.render.engine='CYCLES';s.cycles.samples=6;s.cycles.use_denoising=True;s.render.resolution_x=s.render.resolution_y=640;s.render.resolution_percentage=100
move=s.copy();move.name='02 Druid - Hover idle and move';move.use_fake_user=True;s.use_fake_user=True
# Independent objects, shared original mesh and shared bob Action.
# Scene.copy shares the scene collection's objects. Unlink only from the new scene root.
for ob in [body,bob,root]:
 if ob.name in move.collection.objects:move.collection.objects.unlink(ob)
assert body.name not in move.objects,'Expected intake objects in scene root collection'
mr=root.copy();mr.name='Druid movement controller';move.collection.objects.link(mr)
mb=bob.copy();mb.name='Druid hover - moving instance';move.collection.objects.link(mb);mb.parent=mr
mm=body.copy();mm.name='SYLVERAETH original pose - moving';move.collection.objects.link(mm);mm.parent=mb
assert mm.data==body.data and mb.animation_data.action==bob.animation_data.action
for f,x in [(0,-.65),(90,-.65),(180,.65),(270,.65),(360,-.65)]:
 mr.location=(x,0,.18);mr.keyframe_insert(data_path='location',frame=f)
travel=mr.animation_data.action;travel.name='Preview travel - idle move idle return'
for layer in travel.layers:
 for strip in layer.strips:
  for bag in strip.channelbags:
   for c in bag.fcurves:
    for k in c.keyframe_points:k.interpolation='BEZIER';k.handle_left_type='AUTO_CLAMPED';k.handle_right_type='AUTO_CLAMPED'
    c.modifiers.new('CYCLES')
move.frame_start=0;move.frame_end=359;move.timeline_markers.clear()
for name,f in [('Hover idle',0),('Move - same hover phase',90),('Hover idle',180),('Return - preview only',270)]:move.timeline_markers.new(name,frame=f)
# Verify every frame uses pure translation; original mesh receives no deformation.
records=[]
for sc,ob,hover,controller,span in [(s,body,bob,root,90),(move,mm,mb,mr,360)]:
 bpy.context.window.scene=sc
 for f in range(span+1):
  sc.frame_set(f);bpy.context.view_layer.update();m=ob.matrix_world
  assert np.max(np.abs(np.array(m)[:3,:3]-np.eye(3)))<1e-7
  assert abs(hover.location.z-.025*math.sin(2*math.pi*f/90))<1e-7
  assert not ob.modifiers and ob.data==body.data
  records.append({'scene':sc.name,'frame':f,'position':list(m.translation),'mesh_lowest_z':float(raw.reshape(-1,3)[:,2].min()+m.translation.z)})
 for f in [0,22,67,span]:
  sc.frame_set(f);bpy.context.view_layer.update();ev=ob.evaluated_get(bpy.context.evaluated_depsgraph_get());v=np.empty(len(ev.data.vertices)*3,dtype=np.float32);ev.data.vertices.foreach_get('co',v);assert np.array_equal(v,raw),'Original pose changed'
for sc in [s,move]:sc.frame_set(0);sc['status']='Original sculpt pose; rigid hover and shared moving loop; pending author review'
bpy.context.window.scene=move
for o in bpy.context.selected_objects:o.select_set(False)
mr.select_set(True);bpy.context.view_layer.objects.active=mr
for screen in bpy.data.screens:
 for area in screen.areas:
  if area.type=='VIEW_3D':
   sp=area.spaces.active;sp.shading.type='MATERIAL';sp.shading.use_scene_lights=False;sp.shading.use_scene_world=False;sp.overlay.show_overlays=False;sp.region_3d.view_perspective='CAMERA';sp.region_3d.view_camera_zoom=12
bpy.ops.wm.save_as_mainfile(filepath=str(W/'druid-hover-review.blend'),compress=True)
report={'file':'druid-hover-review.blend','sha256':hashlib.sha256((W/'druid-hover-review.blend').read_bytes()).hexdigest(),'base':BASE.name,'base_sha256':hashlib.sha256(BASE.read_bytes()).hexdigest(),'original_vertex_count':len(body.data.vertices),'original_geometry_sha256':rawhash,'geometry_change':0,'rotation_scale_change':0,'hover_action_shared':True,'hover_period_seconds':3,'hover_amplitude_m':.025,'placement_height_m':.18,'move_preview_distance_m':1.3,'move_preview_duration_seconds':12,'source_pose_preserved':True,'records':records,'status':'technical checks complete; visual review pending'}
(W/'hover-validation.json').write_text(json.dumps(report,indent=2));print('DRUID HOVER SAVED',report['sha256'],flush=True)
