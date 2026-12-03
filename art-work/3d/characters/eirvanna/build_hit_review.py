"""Chest hit from the selected CC0 source; keep the original lower robe volume.

Independent derivative, never edits the accepted fall/weapon package.
"""
import bpy, math, json, hashlib
import numpy as np
from pathlib import Path
from mathutils import Matrix, Quaternion, Vector
W=Path(__file__).resolve().parent
BASE=W/'eirvanna-walk-body-trial.blend'
bpy.ops.wm.open_mainfile(filepath=str(BASE),load_ui=False)
s=bpy.context.scene; body=bpy.data.objects['Mesh_0']; rig=bpy.data.objects['eirvanna fitted rig']; src=bpy.data.objects['eirvanna source rig']
src.hide_set(False); src.animation_data_create()
for t in list(src.animation_data.nla_tracks):src.animation_data.nla_tracks.remove(t)
a=bpy.data.actions['Hit_Chest'];src.animation_data.action=a;src.animation_data.action_slot=a.slots[0]
seq=[]
for f in range(round(a.frame_range[1])+1):
 s.frame_set(f);seq.append({p.name:p.matrix.copy() for p in src.pose.bones})
ref=seq[-1] # the clip starts recoiling; its last frame is the recovered pose
src.hide_set(True);src.hide_render=True
rig.animation_data_clear();rig.location=(0,0,.004)
for p in rig.pose.bones:p.matrix_basis.identity()
# The walk template's cape supports descend from the moving spine. For a
# planted hit, retain their original rest matrices but attach them to pelvis;
# otherwise the rear hem moves against the fixed front robe and crumples.
bpy.ops.object.select_all(action='DESELECT');rig.hide_set(False);rig.select_set(True);bpy.context.view_layer.objects.active=rig
bpy.ops.object.mode_set(mode='EDIT')
for b in rig.data.edit_bones:
 if b.name.startswith('Cape_'):b.parent=rig.data.edit_bones['pelvis'];b.use_connect=False
bpy.ops.object.mode_set(mode='OBJECT')
rest={b.name:b.matrix_local.copy() for b in rig.data.bones}
order=[]
def visit(b):
 order.append(b.name)
 for c in b.children:visit(c)
visit(rig.data.bones['root'])
active={'spine_01','spine_02','spine_03','neck_01','Head','upperarm_l','upperarm_r','lowerarm_l','lowerarm_r','hand_l','hand_r'}
def smooth(x):x=max(0,min(1,x));return x*x*(3-2*x)
def curves(act):
 for l in act.layers:
  for st in l.strips:
   for bag in st.channelbags:
    for c in bag.fcurves:
     for k in c.keyframe_points:k.interpolation='LINEAR'
def animate(rg,sc,air):
 rg.animation_data_clear();rg.animation_data_create();act=bpy.data.actions.new('EIRVANNA '+('Hover' if air else 'Ground')+' hit - Quaternius chest');rg.animation_data.action=act;act.use_fake_user=True;prev={}
 for f in range(91):
  sc.frame_set(f);local=f-15
  if local<0:pose=ref;strength=0
  elif local<6:pose=seq[0];strength=smooth(local/6)
  elif local<=6+len(seq)-1:pose=seq[local-6];strength=1
  else:pose=ref;strength=0
  world={}
  for n in order:
   b=rg.data.bones[n];pb=rg.pose.bones[n];pb.rotation_mode='QUATERNION'
   if b.parent:
    pn=b.parent.name;delta=Quaternion()
    if n in active:
     # Source rotations in model axes, then applied above the target's own rest.
     psrc=src.data.bones[n].parent.name
     q0=ref[psrc].to_quaternion();l0=q0.inverted()@ref[n].to_quaternion()
     lf=pose[psrc].to_quaternion().inverted()@pose[n].to_quaternion()
     delta=q0@(lf@l0.inverted())@q0.inverted()
     if n=='spine_01':delta=pose[n].to_quaternion()@ref[n].to_quaternion().inverted()
     delta=Quaternion().slerp(delta,strength)
    q=world[pn].to_quaternion()@rest[pn].to_quaternion().inverted()@delta@rest[n].to_quaternion()
    h=world[pn]@rest[pn].inverted()@b.head_local
    world[n]=Matrix.Translation(h)@q.to_matrix().to_4x4()
    pb.matrix_basis=b.convert_local_to_pose(world[n],b.matrix_local,invert=True,parent_matrix=world[pn],parent_matrix_local=rest[pn])
   else:world[n]=rest[n].copy();pb.matrix_basis.identity()
   pb.scale=(1,1,1);pb.location=(0,0,0)
   if n in prev:pb.rotation_quaternion.make_compatible(prev[n])
   prev[n]=pb.rotation_quaternion.copy()
   for prop in ['location','rotation_quaternion']:pb.keyframe_insert(data_path=prop,frame=f)
  rg.location=(0,0,.18+.025*math.sin(2*math.pi*f/90) if air else .004);rg.keyframe_insert(data_path='location',frame=f)
 curves(act);act['source']='Quaternius UAL1 Standard Hit_Chest, CC0';act['adaptation']='Recovered-pose reference; 6-frame entry; lower robe and legs fixed; no scale animation.'
 return act
ground=s;ground.name='01 White robe - Ground hit'
ground['body']=body.name;ground['rig']=rig.name
animate(rig,ground,False)
air=ground.copy();air.name='02 White robe - Hover hit'
for o in [body,rig,ground.camera]:air.collection.objects.unlink(o)
rg=rig.copy();rg.data=rig.data.copy();rg.name='EIRVANNA hover hit rig';air.collection.objects.link(rg)
ob=body.copy();ob.name='EIRVANNA hover hit body';ob.parent=rg;air.collection.objects.link(ob)
next(m for m in ob.modifiers if m.type=='ARMATURE').object=rg
cam=ground.camera.copy();cam.data=ground.camera.data.copy();air.collection.objects.link(cam);air.camera=cam
bpy.context.window.scene=air;animate(rg,air,True);air['body']=ob.name;air['rig']=rg.name
for sc in [ground,air]:
 sc.use_fake_user=True;sc.frame_start=0;sc.frame_end=89;sc.render.fps=30;sc.sync_mode='FRAME_DROP';sc.timeline_markers.clear()
 for label,f in [('Ready',0),('Impact entry',15),('Original source hit',21),('Recovered',21+len(seq)-1)]:sc.timeline_markers.new(label,frame=f)
 sc.camera.location=(3,-7,2.5);sc.camera.rotation_euler=(Vector((.15,0,1.1))-sc.camera.location).to_track_quat('-Z','Y').to_euler();sc.camera.data.ortho_scale=2.65
 sc['status']='Pending multiview and author review';sc['source_clip']='Quaternius Hit_Chest';sc.frame_set(0)
bpy.context.window.scene=ground
for screen in bpy.data.screens:
 for area in screen.areas:
  if area.type=='VIEW_3D':
   sp=area.spaces.active;sp.shading.type='SOLID';sp.shading.color_type='TEXTURE';sp.shading.show_shadows=False;sp.shading.show_cavity=False;sp.overlay.show_overlays=False;sp.region_3d.view_perspective='CAMERA'
out=W/'eirvanna-hit-review.blend';bpy.ops.wm.save_as_mainfile(filepath=str(out),compress=True)
(W/'hit-build.json').write_text(json.dumps({'file':out.name,'sha256':hashlib.sha256(out.read_bytes()).hexdigest(),'base':BASE.name,'base_sha256':hashlib.sha256(BASE.read_bytes()).hexdigest(),'source_frames':len(seq),'scenes':[ground.name,air.name],'status':'pending visual review'},indent=2))
