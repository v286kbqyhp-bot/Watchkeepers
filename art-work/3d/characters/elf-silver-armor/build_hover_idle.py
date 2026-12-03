"""Sky-crest idle/travel from the existing elf idle and chosen hover language."""
import bpy,math,json,hashlib
from pathlib import Path
from mathutils import Matrix,Vector
W=Path(__file__).resolve().parent;BASE=W/'elf-idle-review.blend'
bpy.ops.wm.open_mainfile(filepath=str(BASE),load_ui=False);s=bpy.context.scene;s.name='01 Elf - Hover idle'
root=bpy.data.objects.new('Elf Sky crest - placement',None);bob=bpy.data.objects.new('Elf Sky crest - hover',None)
for ob in [root,bob]:s.collection.objects.link(ob)
root.location.z=.18;bob.parent=root
targets=set()
for o in s.objects:
 if o.type=='MESH' and not o.hide_render and not o.name.startswith('QA '):
  p=o
  while p.parent:p=p.parent
  targets.add(p)
for o in targets:o.parent=bob;o.matrix_parent_inverse=Matrix.Identity(4)
for f in range(76):bob.location.z=.025*math.sin(2*math.pi*f/75);bob.keyframe_insert(data_path='location',frame=f)
def finish(a):
 for l in a.layers:
  for st in l.strips:
   for bag in st.channelbags:
    for c in bag.fcurves:
     for k in c.keyframe_points:k.interpolation='LINEAR'
     c.modifiers.new('CYCLES')
bob.animation_data.action.name='Elf hover - shared idle and travel';finish(bob.animation_data.action)
s.frame_start=0;s.frame_end=74;s.render.fps=30;s.sync_mode='FRAME_DROP';s['review_frames']=[0,9,18,27,36,45,54,63,74];s['review_continuous_range']=[0,74];s['review_center']=(0,0,1.0);s['review_scale']=2.3
s['status']='Sky crest hover derivative; no changes to geometry or binding';s.frame_set(0)
bpy.ops.scene.new(type='FULL_COPY');travel=bpy.context.scene;travel.name='02 Elf - Hover travel'
rt=next(o for o in travel.objects if o.name.startswith('Elf Sky crest - placement'))
for f,x in [(0,-.65),(75,-.65),(150,.65),(225,.65),(300,-.65)]:rt.location=(x,0,.18);rt.keyframe_insert(data_path='location',frame=f)
for l in rt.animation_data.action.layers:
 for st in l.strips:
  for bag in st.channelbags:
   for c in bag.fcurves:
    for k in c.keyframe_points:k.interpolation='BEZIER';k.handle_left_type=k.handle_right_type='AUTO_CLAMPED'
    c.modifiers.new('CYCLES')
rt.animation_data.action.name='Elf hover travel - chosen Druid stop and go path';travel.frame_end=299;travel['review_frames']=[0,75,90,112,135,150,225,270,299];travel['review_continuous_range']=[75,150];travel['review_scale']=3.1
for sc in [s,travel]:
 sc.use_fake_user=True;sc.camera.location=(-3,-6,2.1);sc.camera.rotation_euler=(Vector((0,0,1))-sc.camera.location).to_track_quat('-Z','Y').to_euler();sc.camera.data.ortho_scale=sc['review_scale'];sc.frame_set(0)
bpy.context.window.scene=s
for screen in bpy.data.screens:
 for area in screen.areas:
  if area.type=='VIEW_3D':
   sp=area.spaces.active;sp.shading.type='SOLID';sp.shading.color_type='TEXTURE';sp.shading.show_shadows=False;sp.shading.show_cavity=False;sp.overlay.show_overlays=False;sp.region_3d.view_perspective='CAMERA'
out=W/'elf-hover-idle-move-review.blend';bpy.ops.wm.save_as_mainfile(filepath=str(out),compress=True)
(W/'hover-idle-build.json').write_text(json.dumps({'file':out.name,'sha256':hashlib.sha256(out.read_bytes()).hexdigest(),'base_sha256':hashlib.sha256(BASE.read_bytes()).hexdigest(),'hover_height_m':.18,'hover_amplitude_m':.025,'hover_period':75,'travel_period':300,'geometry_binding_change':False,'status':'pending review'},indent=2))
