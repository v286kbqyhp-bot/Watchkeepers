"""Refit shoulder pivots to the original mesh, preserve hand contacts and lower body."""
import bpy,math,json,hashlib,bmesh
import numpy as np
from pathlib import Path
from mathutils import Matrix,Vector
from mathutils.kdtree import KDTree
O=Path(__file__).resolve().parent
src=O/'goblin-archery-low-memory-review.blend';bpy.ops.wm.open_mainfile(filepath=str(src));s=bpy.context.scene;tgt=bpy.data.objects['rafa-durand-goblin fitted rig'];body=bpy.data.objects['GOBLIN']
cache=[]
for f in range(146):
 s.frame_set(f);cache.append({b.name:b.matrix.copy() for b in tgt.pose.bones})
oldrest={b.name:b.matrix_local.copy() for b in tgt.data.bones}
tgt.animation_data_clear();bpy.ops.object.select_all(action='DESELECT');tgt.hide_set(False);tgt.select_set(True);bpy.context.view_layer.objects.active=tgt;bpy.ops.object.mode_set(mode='EDIT')
for side in ['l','r']:
 a=tgt.data.edit_bones['upperarm_'+side];c=tgt.data.edit_bones['clavicle_'+side];a.head.z-=.035;c.tail=a.head.copy()
bpy.ops.object.mode_set(mode='OBJECT')
# Recompute heat weights on original skin, with collar bones excluded from deformation.
body=bpy.data.objects['GOBLIN'];adj=[set() for _ in body.data.vertices]
for e in body.data.edges:
 i,j=e.vertices;adj[i].add(j);adj[j].add(i)
seen=set();parts=[]
for i in range(len(adj)):
 if i in seen:continue
 todo=[i];seen.add(i);ids=[]
 while todo:
  j=todo.pop();ids.append(j)
  for k in adj[j]:
   if k not in seen:seen.add(k);todo.append(k)
 parts.append(ids)
skin=max(parts,key=len)
donor=body.copy();donor.data=body.data.copy();donor.name='Temporary weight solve on original geometry';s.collection.objects.link(donor);donor.parent=None;donor.matrix_world=body.matrix_world.copy();donor.modifiers.clear();donor.vertex_groups.clear()
bm=bmesh.new();bm.from_mesh(donor.data);bm.verts.ensure_lookup_table();skinset=set(skin);bmesh.ops.delete(bm,geom=[v for v in bm.verts if v.index not in skinset],context='VERTS');bmesh.ops.remove_doubles(bm,verts=list(bm.verts),dist=.00001);bm.to_mesh(donor.data);bm.free()
flags={b.name:b.use_deform for b in tgt.data.bones}
for b in tgt.data.bones:
 if any(b.name.startswith(x) for x in ['index','middle','ring','pinky','thumb']) or 'leaf' in b.name or b.name.startswith('clavicle'):b.use_deform=False
for pb in tgt.pose.bones:pb.matrix_basis=Matrix.Identity(4)
bpy.ops.object.select_all(action='DESELECT');donor.hide_set(False);tgt.hide_set(False);donor.select_set(True);tgt.select_set(True);bpy.context.view_layer.objects.active=tgt
bpy.ops.object.parent_set(type='ARMATURE_AUTO')
print('HEAT GROUPS',len(donor.vertex_groups),flush=True)
kd=KDTree(len(donor.data.vertices))
for v in donor.data.vertices:kd.insert(v.co,v.index)
kd.balance()
def sm(v):v=max(0,min(1,v));return v*v*(3-2*v)
for i in skin:
 v=body.data.vertices[i];x,y,z=v.co
 if not 1.19<z<1.61:continue
 fade=sm((z-1.19)/.06)*(1-sm((z-1.54)/.07))
 _,di,_=kd.find(v.co)
 new={donor.vertex_groups[g.group].name:g.weight for g in donor.data.vertices[di].groups if g.weight>1e-6}
 if not new:raise RuntimeError('Empty bone heat skin weights')
 total=sum(new.values());d={body.vertex_groups[g.group].name:g.weight*(1-fade) for g in v.groups}
 for n,val in new.items():d[n]=d.get(n,0)+fade*val/total
 for vg in body.vertex_groups:vg.remove([i])
 for n,val in d.items():
  if val>1e-8:body.vertex_groups[n].add([i],val,'REPLACE')
for b in tgt.data.bones:b.use_deform=flags[b.name]
bpy.data.objects.remove(donor,do_unlink=True)
# Anatomical torso/neck separation: prevent turned head from carrying shoulder/back.
def smooth(a,b,x):
 t=max(0,min(1,(x-a)/(b-a)));return t*t*(3-2*t)
for i in skin:
 v=body.data.vertices[i];x,y,z=v.co
 if not 1.30<z<1.68:continue
 arm=smooth(.19,.235,abs(x));neck=smooth(1.565,1.66,z)*(1-smooth(.055,.105,abs(x)));head=smooth(1.65,1.68,z)
 side='l' if x>=0 else 'r'
 d={'upperarm_'+side:arm*(1-head),'spine_03':(1-arm)*(1-neck)*(1-head),'neck_01':(1-arm)*neck*(1-head),'Head':head}
 fade=smooth(1.30,1.37,z)
 old={body.vertex_groups[g.group].name:g.weight*(1-fade) for g in v.groups}
 for n,w in d.items():old[n]=old.get(n,0)+w*fade
 for vg in body.vertex_groups:vg.remove([i])
 for n,w in old.items():
  if w>1e-8:body.vertex_groups[n].add([i],w,'REPLACE')

rest={b.name:b.matrix_local.copy() for b in tgt.data.bones}
tgt.animation_data_create();tgt.animation_data.action=bpy.data.actions.new('Goblin archery - fitted shoulder pivots');prev={};max_contact=0
for f,old in enumerate(cache):
 s.frame_set(f);new={n:m.copy() for n,m in old.items()}
 for side in ['l','r']:
  cn='clavicle_'+side;an='upperarm_'+side;bn='lowerarm_'+side;hn='hand_'+side
  # Clavicle stays anatomical relative to chest, ending at the corrected pivot.
  new[cn]=old[cn]@oldrest[cn].inverted()@rest[cn]
  shoulder=new[cn]@rest[cn].inverted()@tgt.data.bones[an].head_local
  goal=old[hn].translation;delta=goal-shoulder;axis=delta.normalized();L1=tgt.data.bones[an].length;L2=tgt.data.bones[bn].length;dist=min(delta.length,L1+L2-.0001)
  goal=shoulder+axis*dist;pole=old[bn].translation-shoulder;pole-=axis*pole.dot(axis);pole.normalize();along=(L1*L1-L2*L2+dist*dist)/(2*dist);elbow=shoulder+axis*along+pole*math.sqrt(max(0,L1*L1-along*along))
  rs=tgt.data.bones[an].head_local;re=tgt.data.bones[bn].head_local;rw=tgt.data.bones[hn].head_local
  restnormal=(re-rs).cross(rw-re).normalized();posenormal=(elbow-shoulder).cross(goal-elbow).normalized()
  for name,start,end in [(an,shoulder,elbow),(bn,elbow,goal)]:
   ry=(tgt.data.bones[name].tail_local-tgt.data.bones[name].head_local).normalized();py=(end-start).normalized()
   rf=Matrix((restnormal,ry,restnormal.cross(ry))).transposed();pf=Matrix((posenormal,py,posenormal.cross(py))).transposed()
   q=(pf@rf.transposed()).to_quaternion()@rest[name].to_quaternion()
   new[name]=Matrix.Translation(start)@q.to_matrix().to_4x4()
  # Preserve hand orientation and full finger poses; measure any reach clamp.
  max_contact=max(max_contact,(goal-old[hn].translation).length)
  offset=goal-old[hn].translation
  for name in [hn]+[b.name for b in tgt.data.bones[hn].children_recursive]:new[name].translation+=offset
 for pb in tgt.pose.bones:
  n=pb.name;b=pb.bone;kw={'parent_matrix':new[b.parent.name],'parent_matrix_local':b.parent.matrix_local} if b.parent else {}
  pb.matrix_basis=b.convert_local_to_pose(new[n],b.matrix_local,invert=True,**kw);pb.rotation_mode='QUATERNION'
  if n in prev:pb.rotation_quaternion.make_compatible(prev[n])
  prev[n]=pb.rotation_quaternion.copy()
  for prop in ['location','rotation_quaternion','scale']:pb.keyframe_insert(data_path=prop,frame=f)
for layer in tgt.animation_data.action.layers:
 for strip in layer.strips:
  for bag in strip.channelbags:
   for fc in bag.fcurves:
    for k in fc.keyframe_points:k.interpolation='LINEAR'
s.name='Goblin - Archery shoulder revision';s.frame_set(0);s.camera.location=(0,6,1.5);s.camera.rotation_euler=(Vector((0,-.1,1))-s.camera.location).to_track_quat('-Z','Y').to_euler();s.camera.data.ortho_scale=2.6
# Keep approved DQ deformation below the torso; linear blend only in repaired upper body.
armmod=next(m for m in body.modifiers if m.type=='ARMATURE');armmod.use_deform_preserve_volume=True
mask=body.vertex_groups.new(name='Shoulder linear correction')
for i in skin:
 v=body.data.vertices[i];w=smooth(1.25,1.35,v.co.z)*(1-smooth(1.64,1.70,v.co.z))
 if w:mask.add([i],w,'REPLACE')
m=body.modifiers.new('Shoulder linear skin blend','ARMATURE');m.object=tgt;m.use_deform_preserve_volume=False;m.use_multi_modifier=True;m.vertex_group=mask.name
smgroup=body.vertex_groups.new(name='Shoulder correction smoothing')
for i in skin:
 x,y,z=body.data.vertices[i].co;w=smooth(1.30,1.38,z)*(1-smooth(1.54,1.62,z))*smooth(.12,.19,abs(x))
 if w:smgroup.add([i],w,'REPLACE')
m=body.modifiers.new('Shoulder corrective smoothing','CORRECTIVE_SMOOTH');m.factor=1.;m.iterations=50;m.smooth_type='LENGTH_WEIGHTED';m.vertex_group=smgroup.name;m.rest_source='ORCO'
# Recompute existing bow/arrow/string transforms from the repaired hand positions.
rig=tgt;bow=bpy.data.objects['Kevin bow - goblin grip'];arrow=bpy.data.objects['Kevin arrow - nocked then released'];curve=bpy.data.objects['Bowstring - tips and nocking point'].data;sp=curve.splines[0];lastq=None;poses=[]
for f in range(146):
 s.frame_set(f);bpy.context.view_layer.update()
 poses.append({'grip':rig.matrix_world@rig.pose.bones['hand_l'].matrix@rest['hand_l'].inverted()@Vector((.275,-.055,1.065)),'nock':rig.matrix_world@rig.pose.bones['hand_r'].matrix@rest['hand_r'].inverted()@Vector((-.275,-.055,1.065))})
# Source block uses the same easing and authorized string flex.
def smooth(a,b,t):
 t=max(0,min(1,(t-a)/(b-a)));return t*t*(3-2*t)
code=(O/'build_complete.py').read_text();exec(code[code.index('tip0=Vector'):code.index('s.frame_start=0;s.frame_end=144')])
s.frame_set(0)
out=O/'goblin-archery-shoulder-refit-review.blend';bpy.ops.wm.save_as_mainfile(filepath=str(out),compress=True)
print('CONTACT ERROR',max_contact,flush=True)
(O/'shoulder-refit-build.json').write_text(json.dumps({'file':out.name,'sha256':hashlib.sha256(out.read_bytes()).hexdigest(),'source_sha256':hashlib.sha256(src.read_bytes()).hexdigest(),'max_original_hand_target_adjustment_m':max_contact,'pivot_z_correction':-.035,'status':'diagnostic pending'},indent=2))
s.render.resolution_x=s.render.resolution_y=800
for view,loc in {'back':(0,6,1.5),'right':(6,0,1.5),'front':(0,-6,1.5),'oblique':(-4,-6,2.4)}.items():
 s.camera.location=loc;s.camera.rotation_euler=(Vector((0,-.1,1))-s.camera.location).to_track_quat('-Z','Y').to_euler();s.frame_set(70);s.render.filepath=str(O/'shoulder-fix-qa'/f'refit-{view}-070.png');bpy.ops.render.render(write_still=True)
