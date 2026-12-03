"""Retarget the approved sword sequence to the approved goblin; preserve its own proportions and weapon."""
import bpy,json,hashlib,numpy as np
from pathlib import Path
from mathutils import Matrix,Vector
W=Path(__file__).resolve().parent;R=W.parents[3];O=R/'art-work/2d/characters/rafa-durand-goblin/sword-refit-review';O.mkdir(parents=True,exist_ok=True)
BASE=W/'goblin-upperbody-binding.blend';bpy.ops.wm.open_mainfile(filepath=str(BASE),load_ui=False);s=bpy.context.scene;s.name='Goblin - Sword attack review';rig=bpy.data.objects['rafa-durand-goblin fitted rig'];src=bpy.data.objects['rafa-durand-goblin source rig'];body=bpy.data.objects['GOBLIN'];cloth=bpy.data.objects['Goblin original waist cloth - sword motion'];sword=bpy.data.objects['SWORD']
def signature(o):
 h=hashlib.sha256()
 for v in o.data.vertices:
  h.update(np.asarray(v.co,dtype=np.float32).tobytes())
  for g in v.groups:h.update(f'{o.vertex_groups[g.group].name}:{g.weight:.9g};'.encode())
 return h.hexdigest()
sigs={o.name:signature(o) for o in [body,cloth,sword]}
# Death cloth keys cannot be reused for a sword attack. Restore the untouched source basis.
cloth.shape_key_clear();cloth.name='Goblin original waist cloth - sword motion'
for m in list(cloth.modifiers):cloth.modifiers.remove(m)
m=cloth.modifiers.new('Original cloth binding - sword motion','ARMATURE');m.object=rig;m.use_deform_preserve_volume=True
src.hide_set(False);src.animation_data_create()
for t in list(src.animation_data.nla_tracks):src.animation_data.nla_tracks.remove(t)
cache={}
for name in ['Sword_Idle','Sword_Attack']:
 a=bpy.data.actions[name];src.animation_data.action=a;src.animation_data.action_slot=a.slots[0];seq=[]
 for f in range(round(a.frame_range[1])+1):
  s.frame_set(f);bpy.context.view_layer.update();seq.append({b.name:b.matrix.copy() for b in src.pose.bones})
 cache[name]=seq

def blend(a,b,t):
 u=t*t*(3-2*t);return {n:Matrix.Translation(a[n].translation.lerp(b[n].translation,u))@a[n].to_quaternion().slerp(b[n].to_quaternion(),u).to_matrix().to_4x4() for n in a}
timeline=cache['Sword_Idle'][:15]
for i in range(1,7):timeline.append(blend(timeline[14],cache['Sword_Attack'][0],i/6))
timeline+=cache['Sword_Attack'];end=timeline[-1]
for i in range(1,13):timeline.append(blend(end,cache['Sword_Idle'][0],i/12))
timeline+=cache['Sword_Idle'][:15];end=timeline[-1]
for i in range(1,7):timeline.append(blend(end,timeline[0],i/6))
assert len(timeline)==101
rest={b.name:b.matrix_local.copy() for b in rig.data.bones};reference={}
for n,rm in rest.items():reference[n]=rm.to_3x3().col[1].rotation_difference(timeline[0][n].to_3x3().col[1])@rm.to_quaternion()
rig.animation_data_clear();rig.animation_data_create();a=bpy.data.actions.new('Goblin Sword - calibrated Quaternius attack');a.use_fake_user=True;a.asset_mark();rig.animation_data.action=a
scale=rig.data.bones['pelvis'].head_local.z/src.data.bones['pelvis'].head_local.z;prev={};ground=[]
for f,pose in enumerate(timeline):
 s.frame_set(f);rig.location=(0,0,0);world={}
 for pb in rig.pose.bones:
  b=pb.bone;n=b.name;q=pose[n].to_quaternion()@timeline[0][n].to_quaternion().inverted()@reference[n]
  if n.startswith('clavicle_'):q=world[b.parent.name].to_quaternion()@rest[b.parent.name].to_quaternion().inverted()@rest[n].to_quaternion()
  if n=='root':head=(pose[n].translation-timeline[0][n].translation)*scale
  elif n=='pelvis':head=b.head_local+(pose[n].translation-timeline[0][n].translation)*scale
  else:head=world[b.parent.name]@b.parent.matrix_local.inverted()@b.head_local
  M=Matrix.Translation(head)@q.to_matrix().to_4x4();world[n]=M;kw={'parent_matrix':world[b.parent.name],'parent_matrix_local':b.parent.matrix_local} if b.parent else {}
  pb.matrix_basis=b.convert_local_to_pose(M,b.matrix_local,invert=True,**kw);pb.rotation_mode='QUATERNION';pb.scale=(1,1,1)
  if n not in ['root','pelvis']:pb.location=(0,0,0)
  if n in prev:pb.rotation_quaternion.make_compatible(prev[n])
  prev[n]=pb.rotation_quaternion.copy()
  for prop in ['location','rotation_quaternion']:pb.keyframe_insert(data_path=prop,frame=f)
 bpy.context.view_layer.update();ev=body.evaluated_get(bpy.context.evaluated_depsgraph_get());low=min((ev.matrix_world@v.co).z for v in ev.data.vertices);rig.location.z=-low;rig.keyframe_insert(data_path='location',frame=f);ground.append(-low)
for layer in a.layers:
 for strip in layer.strips:
  for bag in strip.channelbags:
   for c in bag.fcurves:
    for k in c.keyframe_points:k.interpolation='LINEAR'
    c.modifiers.new('CYCLES')
src.hide_set(True);src.hide_render=True;s.frame_start=0;s.frame_end=99;s.render.fps=30;s.render.fps_base=1;s.sync_mode='FRAME_DROP';s.timeline_markers.clear()
for n,f in [('Ready',0),('Original sword attack',21),('Recovery',68),('Ready again',80)]:s.timeline_markers.new(n,frame=f)
s.camera.location=(-4,-6,2.7);s.camera.rotation_euler=(Vector((0,0,1.1))-s.camera.location).to_track_quat('-Z','Y').to_euler();s.camera.data.ortho_scale=2.6;s.render.resolution_x=s.render.resolution_y=800;s.render.resolution_percentage=100;s.cycles.samples=6;s.cycles.use_denoising=True
s.frame_set(0);s['status']='Goblin sword adaptation; original body/head/weapon preserved; cloth and multi-angle review pending'
assert signature(body)==sigs['GOBLIN'] and signature(sword)==sigs['SWORD']
for screen in bpy.data.screens:
 for area in screen.areas:
  if area.type=='VIEW_3D':
   sp=area.spaces.active;sp.shading.type='MATERIAL';sp.overlay.show_overlays=False;sp.region_3d.view_perspective='CAMERA';sp.region_3d.view_camera_zoom=12
bpy.ops.wm.save_as_mainfile(filepath=str(W/'goblin-sword-refit-review.blend'),compress=True)
report={'base':BASE.name,'base_sha256':hashlib.sha256(BASE.read_bytes()).hexdigest(),'sha256':hashlib.sha256((W/'goblin-sword-refit-review.blend').read_bytes()).hexdigest(),'original_geometry_weight_hashes':sigs,'source':'Quaternius UAL1 Sword_Idle / Sword_Attack','source_fps':30,'sequence':'Same 101 sampled source frames as approved elf sword; playback 0-99','adaptation':'Calibrate source first-pose bone directions while retaining goblin rest roll; preserve shoulder girdle; maintain bone lengths','weapon':'Original GOBLIN package SWORD with existing rigid hand binding','ground_correction_m':ground,'status':'pending cloth and multiview review'};(W/'sword-refit-build-report.json').write_text(json.dumps(report,indent=2));print('BUILT',report['sha256'],flush=True)
for f in [0,31,36,41,51]:
 s.frame_set(f);s.render.filepath=str(O/f'draft-{f:03}.png');bpy.ops.render.render(write_still=True)
