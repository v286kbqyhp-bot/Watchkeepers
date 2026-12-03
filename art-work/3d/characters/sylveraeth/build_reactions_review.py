"""Adapt the selected Quaternius hit clips to the reduced, hovering Druid.

The approved attack and original high-detail files are read-only inputs.
No lower-body fall from the rejected binding is reused.
"""
import bpy, json, math, hashlib
import numpy as np
from pathlib import Path
from mathutils import Matrix, Vector, Quaternion

W=Path(__file__).resolve().parent
BASE=W/'druid-reduced-preview.blend'
source_hash=hashlib.sha256(BASE.read_bytes()).hexdigest()
bpy.ops.wm.open_mainfile(filepath=str(BASE),load_ui=False)
s=bpy.data.scenes['01 Druid - Floating staff'];bpy.context.window.scene=s;s.frame_set(0)
body=bpy.data.objects['Mesh_0'];rig=bpy.data.objects['Druid shared casting rig']
bob=body.parent;placement=bob.parent;cam=s.camera
src=bpy.data.objects['Quaternius casting source - reference only']
keep={body,rig,bob,placement,cam,src}|{o for o in s.objects if o.type=='LIGHT' or o.name=='QA Ground - height reference only'}
for sc in list(bpy.data.scenes):
 if sc!=s:bpy.data.scenes.remove(sc)
for ob in list(bpy.data.objects):
 if ob not in keep:bpy.data.objects.remove(ob,do_unlink=True)
src.hide_set(False);src.hide_render=True;src.animation_data_create()
for track in list(src.animation_data.nla_tracks):src.animation_data.nla_tracks.remove(track)
cache={}
for name in ['Hit_Chest','Hit_Head','Death01']:
 a=bpy.data.actions[name];src.animation_data.action=a;src.animation_data.action_slot=a.slots[0];seq=[]
 for f in range(round(a.frame_range[1])+1):
  s.frame_set(f);seq.append({p.name:p.matrix.copy() for p in src.pose.bones})
 cache[name]=seq
src.hide_set(True)
s.frame_set(0);rig.animation_data_clear()
for pb in rig.pose.bones:pb.matrix_basis.identity()
rig.name='Druid reaction rig'
bpy.ops.object.select_all(action='DESELECT');rig.hide_set(False);rig.select_set(True);bpy.context.view_layer.objects.active=rig
bpy.ops.object.mode_set(mode='EDIT')
coords={
 'spine_01':((-.12,-.14,.99),(-.12,-.14,1.13),'root'),
 'spine_02':((-.12,-.14,1.13),(-.12,-.16,1.24),'spine_01'),
 'spine_03':((-.12,-.16,1.24),(-.13,-.18,1.37),'spine_02'),
 'neck_01':((-.13,-.18,1.37),(-.13,-.18,1.46),'spine_03'),
 'Head':((-.13,-.18,1.46),(-.13,-.18,1.65),'neck_01'),
}
for n,(h,t,parent) in coords.items():
 b=rig.data.edit_bones.new(n);b.head=h;b.tail=t;b.parent=rig.data.edit_bones[parent]
rig.data.edit_bones['upperarm_r'].parent=rig.data.edit_bones['spine_03']
bpy.ops.object.mode_set(mode='OBJECT')
v=np.empty(len(body.data.vertices)*3,np.float32);body.data.vertices.foreach_get('co',v);v=v.reshape(-1,3)
raw_hash=hashlib.sha256(v.tobytes()).hexdigest()
def smooth(a,b,x):
 t=np.clip((x-a)/(b-a),0,1);return t*t*(3-2*t)
# Distribute the original fixed-body weight across the torso. Existing arm mask
# remains unchanged; the face and skull become one rigid head region.
old={n:np.zeros(len(v),np.float32) for n in ['root','upperarm_r','lowerarm_r','hand_r']}
gi={body.vertex_groups[n].index:n for n in old}
for vertex in body.data.vertices:
 for g in vertex.groups:
  if g.group in gi:old[gi[g.group]][vertex.index]=g.weight
fixed=old['root'];z=v[:,2]
levels=[smooth(.94,1.08,z),smooth(1.08,1.23,z),smooth(1.21,1.34,z),smooth(1.33,1.40,z),smooth(1.39,1.435,z)]
names=['root','spine_01','spine_02','spine_03','neck_01','Head']
parts=[1-levels[0]]+[levels[i]-levels[i+1] for i in range(4)]+[levels[-1]]
assert np.min(parts)>-1e-6
for n,part in zip(names,parts):
 g=body.vertex_groups.get(n) or body.vertex_groups.new(name=n)
 g.remove(list(range(len(v))));q=np.rint(np.clip(part*fixed,0,1)*4096).astype(np.int32)
 for val in np.unique(q):
  if val:g.add(np.flatnonzero(q==val).tolist(),int(val)/4096,'REPLACE')
rest={b.name:b.matrix_local.copy() for b in rig.data.bones}
order=[]
def visit(b):
 order.append(b.name)
 for child in b.children:visit(child)
visit(rig.data.bones['root'])

def linear(action,cycle=False):
 for layer in action.layers:
  for strip in layer.strips:
   for bag in strip.channelbags:
    for c in bag.fcurves:
     for k in c.keyframe_points:k.interpolation='LINEAR'
     if cycle:c.modifiers.new('CYCLES')

def pose_hit(target,kind,f):
 seq=cache[kind];duration=len(seq)-1;local=f-30
 if local<0:return None,0
 if local<=duration:return seq[local],1
 return seq[-1],1-float(smooth(duration,duration+24,local))

def bake(target,kind):
 target.animation_data_clear();target.animation_data_create()
 a=bpy.data.actions.new('Druid '+kind+' - source relative hover');a.use_fake_user=True;a.asset_mark();target.animation_data.action=a
 ref=cache[kind][0];previous={}
 for f in range(181):
  s.frame_set(f);pose,strength=pose_hit(target,kind,f);world={}
  for n in order:
   b=target.data.bones[n];pb=target.pose.bones[n]
   if n=='root':world[n]=rest[n];pb.matrix_basis.identity()
   else:
    pn=b.parent.name
    if n in coords:
     delta=Quaternion() if pose is None else pose[n].to_quaternion()@ref[n].to_quaternion().inverted()
     q=Quaternion().slerp(delta,strength)@rest[n].to_quaternion()
    else:
     # Preserve the model's natural arm pose, adding source parent-relative
     # reaction rotations instead of forcing the source's absolute arm pose.
     source_parent=src.data.bones[n].parent.name
     delta=Quaternion()
     if pose is not None:
      qp0=ref[source_parent].to_quaternion();local0=qp0.inverted()@ref[n].to_quaternion()
      localf=pose[source_parent].to_quaternion().inverted()@pose[n].to_quaternion()
      delta=qp0@(localf@local0.inverted())@qp0.inverted()
     q=world[pn].to_quaternion()@rest[pn].to_quaternion().inverted()@Quaternion().slerp(delta,strength)@rest[n].to_quaternion()
    head=world[pn]@rest[pn].inverted()@b.head_local
    world[n]=Matrix.Translation(head)@q.to_matrix().to_4x4()
    pb.matrix_basis=b.convert_local_to_pose(world[n],b.matrix_local,invert=True,parent_matrix=world[pn],parent_matrix_local=rest[pn])
   pb.rotation_mode='QUATERNION';pb.scale=(1,1,1);pb.location=(0,0,0)
   if n in previous:pb.rotation_quaternion.make_compatible(previous[n])
   previous[n]=pb.rotation_quaternion.copy()
   for prop in ['location','rotation_quaternion']:pb.keyframe_insert(data_path=prop,frame=f)
 linear(a);a['source']='Quaternius UAL1 Standard '+kind+' (CC0)';a['adaptation']='Original duration; source rotations relative to frame zero, fitted torso and right arm, 24-frame return to hovering rest.'
 return a

scenes=[]
for i,kind in enumerate(['Hit_Chest','Hit_Head']):
 if i==0:sc=s;ob=body;rg=rig
 else:
  sc=s.copy()
  for ob0 in [body,rig,cam]:sc.collection.objects.unlink(ob0)
  rg=rig.copy();rg.data=rig.data.copy();rg.name='Druid head hit rig';sc.collection.objects.link(rg)
  ob=body.copy();ob.name='Druid head hit body';sc.collection.objects.link(ob)
  next(m for m in ob.modifiers if m.type=='ARMATURE').object=rg
  camera=cam.copy();camera.data=cam.data.copy();sc.collection.objects.link(camera);sc.camera=camera
 sc.name=f'{i+1:02} Druid - {kind}';sc.use_fake_user=True;bpy.context.window.scene=sc
 # bake uses the active timeline to evaluate the existing secondary motion.
 s=sc;action=bake(rg,kind)
 sc.frame_start=0;sc.frame_end=179;sc.render.fps=30;sc.sync_mode='FRAME_DROP'
 sc.timeline_markers.clear()
 for label,f in [('Hover',0),(kind,30),('Recover',30+len(cache[kind])-1),('Hover restored',30+len(cache[kind])-1+24)]:sc.timeline_markers.new(label,frame=f)
 sc['body']=ob.name;sc['rig']=rg.name;sc['source_action']=kind;sc['status']='Internal draft, pending anatomy review and author approval'
 sc.camera.location=(3.6,-7,2.7);sc.camera.rotation_euler=(Vector((-.1,-.15,1.15))-sc.camera.location).to_track_quat('-Z','Y').to_euler();sc.camera.data.ortho_scale=2.8
 sc.frame_set(0);scenes.append(sc)
bpy.context.window.scene=scenes[0]
for screen in bpy.data.screens:
 for area in screen.areas:
  if area.type=='VIEW_3D':
   sp=area.spaces.active;sp.shading.type='SOLID';sp.shading.color_type='TEXTURE';sp.shading.show_shadows=False;sp.shading.show_cavity=False;sp.overlay.show_overlays=False;sp.region_3d.view_perspective='CAMERA'
file=W/'druid-reactions-review.blend';bpy.ops.wm.save_as_mainfile(filepath=str(file),compress=True)
assert hashlib.sha256(BASE.read_bytes()).hexdigest()==source_hash
report={'file':file.name,'sha256':hashlib.sha256(file.read_bytes()).hexdigest(),'base':BASE.name,'base_sha256':source_hash,'raw_geometry_sha256':raw_hash,'vertices':len(v),'shape_keys':len(body.data.shape_keys.key_blocks),'scenes':[sc.name for sc in scenes],'sources':['Quaternius Hit_Chest','Quaternius Hit_Head'],'status':'pending visual verification; near-death direction pending'}
(W/'reactions-build.json').write_text(json.dumps(report,indent=2));print(json.dumps(report),flush=True)
