"""Keep authored Fly, add a rising roar action on the same skeleton."""
import bpy,math,json,hashlib
from pathlib import Path
from mathutils import Vector,Quaternion
O=Path(__file__).resolve().parent
bpy.ops.wm.open_mainfile(filepath=str(O/'source-import.blend'))
s=bpy.context.scene;s.name='01 Dragon - Fly';r=bpy.data.objects['Root']
fly=bpy.data.actions['Root|Fly'];r.animation_data.action=fly;r.animation_data.action_slot=fly.slots[0]
for t in list(r.animation_data.nla_tracks):r.animation_data.nla_tracks.remove(t)
# Cache original authored poses before constructing the second action.
poses={};axes={};originalmat={}
for f in range(1,81):
 s.frame_set(f);bpy.context.view_layer.update()
 poses[f]={b.name:(b.location.copy(),b.rotation_quaternion.copy(),b.scale.copy()) for b in r.pose.bones}
 axes[f]={b.name:(b.matrix.to_quaternion().inverted()@Vector((1,0,0))).normalized() for b in r.pose.bones}
# Shared original mesh datablocks: original topology and skinning weights remain untouched.
placement=bpy.data.objects.new('Dragon scale - original geometry retained',None);s.collection.objects.link(placement);placement.scale=(.1,.1,.1);r.parent=placement
s.world=bpy.data.worlds.new('Review world');s.world.color=(.22,.22,.22)
# Match actual base texture and use packed 1K textures for native low-memory review.
for mat in bpy.data.materials:
 if mat.use_nodes:
  nodes=mat.node_tree.nodes;bs=next((n for n in nodes if n.type=='BSDF_PRINCIPLED'),None)
  if bs:
   links=list(bs.inputs['Base Color'].links)
   if links and links[0].from_node.type=='TEX_IMAGE':nodes.active=links[0].from_node
for img in bpy.data.images:
 if img.size[0]>1024:img.scale(1024,1024)
 img.pack()
for act in list(bpy.data.actions):
 if act!=fly:bpy.data.actions.remove(act)
fly.name='Dragon Fly - original Regina Cachoa';fly.use_fake_user=True
s.render.fps=24;s.frame_start=1;s.frame_end=80
s.render.engine='BLENDER_WORKBENCH';sh=s.display.shading;sh.light='STUDIO';sh.studio_light='paint.sl';sh.color_type='TEXTURE';sh.show_shadows=False;sh.show_cavity=False;sh.show_specular_highlight=True;sh.background_type='WORLD'
s.view_settings.view_transform='Standard'
s.render.resolution_x=900;s.render.resolution_y=800;s.render.resolution_percentage=100
cam=bpy.data.objects.new('Review Camera',bpy.data.cameras.new('Review Camera'));s.collection.objects.link(cam);s.camera=cam;cam.data.type='ORTHO';cam.data.ortho_scale=3.2
center=Vector((0,-.1,1.05));cam.location=center+Vector((3,-5,2));cam.rotation_euler=(center-cam.location).to_track_quat('-Z','Y').to_euler()
s.frame_set(1)
# Full independent scene copy keeps the fly and attack editable and selectable.
bpy.context.window.scene=s;bpy.ops.scene.new(type='FULL_COPY');a=bpy.context.scene;a.name='02 Dragon - Rising roar attack'
ar=next(o for o in a.objects if o.type=='ARMATURE');ar.animation_data.action=None
attack=bpy.data.actions.new('Dragon Rising Roar - Fly adaptation');ar.animation_data.action=attack
# Smooth local offsets. Positive rig-space pitch tips the head forward/down.
def curve(f,keys):
 if f<=keys[0][0]:return keys[0][1]
 for (x,v),(y,w) in zip(keys,keys[1:]):
  if f<=y:
   t=(f-x)/(y-x);t=t*t*(3-2*t);return v+(w-v)*t
 return keys[-1][1]
rise=[(1,0),(10,0),(25,3.6),(29,4.0),(36,4.0),(64,0),(80,0)]
lean=[(1,0),(10,0),(26,-7),(36,-7),(62,0),(80,0)]
neck=[(1,0),(12,0),(26,-11),(36,-11),(60,0),(80,0)]
jaw=[(1,0),(18,0),(27,28),(36,28),(51,0),(80,0)]
changed=['DEF-Spine','DEF-neck','DEF-neck.001','DEF-neck.002','DEF-neck.003','DEF-Bone']
for f in range(1,81):
 for b in ar.pose.bones:
  loc,rot,sca=poses[f][b.name];b.rotation_mode='QUATERNION';b.location=loc;b.rotation_quaternion=rot;b.scale=sca
  deg=curve(f,lean) if b.name=='DEF-Spine' else curve(f,neck)*.65 if b.name in ['DEF-neck','DEF-neck.001','DEF-neck.002','DEF-neck.003'] else curve(f,jaw) if b.name=='DEF-Bone' else 0
  if deg:b.rotation_quaternion=rot@Quaternion(axes[f][b.name],math.radians(deg))
  b.keyframe_insert('location',frame=f,group=b.name);b.keyframe_insert('rotation_quaternion',frame=f,group=b.name);b.keyframe_insert('scale',frame=f,group=b.name)
 ar.location=(0,0,curve(f,rise));ar.keyframe_insert('location',frame=f,group='Vertical rise - no forward lunge')
for layer in attack.layers:
 for strip in layer.strips:
  for bag in strip.channelbags:
   for fc in bag.fcurves:
    for k in fc.keyframe_points:k.interpolation='LINEAR'
a.frame_start=1;a.frame_end=80;a.render.fps=24
for name,f in [('Hover',1),('Rise',15),('Roar - victim hit',29),('Roar hold',36),('Return to hover',64)]:a.timeline_markers.new(name,frame=f)
a['source_animation']='Regina Cachoa Root|Fly 1-80 at 24 fps';a['contact_frame']=29;a['attack_event']='roar_release';a['target_reaction']='Victim takes hit at roar release; no bite or physical contact required';a['review_status']='pending author review';a['changes']='Additive spine/neck/jaw rotation and vertical rise only; original meshes/weights unchanged; 1K review textures.'
for sc in [s,a]:
 sc.frame_set(1)
 for ob in sc.objects:ob.select_set(False)
 for area in bpy.context.screen.areas:
  if area.type=='VIEW_3D':
   sp=area.spaces.active;sp.shading.type='SOLID';sp.shading.light='STUDIO';sp.shading.studio_light='paint.sl';sp.shading.color_type='TEXTURE';sp.overlay.show_overlays=False;sp.region_3d.view_perspective='CAMERA';sp.region_3d.view_camera_zoom=0
bpy.context.window.scene=a
bpy.ops.wm.save_as_mainfile(filepath=str(O/'dragon-rising-roar-low-memory-review.blend'))
(O/'roar-build-report.json').write_text(json.dumps({'source':'source-import.blend','original_fly_frames':[1,80],'review_loop':[1,80],'fps':24,'attack_contact_frame':29,'attack_type':'rising roar','root_xy_motion':False,'changed_bones':changed,'source_weights_preserved':True,'review_texture_size':1024,'notes':'No runtime integration or author acceptance yet.'},indent=2))
