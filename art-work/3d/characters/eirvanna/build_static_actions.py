"""Reuse EIRVANNA original sculpt and approved floating props; conservative breathing only."""
import bpy,numpy as np,math,json,hashlib
from pathlib import Path
from mathutils import Matrix,Vector
W=Path(__file__).resolve().parent;D=W.parent/'sylveraeth';src=W/'binding-intake.blend'
bpy.ops.wm.open_mainfile(filepath=str(D/'druid-floating-attacks-review.blend'),load_ui=False)
for n in ['Mesh_0','Druid shared casting rig','Quaternius casting source - reference only','Druid hover - shared loop','Druid placement - height and travel','Icosphere']:
 o=bpy.data.objects.get(n)
 if o:bpy.data.objects.remove(o,do_unlink=True)
with bpy.data.libraries.load(str(src),link=False) as (a,b):b.objects=['Mesh_0']
body=b.objects[0];body.name='EIRVANNA original pose';body.parent=None;body.matrix_world=Matrix.Identity(4);body.animation_data_clear()
assert not body.modifiers
v=np.empty(len(body.data.vertices)*3,np.float32);body.data.vertices.foreach_get('co',v);v=v.reshape(-1,3)
def sm(a,b,x):t=np.clip((x-a)/(b-a),0,1);return t*t*(3-2*t)
def curves(action,cycle=True):
 for l in action.layers:
  for st in l.strips:
   for bag in st.channelbags:
    for c in bag.fcurves:
     for k in c.keyframe_points:k.interpolation='LINEAR'
     if cycle:c.modifiers.new('CYCLES')
# Reuse the validated smooth shoulder-lift breathing field; face/hair move together.
body.shape_key_add(name='Basis - original sculpt');key=body.shape_key_add(name='Breathing - gentle upper body lift')
delta=np.zeros_like(v);delta[:,2]=.004*sm(.96,1.46,v[:,2]);key.data.foreach_set('co',(v+delta).ravel())
for f in range(91):key.value=.5-.5*math.cos(2*math.pi*f/90);key.keyframe_insert(data_path='value',frame=f)
body.data.shape_keys.animation_data.action.name='EIRVANNA - 3 second breathing';curves(body.data.shape_keys.animation_data.action)
root=bpy.data.objects.new('EIRVANNA placement',None);root.location.z=.18
bob=bpy.data.objects.new('EIRVANNA hover loop',None);bob.parent=root;body.parent=bob
for f in range(91):bob.location.z=.025*math.sin(2*math.pi*f/90);bob.keyframe_insert(data_path='location',frame=f)
bob.animation_data.action.name='EIRVANNA hover - shared idle and travel';curves(bob.animation_data.action)
attackscenes=list(bpy.data.scenes)
for s in attackscenes:
 s.name=s.name.replace('01 Druid - Floating staff','04 White robe - Floating staff').replace('02 Druid - Floating sword','05 White robe - Floating sword').replace('03 Druid - Floating bow','06 White robe - Floating bow')
 for o in [root,bob,body]:s.collection.objects.link(o)
 s['body']=body.name;s['user_direction']='Keep original body pose; attack only animates weapon, breathing and hover continue.'
base=attackscenes[0]
# Simple views contain only original body and review stage.
stage=[o for o in base.objects if o.type=='LIGHT' or o.name.startswith('QA Ground')]
def simple(name,height,hover,move=False):
 s=bpy.data.scenes.new(name);s.world=base.world;s.use_fake_user=True
 for o in stage:s.collection.objects.link(o)
 camera=base.camera.copy();camera.data=base.camera.data.copy();s.collection.objects.link(camera);s.camera=camera
 r=bpy.data.objects.new(name+' placement',None);r.location.z=height;s.collection.objects.link(r)
 bb=bob.copy();bb.parent=r;s.collection.objects.link(bb)
 if not hover:bb.animation_data_clear();bb.location=(0,0,0)
 ob=body.copy();ob.parent=bb;s.collection.objects.link(ob);s['body']=ob.name
 if move:
  for f,x in [(0,-.65),(90,-.65),(180,.65),(270,.65),(360,-.65)]:r.location=(x,0,height);r.keyframe_insert(data_path='location',frame=f)
  for l in r.animation_data.action.layers:
   for st in l.strips:
    for bag in st.channelbags:
     for c in bag.fcurves:
      for k in c.keyframe_points:k.interpolation='BEZIER';k.handle_left_type=k.handle_right_type='AUTO_CLAMPED'
      c.modifiers.new('CYCLES')
  r.animation_data.action.name='Preview travel - original Druid stop and go timing'
 s.frame_end=359 if move else 89
 return s
simple('01 White robe - Ground breathing',.004,False)
simple('02 White robe - Hover idle',.18,True)
simple('03 White robe - Hover and travel',.18,True,True)
for s in bpy.data.scenes:
 s.frame_start=0;s.render.fps=30;s.render.fps_base=1;s.sync_mode='FRAME_DROP';s.render.engine='BLENDER_WORKBENCH';s.render.resolution_x=s.render.resolution_y=700;s.render.resolution_percentage=100
 sh=s.display.shading;sh.light='STUDIO';sh.color_type='TEXTURE';sh.show_shadows=True;sh.show_cavity=False;sh.show_specular_highlight=False
 s.camera.location=(3.6,-7,2.7);s.camera.rotation_euler=(Vector((.05,-.25,1.08))-s.camera.location).to_track_quat('-Z','Y').to_euler();s.camera.data.ortho_scale=3.1 if s in attackscenes else 2.7
 s['status']='Pending visual review; original sculpt; no attack body gesture';s.frame_set(0)
bpy.context.window.scene=bpy.data.scenes['03 White robe - Hover and travel']
for screen in bpy.data.screens:
 for area in screen.areas:
  if area.type=='VIEW_3D':
   sp=area.spaces.active;sp.shading.type='SOLID';sp.shading.color_type='TEXTURE';sp.shading.show_shadows=True;sp.shading.show_cavity=False;sp.shading.show_specular_highlight=False;sp.overlay.show_overlays=False;sp.region_3d.view_perspective='CAMERA'
for im in bpy.data.images:
 if im.source=='FILE' and im.has_data and not im.packed_file:im.pack()
file=W/'eirvanna-static-actions-review.blend';bpy.ops.wm.save_as_mainfile(filepath=str(file),compress=True)
report={'file':file.name,'sha256':hashlib.sha256(file.read_bytes()).hexdigest(),'source_sha256':hashlib.sha256(src.read_bytes()).hexdigest(),'source_vertices':len(v),'original_geometry_sha256':hashlib.sha256(v.tobytes()).hexdigest(),'max_breath_lift_m':.004,'hover_amplitude_m':.025,'hover_height_m':.18,'weapon_source':'../sylveraeth/druid-floating-attacks-review.blend','scenes':[s.name for s in bpy.data.scenes],'status':'visual review pending'}
(W/'static-actions-build.json').write_text(json.dumps(report,indent=2))
print('SAVED',report,flush=True)
