"""Extract the existing Quaternius Idle_Loop retarget without changing elf binding."""
import bpy,json,hashlib
import numpy as np
from pathlib import Path
from mathutils import Vector
W=Path(__file__).resolve().parent;BASE=W/'elf-hit-review.blend'
bpy.ops.wm.open_mainfile(filepath=str(BASE),load_ui=False);s=bpy.context.scene;s.name='Elf - Idle review';rig=bpy.data.objects['Elf Quaternius fitted rig'];a=bpy.data.actions['Elf Idle_Loop'];rig.animation_data.action=a;rig.animation_data.action_slot=a.slots[0]
for track in list(rig.animation_data.nla_tracks):rig.animation_data.nla_tracks.remove(track)
a.name='Elf Idle - Quaternius breathing loop';a.use_fake_user=True
start,end=map(round,a.frame_range);assert (start,end)==(0,75),(start,end)
s.frame_start=start;s.frame_end=end-1;s.render.fps=30;s.render.fps_base=1;s.sync_mode='FRAME_DROP'
meshes=[o for o in s.objects if o.type=='MESH' and not o.hide_render and o.get('source_asset')]
for o in s.objects:
 if o.type=='MESH' and o not in meshes:o.hide_render=True;o.hide_set(True)
s.timeline_markers.clear();s.timeline_markers.new('Idle loop starts',frame=0);s.timeline_markers.new('Same pose as frame 0 - seam reference',frame=75)
# Correct the tiny source endpoint mismatch over the last 15 frames.
# Cubic correction is zero with zero slope at 60, and matches both pose and
# the first discrete step at 74/75. No new idle performance or bone scaling.
seam_corrections=[]
for layer in a.layers:
 for strip in layer.strips:
  for bag in strip.channelbags:
   for curve in bag.fcurves:
    v0=curve.evaluate(0);v1=curve.evaluate(1);vend=curve.evaluate(75);vprev=curve.evaluate(74)
    de=v0-vend;dp=v0-(v1-v0)-vprev;t=14/15
    aa=(dp-de*t*t)/(t*t*t-t*t);bb=de-aa
    for k in curve.keyframe_points:
     if k.co.x>60:
      u=(k.co.x-60)/15;k.co.y+=aa*u*u*u+bb*u*u
    curve.update();seam_corrections.append(abs(de))
# Play 0..74, avoiding a duplicate endpoint pause.
for layer in a.layers:
 for strip in layer.strips:
  for bag in strip.channelbags:
   for curve in bag.fcurves:
    if not any(m.type=='CYCLES' for m in curve.modifiers):curve.modifiers.new('CYCLES')
maxlen=0.;maxscale=0.;frames=[];coords={};edge_metrics={}
for f in range(76):
 s.frame_set(f);bpy.context.view_layer.update();dg=bpy.context.evaluated_depsgraph_get();rec={'frame':f,'feet_min_z':None};coords[f]={}
 for pb in rig.pose.bones:maxlen=max(maxlen,abs((pb.tail-pb.head).length-pb.bone.length));maxscale=max(maxscale,max(abs(x-1) for x in pb.scale))
 for o in meshes:
  ev=o.evaluated_get(dg);v=np.array([v.co[:] for v in ev.data.vertices]);assert np.isfinite(v).all();m=np.array(ev.matrix_world);world=v@m[:3,:3].T+m[:3,3];coords[f][o.name]=world
  if o.name=='Boat':rec['feet_min_z']=float(world[:,2].min())
  if f==0:
   raw=np.array([v.co[:] for v in o.data.vertices]);e=np.array([tuple(e.vertices) for e in o.data.edges]);edge_metrics[o.name]={'edges':e,'rest':np.linalg.norm(raw[e[:,0]]-raw[e[:,1]],axis=1),'max_extension':0.}
  em=edge_metrics[o.name];e=em['edges'];em['max_extension']=max(em['max_extension'],float(np.max(np.linalg.norm(v[e[:,0]]-v[e[:,1]],axis=1)-em['rest'])))
 frames.append(rec)
seam={n:float(np.max(np.linalg.norm(coords[75][n]-coords[0][n],axis=1))) for n in coords[0]}
seam_steps={n:{'last_to_first_m':float(np.max(np.linalg.norm(coords[0][n]-coords[74][n],axis=1))),'first_step_m':float(np.max(np.linalg.norm(coords[1][n]-coords[0][n],axis=1))),'max_step_m':max(float(np.max(np.linalg.norm(coords[f][n]-coords[f-1][n],axis=1))) for f in range(1,76))} for n in coords[0]}
assert max(seam.values())<1e-4,seam
assert maxlen<1e-5 and maxscale<1e-6
bpy.ops.mesh.primitive_plane_add(size=200,location=(0,0,-.002));floor=bpy.context.object;floor.name='QA Ground - contact reference only';floor['purpose']='Inspection only; not game asset';mat=bpy.data.materials.new('QA neutral ground');mat.diffuse_color=(.15,.16,.17,1);floor.data.materials.append(mat)
s.camera.location=(-3,-6,2.2);s.camera.rotation_euler=(Vector((0,0,.85))-s.camera.location).to_track_quat('-Z','Y').to_euler();s.camera.data.ortho_scale=2.05;s.render.resolution_x=s.render.resolution_y=480;s.cycles.samples=8;s.render.resolution_percentage=100
for o in bpy.context.selected_objects:o.select_set(False)
rig.hide_set(False);rig.select_set(True);bpy.context.view_layer.objects.active=rig
for screen in bpy.data.screens:
 for area in screen.areas:
  if area.type=='VIEW_3D':
   sp=area.spaces.active;sp.shading.type='MATERIAL';sp.shading.use_scene_lights=False;sp.shading.use_scene_world=False;sp.overlay.show_overlays=False;sp.region_3d.view_perspective='CAMERA';sp.region_3d.view_camera_zoom=12
s.frame_set(0);s['status']='Idle review; existing mesh and binding unchanged; awaiting author approval';s['source']='Quaternius UAL1 Idle_Loop, CC0; existing elf retarget'
bpy.ops.wm.save_as_mainfile(filepath=str(W/'elf-idle-review.blend'),compress=True)
report={'source_file':BASE.name,'source_sha256':hashlib.sha256(BASE.read_bytes()).hexdigest(),'sha256':hashlib.sha256((W/'elf-idle-review.blend').read_bytes()).hexdigest(),'action':a.name,'fps':30,'playback_frames':[0,74],'seam_reference_frame':75,'duration_seconds':2.5,'seam_correction':'last 15 frames cubic position and discrete-velocity match; original source retained','mesh_weights_and_geometry':'unchanged; existing action extracted','bone_length_error_m':maxlen,'bone_scale_error':maxscale,'seam_vertex_error_m':seam,'seam_steps':seam_steps,'edge_extension_m':{n:e['max_extension'] for n,e in edge_metrics.items()},'frames':frames,'status':'technical checks only; pending multi-angle visual inspection'}
(W/'idle-validation.json').write_text(json.dumps(report,indent=2));print(json.dumps({k:v for k,v in report.items() if k!='frames'}),flush=True)
