"""Sky-crest derivatives of selected elf performances; original files read only.

Attacks preserve every upper-body pose and hand/weapon relationship. Remove
ground stepping from the lower limbs and carry the whole pose on the shared
hover root. No new mesh or animation-library substitute.
"""
import bpy,sys,math,json,hashlib,numpy as np
from pathlib import Path
from mathutils import Matrix,Vector
W=Path(__file__).resolve().parent;kind=sys.argv[sys.argv.index('--')+1]
spec={
 'sword':('elf-sword-lower-armor-review.blend','Elf - Sword lower armor corrected','Fab Claymore - right hand review','hand_r'),
 'bow':('elf-archery-complete-review.blend','Elf - Complete archery','Kevin bow - elf grip','hand_l'),
 'staff':('elf-wavy-bob-review.blend','02 Staff attack','Independent floating staff','hand_r'),
 'hit':('elf-hit-review.blend',None,None,'hand_r'),
 'fall':('elf-defeat-review.blend',None,None,'hand_r'),
}
filename,scene_name,weapon_name,hand=spec[kind];BASE=W/filename;bpy.ops.wm.open_mainfile(filepath=str(BASE),load_ui=False)
s=bpy.data.scenes[scene_name] if scene_name else bpy.context.scene;bpy.context.window.scene=s
for sc in list(bpy.data.scenes):
 if sc!=s:bpy.data.scenes.remove(sc)
for o in list(bpy.data.objects):
 if o.name not in s.objects:bpy.data.objects.remove(o,do_unlink=True)
s.name='Elf - Sky '+kind;rig=bpy.data.objects['Elf Quaternius fitted rig'];end=s.frame_end;limit=end+1
if kind=='staff':
 assert 'cast' in rig.animation_data.action.name.lower() or 'staff' in rig.animation_data.action.name.lower(),rig.animation_data.action.name
body_meshes=[o for o in s.objects if o.type=='MESH' and o.parent==rig and not o.hide_render]
source_geometry={o.name:hashlib.sha256(np.array([v.co[:] for v in o.data.vertices],np.float32).tobytes()).hexdigest() for o in body_meshes}
records=[];lower=[p.name for p in rig.pose.bones if p.name.startswith(('thigh_','calf_','foot_','ball_'))]
prop=bpy.data.objects.get(weapon_name) if weapon_name else None;arrow=bpy.data.objects.get('Kevin arrow - nocked then released') if kind=='bow' else None;string=bpy.data.objects.get('Bowstring - tips and nocking point') if kind=='bow' else None
for f in range(limit+1):
 s.frame_set(f);records.append({'bones':{p.name:p.matrix_basis.copy() for p in rig.pose.bones},'rigloc':rig.location.copy(),'hand':rig.matrix_world@rig.pose.bones[hand].matrix,'prop':prop.matrix_world.copy() if prop else None,'arrow':arrow.matrix_world.copy() if arrow else None})
if kind!='fall':
 original=rig.animation_data.action;original.use_fake_user=True;rig.animation_data.action=original.copy();rig.animation_data.action.name='Elf Sky '+kind+' - upper performance and suspended legs';rig.animation_data.action_slot=rig.animation_data.action.slots[0]
 shift=[]
 for f,row in enumerate(records):
  s.frame_set(f)
  for n in lower:rig.pose.bones[n].matrix_basis=records[0]['bones'][n]
  for n in ['root','pelvis']:rig.pose.bones[n].location=records[0]['bones'][n].translation
  rig.location=records[0]['rigloc']
  if kind=='staff':
   # Remove the legacy cast's 17-ppm numerical scale drift.
   for p in rig.pose.bones:p.scale=(1,1,1);p.keyframe_insert(data_path='scale',frame=f)
  for n in lower+['root','pelvis']:
   p=rig.pose.bones[n]
   for attr in (['location','rotation_quaternion'] if n in lower else ['location']):p.keyframe_insert(data_path=attr,frame=f)
  rig.keyframe_insert(data_path='location',frame=f);bpy.context.view_layer.update()
  now=rig.matrix_world@rig.pose.bones[hand].matrix;delta=now@row['hand'].inverted();shift.append(delta)
 if prop:
  # Modify only the placement curves; retain bow flex/visibility and timing.
  prop.animation_data.action=prop.animation_data.action.copy();prop.animation_data.action_slot=prop.animation_data.action.slots[0];last=None
  for f,row in enumerate(records):
   s.frame_set(f);prop.rotation_mode='QUATERNION';prop.matrix_world=shift[f]@row['prop']
   if last:prop.rotation_quaternion.make_compatible(last)
   last=prop.rotation_quaternion.copy()
   for attr in ['location','rotation_quaternion','scale']:prop.keyframe_insert(data_path=attr,frame=f)
 if arrow:
  arrow.animation_data.action=arrow.animation_data.action.copy();arrow.animation_data.action_slot=arrow.animation_data.action.slots[0]
  for f,row in enumerate(records):
   s.frame_set(f);D=shift[f] if f<=106 or f>=128 else shift[106];arrow.matrix_world=D@row['arrow']
   if 106<f<128:arrow.location.z+=.025*(math.sin(2*math.pi*106/(end+1))-math.sin(2*math.pi*f/(end+1)))
   for attr in ['location','rotation_quaternion','scale']:arrow.keyframe_insert(data_path=attr,frame=f)
   string.location=shift[f].translation;string.keyframe_insert(data_path='location',frame=f)
root=bpy.data.objects.new('Elf Sky '+kind+' - hover placement',None);s.collection.objects.link(root)
targets=set()
for o in body_meshes+([prop] if prop else [])+([arrow,string] if arrow else []):
 p=o
 while p.parent:p=p.parent
 targets.add(p)
for o in targets:o.parent=root;o.matrix_parent_inverse=Matrix.Identity(4)
def smooth(t):t=max(0,min(1,t));return t*t*(3-2*t)
for f in range(limit+1):
 if kind=='fall':height=.18*(1-smooth(f/24))
 else:height=.18+.025*math.sin(2*math.pi*f/(end+1))
 root.location.z=height;root.keyframe_insert(data_path='location',frame=f)
for action in {o.animation_data.action for o in [rig,root,prop,arrow,string] if o and o.animation_data and o.animation_data.action}:
 for l in action.layers:
  for st in l.strips:
   for bag in st.channelbags:
    for c in bag.fcurves:
     for k in c.keyframe_points:
      if 'hide_' not in c.data_path:k.interpolation='LINEAR'
s['status']='Sky variant pending multiview and contact checks';s['rig']=rig.name;s['review_center']=(0,0,.95);s['review_scale']=2.6
s['review_frames']=sorted(set([0,end]+[min(end,x) for x in ([0,15,20,26,32,46,67,80,99] if kind=='sword' else [0,24,65,105,106,110,128,144] if kind=='bow' else [0,15,31,60,158,164,174,190] if kind=='staff' else [0,12,24,36,48,60,72,90])]))
s['review_continuous_range']=[0,end];s.frame_set(0);s.render.fps=30;s.sync_mode='FRAME_DROP'
s.camera.location=(-3,-6,2.2);s.camera.rotation_euler=(Vector((0,-.2,.95))-s.camera.location).to_track_quat('-Z','Y').to_euler();s.camera.data.ortho_scale=2.6
if kind=='sword':s['review_scale']=3.3;s.camera.data.ortho_scale=3.3
if kind=='fall':
 s['review_scale']=3.5;s['review_center']=(0,.4,.65);s.camera.data.ortho_scale=3.5;s.camera.rotation_euler=(Vector((0,.4,.65))-s.camera.location).to_track_quat('-Z','Y').to_euler()
for screen in bpy.data.screens:
 for area in screen.areas:
  if area.type=='VIEW_3D':
   sp=area.spaces.active;sp.shading.type='SOLID';sp.shading.color_type='TEXTURE';sp.shading.show_shadows=False;sp.overlay.show_overlays=False;sp.region_3d.view_perspective='CAMERA'
out=W/f'elf-air-{kind}-review.blend';bpy.ops.wm.save_as_mainfile(filepath=str(out),compress=True)
(W/f'air-{kind}-build.json').write_text(json.dumps({'file':out.name,'sha256':hashlib.sha256(out.read_bytes()).hexdigest(),'source':filename,'source_sha256':hashlib.sha256(BASE.read_bytes()).hexdigest(),'geometry':source_geometry,'range':[0,end],'method':'Full approved falling performance with loss of hover' if kind=='fall' else 'Original upper performance; lower local pose held; hands/weapons preserved under placement adjustment','status':'pending checks and author review'},indent=2))
