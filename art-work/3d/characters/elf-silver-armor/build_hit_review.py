"""Reuse Quaternius UAL1 authored hits; preserve approved elf geometry and weights."""
import bpy,json,hashlib,math
from pathlib import Path
from mathutils import Matrix,Vector
import numpy as np
O=Path(__file__).resolve().parent; ROOT=O.parents[3]
OUT=ROOT/'art-work/2d/characters/elf-silver-armor/hit-review';OUT.mkdir(parents=True,exist_ok=True)
BASE=O/'elf-wavy-bob-review.blend'
bpy.ops.wm.open_mainfile(filepath=str(BASE),load_ui=False)
s=bpy.context.scene;s.name='Elf - chest and head hit review'
for sc in list(bpy.data.scenes):
 if sc!=s:bpy.data.scenes.remove(sc)
tgt=bpy.data.objects['Elf Quaternius fitted rig'];src=bpy.data.objects['Quaternius original motion']
meshes=[o for o in s.objects if o.type=='MESH' and not o.hide_render and o.get('source_asset')]
def signature(o):
 h=hashlib.sha256()
 for v in o.data.vertices:
  h.update(np.asarray(v.co,dtype=np.float32).tobytes())
  for g in v.groups:h.update(f'{g.group}:{g.weight:.9g};'.encode())
 return h.hexdigest()
sigs={o.name:signature(o) for o in meshes}
for o in s.objects:
 if o.type=='MESH' and o not in meshes:o.hide_render=True;o.hide_set(True)
src.hide_set(False)
for t in list(src.animation_data.nla_tracks):src.animation_data.nla_tracks.remove(t)
rest={b.name:b.matrix_local.copy() for b in src.data.bones}
cache={}
for name in ['Idle_Loop','Hit_Chest','Hit_Head']:
 a=bpy.data.actions[name];src.animation_data.action=a;src.animation_data.action_slot=a.slots[0]
 seq=[]
 for f in range(round(a.frame_range[1])+1):
  s.frame_set(f);bpy.context.view_layer.update();seq.append({b.name:b.matrix.copy() for b in src.pose.bones})
 cache[name]=seq
arm_names={n for n in rest if n.startswith(('upperarm','lowerarm','hand','index','middle','ring','pinky','thumb'))}
height_ratio=tgt.data.bones['pelvis'].head_local.z/src.data.bones['pelvis'].head_local.z

def blend(a,b,t):
 u=t*t*(3-2*t)
 return {n:Matrix.Translation(a[n].translation.lerp(b[n].translation,u))@a[n].to_quaternion().slerp(b[n].to_quaternion(),u).to_matrix().to_4x4() for n in a}

def bake(name,seq):
 tgt.animation_data_clear();tgt.location=(0,0,0)
 for pb in tgt.pose.bones:pb.matrix_basis=Matrix.Identity(4)
 a=bpy.data.actions.new(name);a.use_fake_user=True;a.asset_mark();tgt.animation_data_create();tgt.animation_data.action=a
 prev={}
 for f,pose in enumerate(seq):
  s.frame_set(f);world={};tgt.location=(0,0,0)
  for pb in tgt.pose.bones:
   b=pb.bone;n=b.name;q=pose[n].to_quaternion()
   if n not in arm_names:q=q@rest[n].to_quaternion().inverted()@b.matrix_local.to_quaternion()
   if n=='root':head=pose[n].translation.copy()
   elif n=='pelvis':head=b.head_local+(pose[n].translation-rest[n].translation)*height_ratio
   else:head=world[b.parent.name]@b.parent.matrix_local.inverted()@b.head_local
   M=Matrix.Translation(head)@q.to_matrix().to_4x4();world[n]=M
   kw={'parent_matrix':world[b.parent.name],'parent_matrix_local':b.parent.matrix_local} if b.parent else {}
   pb.matrix_basis=b.convert_local_to_pose(M,b.matrix_local,invert=True,**kw)
   pb.rotation_mode='QUATERNION';pb.scale=(1,1,1)
   if n not in ['root','pelvis']:pb.location=(0,0,0)
   if n in prev:pb.rotation_quaternion.make_compatible(prev[n])
   prev[n]=pb.rotation_quaternion.copy()
   for prop in ['rotation_quaternion','location']:pb.keyframe_insert(data_path=prop,frame=f)
  bpy.context.view_layer.update()
  boots=bpy.data.objects['Boat'].evaluated_get(bpy.context.evaluated_depsgraph_get())
  tgt.location.z=-min((boots.matrix_world@v.co).z for v in boots.data.vertices)
  tgt.keyframe_insert(data_path='location',frame=f)
 for layer in a.layers:
  for strip in layer.strips:
   for bag in strip.channelbags:
    for curve in bag.fcurves:
     for k in curve.keyframe_points:k.interpolation='LINEAR'
 a['source']='Quaternius Universal Animation Library 1 Standard, CC0';a['fps']=30
 return a
standalone={}
for name in ['Hit_Chest','Hit_Head','Idle_Loop']:standalone[name]=bake('Elf '+name,cache[name])
timeline=[];segments=[]
def add(label,seq):
 start=len(timeline);timeline.extend(seq);segments.append({'label':label,'start':start,'end':len(timeline)-1})
add('Idle',cache['Idle_Loop'][:30])
add('Blend to chest start',[blend(timeline[-1],cache['Hit_Chest'][0],i/6) for i in range(1,7)])
add('CHEST HIT - original 0.33s',cache['Hit_Chest'])
add('Recover chest',[blend(timeline[-1],cache['Idle_Loop'][0],i/12) for i in range(1,13)])
add('Idle',cache['Idle_Loop'][:45])
add('Blend to head start',[blend(timeline[-1],cache['Hit_Head'][0],i/6) for i in range(1,7)])
add('HEAD HIT - original 0.43s',cache['Hit_Head'])
add('Recover head',[blend(timeline[-1],cache['Idle_Loop'][0],i/12) for i in range(1,13)])
add('Idle',cache['Idle_Loop'][:30])
add('Loop recovery',[blend(timeline[-1],timeline[0],i/8) for i in range(1,9)])
a=bake('Elf Hit Review - Chest then Head',timeline)
s.render.fps=30;s.render.fps_base=1;s.frame_start=0;s.frame_end=len(timeline)-2;s.sync_mode='FRAME_DROP'
s.timeline_markers.clear()
for seg in segments:s.timeline_markers.new(seg['label'],frame=seg['start'])
src.hide_set(True);src.hide_render=True
s.camera.location=(-3,-6,2.1);s.camera.rotation_euler=(Vector((0,0,.9))-s.camera.location).to_track_quat('-Z','Y').to_euler();s.camera.data.ortho_scale=2.15
s.render.engine='CYCLES';s.cycles.samples=8;s.cycles.use_denoising=True;s.render.resolution_x=480;s.render.resolution_y=480;s.render.resolution_percentage=100
s['status']='Review draft. Existing mesh/weights preserved; authored hits with adapted idle transitions.'
# Check actual per-frame bone lengths, scales, foot support and mesh edge stretch.
baselines={}
for o in meshes:
 v=np.array([tuple(v.co) for v in o.data.vertices]);e=np.array([tuple(e.vertices) for e in o.data.edges]);baselines[o.name]=(e,np.linalg.norm(v[e[:,0]]-v[e[:,1]],axis=1))
metrics={o.name:{'max_edge_extension_m':0.,'max_edge_ratio_p99':0.} for o in meshes}
maxscale=0.;maxlen=0.;maxground=0.;poses=[]
for f in range(len(timeline)):
 s.frame_set(f);dg=bpy.context.evaluated_depsgraph_get();dg.update()
 poses.append({b.name:(tgt.matrix_world@b.matrix).copy() for b in tgt.pose.bones})
 for b in tgt.pose.bones:
  maxscale=max(maxscale,max(abs(x-1) for x in b.scale));maxlen=max(maxlen,abs((b.tail-b.head).length-b.bone.length))
 for o in meshes:
  ev=o.evaluated_get(dg);v=np.array([tuple(v.co) for v in ev.data.vertices]);e,base=baselines[o.name];length=np.linalg.norm(v[e[:,0]]-v[e[:,1]],axis=1);mask=base>1e-5
  m=metrics[o.name];m['max_edge_extension_m']=max(m['max_edge_extension_m'],float(np.max(length-base)));m['max_edge_ratio_p99']=max(m['max_edge_ratio_p99'],float(np.percentile(length[mask]/base[mask],99)))
  if o.name=='Boat':maxground=max(maxground,abs(min((ev.matrix_world@v.co).z for v in ev.data.vertices)))
assert maxscale<1e-6 and maxlen<1e-5,(maxscale,maxlen)
assert all(signature(o)==sigs[o.name] for o in meshes)
seam=max(abs(poses[0][n][i][j]-poses[-1][n][i][j]) for n in poses[0] for i in range(4) for j in range(4))
report={'base':BASE.name,'base_sha256':hashlib.sha256(BASE.read_bytes()).hexdigest(),'mesh_weight_hashes':sigs,'mesh_weights_unchanged':True,'bone_scale_error':maxscale,'bone_length_error_m':maxlen,'ground_error_m':maxground,'loop_matrix_seam':seam,'fps':30,'playback_range':[s.frame_start,s.frame_end],'segments':segments,'mesh_deformation':metrics,'status':'pending visual review','idle_priority':'low; source loop retained as standalone action'}
for o in list(bpy.data.objects):
 if o.name not in s.objects:bpy.data.objects.remove(o,do_unlink=True)
for img in bpy.data.images:
 if img.source=='FILE' and not img.packed_file and Path(bpy.path.abspath(img.filepath)).is_file():img.pack()
for screen in bpy.data.screens:
 for area in screen.areas:
  if area.type=='VIEW_3D':
   sp=area.spaces.active;sp.shading.type='MATERIAL';sp.shading.use_scene_lights=False;sp.shading.use_scene_world=False;sp.overlay.show_overlays=False;sp.region_3d.view_perspective='CAMERA';sp.region_3d.view_camera_zoom=10
for o in bpy.context.selected_objects:o.select_set(False)
tgt.hide_set(False);tgt.select_set(True);bpy.context.view_layer.objects.active=tgt
s.frame_set(0)
bpy.data.orphans_purge(do_local_ids=True,do_linked_ids=False,do_recursive=True)
bpy.ops.wm.save_as_mainfile(filepath=str(O/'elf-hit-review.blend'),compress=True)
report['blend_sha256']=hashlib.sha256((O/'elf-hit-review.blend').read_bytes()).hexdigest()
(OUT/'validation.json').write_text(json.dumps(report,ensure_ascii=False,indent=2)+'\n')
print('VALIDATION',json.dumps({k:report[k] for k in ['mesh_weights_unchanged','bone_scale_error','bone_length_error_m','ground_error_m','loop_matrix_seam','segments']}),flush=True)
for label,loc in [('front',(-3,-6,2.1)),('side',(-6,-1,2.1))]:
 s.camera.location=loc;s.camera.rotation_euler=(Vector((0,0,.9))-s.camera.location).to_track_quat('-Z','Y').to_euler()
 for f in [0,40,44,114,120]:
  s.frame_set(f);s.render.filepath=str(OUT/f'{label}-{f:03}.png');bpy.ops.render.render(write_still=True)
print('HIT_REVIEW_COMPLETE',flush=True)
