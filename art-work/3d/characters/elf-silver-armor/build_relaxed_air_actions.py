"""Apply the author-approved floating leg pose to existing airborne actions."""
import bpy,sys,math,json,hashlib,numpy as np
from pathlib import Path
from mathutils import Matrix
W=Path(__file__).resolve().parent;kind=sys.argv[sys.argv.index('--')+1]
approved=W/'elf-hover-relaxed-review.blend';src=W/f'elf-air-{kind}-review.blend'
bpy.ops.wm.open_mainfile(filepath=str(approved),load_ui=False);s=bpy.data.scenes['01 Elf - Relaxed hover idle'];bpy.context.window.scene=s;s.frame_set(0);r=bpy.data.objects['Elf Quaternius fitted rig']
lower=[p.name for p in r.pose.bones if p.name.startswith(('thigh_','calf_','foot_','ball_'))];target={n:r.pose.bones[n].matrix_basis.copy() for n in lower};pelvisloc=r.pose.bones['pelvis'].location.copy();rest={p.name:p.bone.matrix_local.copy() for p in r.pose.bones}
bpy.ops.wm.open_mainfile(filepath=str(src),load_ui=False);s=bpy.context.scene;r=bpy.data.objects['Elf Quaternius fitted rig'];end=s.frame_end
assert all(max(abs(rest[n][i][j]-r.data.bones[n].matrix_local[i][j]) for i in range(4) for j in range(4))<1e-5 for n in lower)
propname,hand={'sword':('Fab Claymore - right hand review','hand_r'),'bow':('Kevin bow - elf grip','hand_l'),'staff':('Independent floating staff','hand_r'),'hit':(None,'hand_r'),'fall':(None,'hand_r')}[kind]
prop=bpy.data.objects.get(propname) if propname else None;arrow=bpy.data.objects.get('Kevin arrow - nocked then released') if kind=='bow' else None;string=bpy.data.objects.get('Bowstring - tips and nocking point') if kind=='bow' else None
rows=[]
for f in range(end+2):
 s.frame_set(f);rows.append({'lower':{n:r.pose.bones[n].matrix_basis.copy() for n in lower},'pelvisloc':r.pose.bones['pelvis'].location.copy(),'hand':r.matrix_world@r.pose.bones[hand].matrix,'props':{o.name:o.matrix_world.copy() for o in [prop,arrow,string] if o}})
def copyaction(o):
 if o and o.animation_data and o.animation_data.action:
  identifier=o.animation_data.action_slot.identifier
  o.animation_data.action=o.animation_data.action.copy();o.animation_data.action_slot=next(slot for slot in o.animation_data.action.slots if slot.identifier==identifier)
copyaction(r);r.animation_data.action.name='Elf relaxed sky '+kind
shift=[];minboot=100.
for f,row in enumerate(rows):
 s.frame_set(f)
 # The accepted ground fall, including its cloth/contact bake, is unchanged
 # once the first 24 frames have completed.
 t=max(0,min(1,f/24));blend=t*t*(3-2*t) if kind=='fall' else 0.
 for n in lower:
  p=r.pose.bones[n];tl,tq,ts=target[n].decompose();sl,sq,ss=row['lower'][n].decompose();p.location=tl.lerp(sl,blend);p.rotation_quaternion=tq.slerp(sq,blend);p.scale=(1,1,1)
  for attr in ['location','rotation_quaternion','scale']:p.keyframe_insert(data_path=attr,frame=f)
 p=r.pose.bones['pelvis'];p.location=pelvisloc.lerp(row['pelvisloc'],blend);p.keyframe_insert(data_path='location',frame=f)
 bpy.context.view_layer.update();shift.append((r.matrix_world@r.pose.bones[hand].matrix)@row['hand'].inverted())
 ev=bpy.data.objects['Boat'].evaluated_get(bpy.context.evaluated_depsgraph_get());minboot=min(minboot,min((ev.matrix_world@v.co).z for v in ev.data.vertices))
for o in [prop,arrow,string]:copyaction(o)
for f,row in enumerate(rows):
 s.frame_set(f)
 for o in [prop,arrow,string]:
  if not o:continue
  D=shift[106] if o==arrow and 106<f<128 else shift[f]
  o.rotation_mode='QUATERNION';o.matrix_world=D@row['props'][o.name]
  for attr in ['location','rotation_quaternion','scale']:o.keyframe_insert(data_path=attr,frame=f)
if kind=='fall':
 # The approved tunic is a baked cloth surface, with no armature modifier.
 # Carry its entry with the same pelvis translation, fading to the exact
 # original bake at frame 24; otherwise the waist separates from the torso.
 tunic=bpy.data.objects.get('Original tunic - simulated hem')
 assert tunic and tunic.data.shape_keys
 for f in range(24):
  s.frame_set(f);k=tunic.data.shape_keys.key_blocks[f'Tunic baked {f:03}'];delta=tunic.matrix_world.inverted().to_3x3()@shift[f].translation
  for v in k.data:v.co+=delta
# Keep the floating feet clear without modifying limb proportions. This
# normally remains zero because all actions now share the accepted pelvis height.
lift=max(0,.075-minboot) if kind!='fall' else 0.
root=next(o for o in s.objects if o.name.startswith('Elf Sky '+kind+' - hover placement'))
if lift:
 copyaction(root)
 for f in range(end+2):
  s.frame_set(f);root.location.z+=lift;root.keyframe_insert(data_path='location',frame=f)
for o in [r,root,prop,arrow,string]:
 if not o or not o.animation_data or not o.animation_data.action:continue
 for l in o.animation_data.action.layers:
  for st in l.strips:
   for bag in st.channelbags:
    for c in bag.fcurves:
     for k in c.keyframe_points:
      if 'hide_' not in c.data_path:k.interpolation='LINEAR'
s.name='Elf - Relaxed sky '+kind;s['status']='Approved hover legs applied; other action changes pending author review';s['approved_hover_source_sha256']=hashlib.sha256(approved.read_bytes()).hexdigest();s.frame_set(0)
if kind=='fall':s['review_frames']=[0,6,12,18,24,36,60,96]
for screen in bpy.data.screens:
 for area in screen.areas:
  if area.type=='VIEW_3D':
   sp=area.spaces.active;sp.shading.type='MATERIAL';sp.shading.use_scene_lights=False;sp.shading.use_scene_world=False;sp.overlay.show_overlays=False
file=W/f'elf-relaxed-air-{kind}-review.blend';bpy.ops.wm.save_as_mainfile(filepath=str(file),compress=True)
report={'file':file.name,'sha256':hashlib.sha256(file.read_bytes()).hexdigest(),'source':src.name,'source_sha256':hashlib.sha256(src.read_bytes()).hexdigest(),'approved_hover_sha256':hashlib.sha256(approved.read_bytes()).hexdigest(),'range':[0,end],'extra_hover_lift_m':lift,'pre_lift_min_boot_m':minboot,'fall_original_from_frame':24 if kind=='fall' else None,'status':'pending numeric and visual checks'}
(W/f'relaxed-air-{kind}-build.json').write_text(json.dumps(report,indent=2));print(json.dumps(report),flush=True)
