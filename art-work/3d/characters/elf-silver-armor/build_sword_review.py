"""Reuse Quaternius UAL1 authored hits; preserve approved elf geometry and weights."""
import bpy,json,hashlib,math
from pathlib import Path
from mathutils import Matrix,Vector
import numpy as np
O=Path(__file__).resolve().parent; ROOT=O.parents[3]
OUT=ROOT/'art-work/2d/characters/elf-silver-armor/sword-review';OUT.mkdir(parents=True,exist_ok=True)
BASE=O/'elf-hit-review.blend'
bpy.ops.wm.open_mainfile(filepath=str(BASE),load_ui=False)
s=bpy.context.scene;s.name='Elf - Sword attack review'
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
for name in ['Sword_Idle','Sword_Attack']:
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

# Preserve authored motion and duration; only bridge stance and recovery.
timeline=cache['Sword_Idle'][:15]
for i in range(1,7):timeline.append(blend(timeline[14],cache['Sword_Attack'][0],i/6))
attack_start=len(timeline);timeline+=cache['Sword_Attack'];attack_end=len(timeline)-1
endpose=timeline[-1]
for i in range(1,13):timeline.append(blend(endpose,cache['Sword_Idle'][0],i/12))
recovery_end=len(timeline)-1
timeline+=cache['Sword_Idle'][:15]
endpose=timeline[-1]
for i in range(1,7):timeline.append(blend(endpose,timeline[0],i/6))
a=bake('Elf Sword Attack - Quaternius source',timeline)
s.render.fps=30;s.render.fps_base=1;s.frame_start=0;s.frame_end=len(timeline)-2;s.sync_mode='FRAME_DROP'
s.timeline_markers.clear()
for label,f in [('Sword ready',0),('Original attack',attack_start),('Original attack ends',attack_end),('Recover',attack_end+1),('Ready',recovery_end)]:s.timeline_markers.new(label,frame=f)
src.hide_set(True);src.hide_render=True
# Source sword, same scan geometry/materials. No generated substitute.
before=set(bpy.data.objects)
source=ROOT/'art-library/sources/3d/weapons/sword_claymore_01/historic_medieval_weapon_sword_claymore_01_xiwldii_mid.glb'
bpy.ops.import_scene.gltf(filepath=str(source))
sword=next(o for o in set(bpy.data.objects)-before if o.type=='MESH');sword.name='Fab Claymore - right hand review';sword.parent=None;sword.animation_data_clear();sword.rotation_mode='QUATERNION';sword['source_asset']='Quixel Megascans / Historic Medieval Weapon Sword Claymore 01';sword['review_only']=True
# Original scan is +X from hilt to tip; imported units are centimeters.
# Axis follows the existing curled finger cross-palm direction, rigid in hand space.
s.frame_set(attack_start);bpy.context.view_layer.update()
hand=tgt.pose.bones['hand_r'];hm=hand.matrix.copy()
# Use inner palm point from the accepted rig, and finger-row direction.
idx=tgt.pose.bones['index_01_r'].head;pink=tgt.pose.bones['pinky_01_r'].head
axis=(idx-pink).normalized();forward=(tgt.pose.bones['middle_01_r'].head-hand.head).normalized();normal=axis.cross(forward).normalized();cross=normal.cross(axis).normalized()
q=Matrix((axis,cross,normal)).transposed().to_quaternion()
center=(tgt.pose.bones['middle_01_r'].head+tgt.pose.bones['middle_03_r'].head)*.5
local=hm.inverted()@Matrix.Translation(center)@q.to_matrix().to_4x4()
scan_grip=Vector((-36.5,0,1.8));scale=.01
previous=None;records=[]
for f in range(len(timeline)):
 s.frame_set(f);bpy.context.view_layer.update();M=tgt.matrix_world@tgt.pose.bones['hand_r'].matrix@local
 rot=M.to_quaternion()
 if previous:rot.make_compatible(previous)
 previous=rot.copy();sword.rotation_quaternion=rot;sword.scale=(scale,)*3;sword.location=M.translation-rot@(scan_grip*scale)
 for prop in ['location','rotation_quaternion','scale']:sword.keyframe_insert(data_path=prop,frame=f)
 records.append({'frame':f,'grip':list(M.translation),'tip':list(sword.matrix_world@Vector((45.567,0,1.8)))})
for layer in sword.animation_data.action.layers:
 for strip in layer.strips:
  for bag in strip.channelbags:
   for c in bag.fcurves:
    for k in c.keyframe_points:k.interpolation='LINEAR'
assert all(signature(o)==sigs[o.name] for o in meshes)
s.camera.location=(-3,-6,2.3);s.camera.rotation_euler=(Vector((0,-.15,1))-s.camera.location).to_track_quat('-Z','Y').to_euler();s.camera.data.ortho_scale=3.0
s.render.engine='CYCLES';s.cycles.samples=6;s.cycles.use_denoising=True;s.render.resolution_x=s.render.resolution_y=560;s.render.resolution_percentage=100
for img in bpy.data.images:
 if img.source=='FILE' and not img.packed_file and Path(bpy.path.abspath(img.filepath)).is_file():img.pack()
for screen in bpy.data.screens:
 for area in screen.areas:
  if area.type=='VIEW_3D':
   sp=area.spaces.active;sp.shading.type='MATERIAL';sp.overlay.show_overlays=False;sp.region_3d.view_perspective='CAMERA';sp.region_3d.view_camera_zoom=12
s.frame_set(0);s['status']='Sword attack adaptation review; original mesh/weights retained; author approval pending'
bpy.ops.wm.save_as_mainfile(filepath=str(O/'elf-sword-attack-review.blend'),compress=True)
report={'sha256':hashlib.sha256((O/'elf-sword-attack-review.blend').read_bytes()).hexdigest(),'base':BASE.name,'source_animation':'Quaternius UAL1 Sword_Idle / Sword_Attack, CC0','sword_source':str(source.relative_to(ROOT)),'sword_source_sha256':hashlib.sha256(source.read_bytes()).hexdigest(),'mesh_weight_hashes':sigs,'mesh_weights_unchanged':True,'fps':30,'frames':[0,s.frame_end],'seam_frame':len(timeline)-1,'attack_frames':[attack_start,attack_end],'recovery_end':recovery_end,'hand_local_grip':list(local.translation),'status':'pending multi-angle review'}
(O/'sword-build-report.json').write_text(json.dumps(report,indent=2));print('SWORD_REPORT',json.dumps(report),flush=True)
for f in [0,attack_start+10,attack_start+20,attack_start+30,attack_end]:
 s.frame_set(f);s.render.filepath=str(OUT/f'draft-{f:03}.png');bpy.ops.render.render(write_still=True)
