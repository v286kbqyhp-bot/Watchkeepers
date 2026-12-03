"""User-approved relaxed flying pose; preserve the selected model and idle breath."""
import bpy, math, json, hashlib
from pathlib import Path
from mathutils import Matrix, Vector, Quaternion
W=Path(__file__).resolve().parent;src=W/'elf-idle-review.blend'
bpy.ops.wm.open_mainfile(filepath=str(src),load_ui=False)
s=bpy.context.scene;s.name='01 Elf - Relaxed hover idle';rig=bpy.data.objects['Elf Quaternius fitted rig']
s.frame_set(0);original=rig.animation_data.action
rig.animation_data.action=original.copy();rig.animation_data.action.name='Elf - relaxed floating legs with original breathing';rig.animation_data.action_slot=rig.animation_data.action.slots[0]
lower=[b.name for b in rig.pose.bones if b.name.startswith(('thigh_','calf_','foot_','ball_'))]
poses=[]
for f in range(76):
 s.frame_set(f);poses.append({b.name:b.matrix_basis.copy() for b in rig.pose.bones})
for f in range(76):
 s.frame_set(f)
 for b in rig.pose.bones:b.matrix_basis=poses[f][b.name]
 bpy.context.view_layer.update()
 pelvis=rig.pose.bones['pelvis'];xaxis=pelvis.matrix.to_3x3().col[0];yaw=math.atan2(xaxis.y,xaxis.x);qz=Quaternion(Vector((0,0,1)),yaw)
 for side,sgn,thighdeg,calfdeg,ankledeg in [('l',1,5,18,22),('r',-1,8,22,25)]:
  for stem in ['thigh','calf','foot','ball','ball_leaf']:
   b=rig.pose.bones[f'{stem}_{side}']
   if stem.startswith('ball'):
    b.matrix_basis=Matrix.Identity(4)
   else:
    rest=b.bone.matrix_local.to_quaternion()
    if stem in ['thigh','calf']:
     ang=math.radians(thighdeg if stem=='thigh' else calfdeg)
     direction=Vector((sgn*.012,(-1 if stem=='thigh' else 1)*math.sin(ang),-math.cos(ang))).normalized()
     q=qz@((b.bone.tail_local-b.bone.head_local).normalized().rotation_difference(direction)@rest)
    else:q=qz@Quaternion(Vector((1,0,0)),math.radians(ankledeg))@rest
    mat=q.to_matrix().to_4x4();mat.translation=b.head.copy();b.matrix=mat
   b.scale=(1,1,1)
   for attr in ['location','rotation_quaternion','scale']:b.keyframe_insert(data_path=attr,frame=f)
   bpy.context.view_layer.update()
for layer in rig.animation_data.action.layers:
 for strip in layer.strips:
  for bag in strip.channelbags:
   for c in bag.fcurves:
    for k in c.keyframe_points:k.interpolation='LINEAR'
    if not any(m.type=='CYCLES' for m in c.modifiers):c.modifiers.new('CYCLES')
root=bpy.data.objects.new('Elf relaxed flight - pivot at pelvis',None);s.collection.objects.link(root);root.location=(0,0,1.12)
bob=bpy.data.objects.new('Elf relaxed flight - breath height',None);s.collection.objects.link(bob);bob.parent=root
targets=set()
for o in s.objects:
 if o.type=='MESH' and not o.hide_render and not o.name.startswith('QA '):
  p=o
  while p.parent:p=p.parent
  targets.add(p)
for o in targets:o.parent=bob;o.matrix_parent_inverse=Matrix.Translation((0,0,-.94))
for f in range(76):bob.location.z=.025*math.sin(2*math.pi*f/75);bob.keyframe_insert(data_path='location',frame=f)
for l in bob.animation_data.action.layers:
 for st in l.strips:
  for bag in st.channelbags:
   for c in bag.fcurves:
    for k in c.keyframe_points:k.interpolation='LINEAR'
    c.modifiers.new('CYCLES')
def configure(sc):
 sc.frame_start=0;sc.frame_end=74;sc.render.fps=30;sc.sync_mode='FRAME_DROP';sc['review_frames']=[0,18,37,56,74];sc['review_continuous_range']=[0,74];sc['review_center']=(0,0,1.02);sc['review_scale']=2.25
 sc['status']='Relaxed flight pose requested 2026-12-02; pending author review';sc.use_fake_user=True;sc.frame_set(0)
 sc.camera.location=(-3,-6,2.1);sc.camera.rotation_euler=(Vector((0,0,1.02))-sc.camera.location).to_track_quat('-Z','Y').to_euler();sc.camera.data.ortho_scale=2.25
configure(s)
bpy.ops.scene.new(type='FULL_COPY');travel=bpy.context.scene;travel.name='02 Elf - Relaxed flight move'
rt=next(o for o in travel.objects if o.name.startswith('Elf relaxed flight - pivot'))
rt.rotation_euler.x=math.radians(7);configure(travel);travel['movement']='In-place flight cycle, 7 degrees forward lean; runtime supplies translation'
bpy.context.window.scene=s
for screen in bpy.data.screens:
 for area in screen.areas:
  if area.type=='VIEW_3D':
   sp=area.spaces.active;sp.shading.type='MATERIAL';sp.shading.use_scene_lights=False;sp.shading.use_scene_world=False;sp.overlay.show_overlays=False;sp.region_3d.view_perspective='CAMERA';sp.region_3d.view_camera_zoom=12
file=W/'elf-hover-relaxed-review.blend';bpy.ops.wm.save_as_mainfile(filepath=str(file),compress=True)
(W/'hover-relaxed-build.json').write_text(json.dumps({'file':file.name,'sha256':hashlib.sha256(file.read_bytes()).hexdigest(),'source':src.name,'source_sha256':hashlib.sha256(src.read_bytes()).hexdigest(),'frames':[0,74],'period':75,'fps':30,'move_forward_lean_degrees':7,'geometry_and_weights':'unchanged','status':'pending verification and author review'},indent=2))
