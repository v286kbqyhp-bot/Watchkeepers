"""Reuse Quaternius spell gesture on approved goblin; no new thorn geometry."""
import bpy,math,json,hashlib
from pathlib import Path
from mathutils import Matrix,Vector,Quaternion
W=Path(__file__).resolve().parent
bpy.ops.wm.open_mainfile(filepath=str(W/'goblin-walk-review.blend'),load_ui=False)
s=bpy.context.scene;s.name='Goblin - Thorns binding cast';s.frame_set(0)
r=bpy.data.objects['rafa-durand-goblin fitted rig'];src=bpy.data.objects['rafa-durand-goblin source rig']
with bpy.data.libraries.load(str(W/'goblin-idle-review.blend'),link=False) as (a,b):b.objects=['rafa-durand-goblin fitted rig']
t=b.objects[0];s.collection.objects.link(t);s.frame_set(0);bpy.context.view_layer.update();base={p.name:p.matrix.copy() for p in t.pose.bones};rootloc=t.location.copy();bpy.data.objects.remove(t,do_unlink=True)
src.animation_data_create()
for tr in list(src.animation_data.nla_tracks):src.animation_data.nla_tracks.remove(tr)
cache={}
for name in ['Spell_Simple_Enter','Spell_Simple_Idle_Loop','Spell_Simple_Shoot','Spell_Simple_Exit']:
 a=bpy.data.actions[name];src.animation_data.action=a;src.animation_data.action_slot=a.slots[0];seq=[]
 for f in range(round(a.frame_range[1])+1):
  s.frame_set(f);bpy.context.view_layer.update();seq.append({n:src.pose.bones[n].matrix.copy() for n in ['upperarm_l','lowerarm_l','hand_l']})
 cache[name]=seq
src.hide_render=True;src.hide_set(True)
r.animation_data_clear();r.animation_data_create();a=bpy.data.actions.new('Goblin Thorns - Quaternius reach cast recover');r.animation_data.action=a;r.location=rootloc
rest={b.name:b.matrix_local.copy() for b in r.data.bones}
def sm(a,b,x):x=max(0,min(1,(x-a)/(b-a)));return x*x*(3-2*x)
prev={};maxerr=0
for f in range(91):
 s.frame_set(f)
 if f<8:clip='Spell_Simple_Enter';k=0;strength=0
 elif f<=24:clip='Spell_Simple_Enter';k=f-8;strength=sm(8,24,f)
 elif f<=40:clip='Spell_Simple_Idle_Loop';k=f-25;strength=1
 elif f<=56:clip='Spell_Simple_Shoot';k=f-41;strength=1
 elif f<=70:clip='Spell_Simple_Exit';k=f-57;strength=1-sm(61,75,f)
 else:clip='Spell_Simple_Exit';k=len(cache[clip])-1;strength=1-sm(61,75,f)
 pose=cache[clip][min(k,len(cache[clip])-1)];world={}
 for pb in r.pose.bones:
  b=pb.bone;n=b.name;M=base[n].copy()
  if n in pose:
   q0=base[n].to_quaternion();target=pose[n].to_quaternion()@Vector((0,1,0));q=(q0@Vector((0,1,0))).rotation_difference(target)@q0;q=q0.slerp(q,strength)
   head=world[b.parent.name]@rest[b.parent.name].inverted()@b.head_local;M=Matrix.Translation(head)@q.to_matrix().to_4x4()
  elif n.startswith(('index_','middle_','ring_','pinky_','thumb_')) and n.endswith('_l'):
   M=world[b.parent.name]@base[b.parent.name].inverted()@base[n]
  world[n]=M;kw={'parent_matrix':world[b.parent.name],'parent_matrix_local':rest[b.parent.name]} if b.parent else {}
  pb.matrix_basis=b.convert_local_to_pose(M,rest[n],invert=True,**kw);pb.rotation_mode='QUATERNION';pb.scale=(1,1,1)
  if n in prev:pb.rotation_quaternion.make_compatible(prev[n])
  prev[n]=pb.rotation_quaternion.copy()
  for path in ['location','rotation_quaternion']:pb.keyframe_insert(path,frame=f)
 bpy.context.view_layer.update()
 for pb in r.pose.bones:maxerr=max(maxerr,abs((pb.tail-pb.head).length-pb.bone.length))
for layer in a.layers:
 for strip in layer.strips:
  for bag in strip.channelbags:
   for fc in bag.fcurves:
    for k in fc.keyframe_points:k.interpolation='LINEAR'
# Remove source sword carry track from this spell review; sword stays at original right-hand grip.
sword=bpy.data.objects.get('SWORD')
if sword:sword.hide_render=True;sword.hide_set(True)
s.frame_start=0;s.frame_end=89;s.render.fps=30;s.sync_mode='FRAME_DROP';s.timeline_markers.clear()
for name,f in [('Movement finished',0),('Reach',8),('Cast release - bind now',41),('Recovery',57),('Ready - intent may display',75)]:s.timeline_markers.new(name,frame=f)
s['event']='bind at cast release41, before intent display; later melee damage separate';s['status']='Animation draft; thorn visual asset pending selection; no runtime integration'
s.camera.location=(-4,-6,2.4);s.camera.rotation_euler=(Vector((0,-.1,1.0))-s.camera.location).to_track_quat('-Z','Y').to_euler();s.camera.data.ortho_scale=2.6
s.render.engine='BLENDER_WORKBENCH';s.display.shading.color_type='TEXTURE';s.display.shading.show_shadows=False
for im in bpy.data.images:
 if im.size[0]>1024:im.scale(1024,1024)
 if im.size[0]>0:im.pack()
s.frame_set(0);file=W/'goblin-thorns-cast-low-memory-review.blend';bpy.ops.wm.save_as_mainfile(filepath=str(file),compress=True)
(W/'thorns-cast-build.json').write_text(json.dumps({'file':file.name,'sha256':hashlib.sha256(file.read_bytes()).hexdigest(),'source':'Quaternius UAL1 Spell_Simple Enter/Idle/Shoot/Exit','max_bone_length_error':maxerr,'bind_frame':41,'fps':30,'range':[0,89],'thorn_effect':'No selected effect model; no placeholder geometry created','status':'pending six-angle and continuous-frame QA, then native review'},indent=2))
