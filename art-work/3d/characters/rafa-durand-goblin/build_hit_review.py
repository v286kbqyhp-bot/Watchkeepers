"""Adapt the selected Quaternius hits using the approved goblin sword binding."""
import bpy,json,hashlib,numpy as np
from pathlib import Path
from mathutils import Matrix,Vector,Quaternion
W=Path(__file__).resolve().parent;BASE=W/'goblin-sword-structure-fixed-review.blend'
base_sha=hashlib.sha256(BASE.read_bytes()).hexdigest();assert base_sha=='a2af68bbaeaa30ec7e1e4edb48ca930b4cfa09c12aa1fef15678f1c85390a7e6'
bpy.ops.wm.open_mainfile(filepath=str(BASE),load_ui=False);s=bpy.context.scene;s.frame_set(0)
r=bpy.data.objects['rafa-durand-goblin fitted rig'];src=bpy.data.objects['rafa-durand-goblin source rig'];body=bpy.data.objects['GOBLIN'];cloth=bpy.data.objects['Goblin original waist cloth - sword motion'];sword=bpy.data.objects['SWORD'];meshes=[body,cloth,sword]
base={p.name:p.matrix.copy() for p in r.pose.bones};rig_location=r.location.copy()
def digest(o):
 h=hashlib.sha256();v=np.empty(len(o.data.vertices)*3,np.float32);o.data.vertices.foreach_get('co',v);h.update(v.tobytes())
 for vertex in o.data.vertices:
  for g in vertex.groups:h.update(f'{o.vertex_groups[g.group].name}:{g.weight:.9g};'.encode())
 for uv in o.data.uv_layers:
  a=np.empty(len(uv.data)*2,np.float32);uv.data.foreach_get('uv',a);h.update(a.tobytes())
 return h.hexdigest()
signatures={o.name:digest(o) for o in meshes}
keep=set(meshes+[r,src,s.camera])|{o for o in s.objects if o.type=='LIGHT' or o.name=='QA Ground - contact reference only'}
for o in list(bpy.data.objects):
 if o not in keep:bpy.data.objects.remove(o,do_unlink=True)
# No physics is changed; remove the inactive collision modifier in this derivative.
for m in list(body.modifiers):
 if m.type=='COLLISION':body.modifiers.remove(m)
src.hide_set(False);src.animation_data_create()
for track in list(src.animation_data.nla_tracks):src.animation_data.nla_tracks.remove(track)
cache={}
for kind in ['Hit_Chest','Hit_Head']:
 a=bpy.data.actions[kind];src.animation_data.action=a;src.animation_data.action_slot=a.slots[0];seq=[]
 for f in range(round(a.frame_range[1])+1):
  s.frame_set(f);seq.append({p.name:p.matrix.copy() for p in src.pose.bones})
 cache[kind]=seq
src.hide_set(True);src.hide_render=True
rest={b.name:b.matrix_local.copy() for b in r.data.bones};order=[]
def visit(b):
 order.append(b.name)
 for c in b.children:visit(c)
visit(r.data.bones['root'])
affected={'spine_01','spine_02','spine_03','neck_01','Head','upperarm_r','lowerarm_r','hand_r','upperarm_l','lowerarm_l','hand_l'}
def smooth(x):x=max(0,min(1,x));return x*x*(3-2*x)
def bake(name,events,last):
 r.animation_data_clear();r.animation_data_create();a=bpy.data.actions.new(name);a.use_fake_user=True;a.asset_mark();r.animation_data.action=a;prev={}
 for f in range(last+1):
  kind=None;pose=None;strength=0
  for k,start in events:
   duration=len(cache[k])-1;local=f-start
   if -6<=local<=duration:
    # The source begins at the recoiled pose and ends in recovered stance.
    # Blend into that first pose, then preserve the complete original recovery.
    kind=k;pose=cache[k][max(0,local)];strength=smooth((local+6)/6) if local<0 else 1;break
  world={};s.frame_set(f);r.location=rig_location
  for n in order:
   pb=r.pose.bones[n];b=pb.bone
   if n=='root':M=base[n].copy()
   else:
    parent=b.parent.name;delta=Quaternion()
    if kind and n in affected:
     ref=cache[kind][-1];sp=src.data.bones[n].parent.name;qp0=ref[sp].to_quaternion();local0=qp0.inverted()@ref[n].to_quaternion();localf=pose[sp].to_quaternion().inverted()@pose[n].to_quaternion();delta=qp0@(localf@local0.inverted())@qp0.inverted();delta=Quaternion().slerp(delta,strength)
    q=world[parent].to_quaternion()@base[parent].to_quaternion().inverted()@delta@base[n].to_quaternion()
    h=world[parent]@base[parent].inverted()@base[n].translation
    M=Matrix.Translation(h)@q.to_matrix().to_4x4()
   world[n]=M;kw={'parent_matrix':world[b.parent.name],'parent_matrix_local':rest[b.parent.name]} if b.parent else {};pb.matrix_basis=b.convert_local_to_pose(M,b.matrix_local,invert=True,**kw);pb.rotation_mode='QUATERNION';pb.scale=(1,1,1)
   if n in prev:pb.rotation_quaternion.make_compatible(prev[n])
   prev[n]=pb.rotation_quaternion.copy()
   for prop in ['location','rotation_quaternion']:pb.keyframe_insert(data_path=prop,frame=f)
 for layer in a.layers:
  for st in layer.strips:
   for bag in st.channelbags:
    for c in bag.fcurves:
     for k in c.keyframe_points:k.interpolation='LINEAR'
 a['source']='Quaternius UAL1 Standard Hit_Chest / Hit_Head, CC0';a['adaptation']='Parent-relative hit rotations referenced to SOURCE RECOVERED LAST FRAME; 6-frame incoming recoil then original source recovery. Legs/pelvis and finger grip retained.'
 return a
chest=bake('Goblin Hit_Chest - fitted', [('Hit_Chest',6)],54)
head=bake('Goblin Hit_Head - fitted', [('Hit_Head',6)],57)
main=bake('Goblin Hit Review - Chest then Head',[('Hit_Chest',30),('Hit_Head',105)],180)
s.name='Goblin - Chest and head hit review';s.use_fake_user=True;s.frame_start=0;s.frame_end=179;s.render.fps=30;s.sync_mode='FRAME_DROP';s.timeline_markers.clear()
for label,f in [('Ready',0),('Chest recoil begins',24),('Chest impact',30),('Chest ready restored',40),('Head recoil begins',99),('Head impact',105),('Head ready restored',118)]:s.timeline_markers.new(label,frame=f)
s['body']=body.name;s['rig']=r.name;s['cloth']=cloth.name;s['weapon']=sword.name;s['status']='Pending multi-angle check and author approval';s['source_actions']='Quaternius Hit_Chest / Hit_Head'
s.camera.location=(-4,-6,2.5);s.camera.rotation_euler=(Vector((0,0,.95))-s.camera.location).to_track_quat('-Z','Y').to_euler();s.camera.data.ortho_scale=2.8
for screen in bpy.data.screens:
 for area in screen.areas:
  if area.type=='VIEW_3D':
   sp=area.spaces.active;sp.shading.type='SOLID';sp.shading.light='STUDIO';sp.shading.color_type='TEXTURE';sp.shading.show_shadows=False;sp.shading.show_cavity=False;sp.overlay.show_overlays=False;sp.region_3d.view_perspective='CAMERA';sp.region_3d.view_camera_zoom=12
s.frame_set(0);assert signatures=={o.name:digest(o) for o in meshes};file=W/'goblin-hit-review.blend';bpy.ops.wm.save_as_mainfile(filepath=str(file),compress=True)
report={'file':file.name,'sha256':hashlib.sha256(file.read_bytes()).hexdigest(),'base':BASE.name,'base_sha256':base_sha,'geometry_weights_uv_signatures':signatures,'source_frames':{k:len(v) for k,v in cache.items()},'actions':[chest.name,head.name,main.name],'timeline':[0,179],'fps':30,'status':'draft pending visual review'};(W/'hit-build.json').write_text(json.dumps(report,indent=2));print(json.dumps(report),flush=True)
