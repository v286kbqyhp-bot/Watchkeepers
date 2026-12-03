import bpy,json,math,hashlib,bmesh
from mathutils.kdtree import KDTree
import numpy as np
from pathlib import Path
from mathutils import Matrix,Vector,Quaternion
O=Path(__file__).resolve().parent;ROOT=O.parents[4];SRC=ROOT/'art-library/sources/3d/animations/kevin-human-archer-free/original'
bpy.ops.wm.open_mainfile(filepath=str(O.parent/'goblin-walk-review.blend'),load_ui=False)
s=bpy.context.scene;s.frame_set(0);tgt=bpy.data.objects['rafa-durand-goblin fitted rig'];base={p.name:p.matrix.copy() for p in tgt.pose.bones};rig_location=tgt.location.copy()
with bpy.data.libraries.load(str(O.parent/'goblin-idle-review.blend'),link=False) as (src,dst):dst.objects=['rafa-durand-goblin fitted rig']
stance=dst.objects[0];s.collection.objects.link(stance);s.frame_set(0);bpy.context.view_layer.update();base={p.name:p.matrix.copy() for p in stance.pose.bones};rig_location=stance.location.copy();bpy.data.objects.remove(stance,do_unlink=True)
for ob in list(s.objects):
 if ob.type=='ARMATURE' and ob!=tgt:ob.hide_render=True;ob.hide_set(True)
 if ob.name=='SWORD':ob.hide_render=True;ob.hide_set(True)
s.name='Goblin - Archery body trial';tgt.animation_data_clear();tgt.location=rig_location
rest={b.name:b.matrix_local.copy() for b in tgt.data.bones};fixed={n for n in base if n in ['root','pelvis'] or n.startswith(('thigh_','calf_','foot_','ball_'))}
# Solve skin weights on the existing fitted bones. Preserve rigid ornaments and approved legs.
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
 if any(b.name.startswith(x) for x in ['index','middle','ring','pinky','thumb']) or 'leaf' in b.name:b.use_deform=False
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

rigs={};samples={};source_actions={}
for clip in ['Load','Hold','Release']:
 before=set(bpy.data.objects)
 bpy.ops.import_scene.fbx(filepath=str(SRC/f'Animations/Male/Combat/Bow/HumanM@BowShot01 - {clip}.fbx'))
 rig=next(o for o in set(bpy.data.objects)-before if o.type=='ARMATURE')
 rig.name='Kevin original male '+clip
 act=rig.animation_data.action;act.name='Kevin HumanM BowShot01 '+clip;act.use_fake_user=True
 fps=s.render.fps/s.render.fps_base
 start,end=act.frame_range
 count=round((end-start)*30/fps)
 seq=[]
 for i in range(count+1):
  f=start+(end-start)*i/count;s.frame_set(int(f),subframe=f-int(f));bpy.context.view_layer.update()
  axis=rig.matrix_world.to_quaternion()
  unit_scale=rig.pose.bones['B-root'].matrix.to_scale().x
  # FBX has an animated 100x root plus a 90-degree object axis conversion.
  # Normalize both once before taking deltas against the centimeter Z-up rest rig.
  seq.append({b.name:Matrix.Translation(axis@b.matrix.translation/unit_scale)@(axis@b.matrix.to_quaternion()).to_matrix().to_4x4() for b in rig.pose.bones})
 samples[clip]=seq;rigs[clip]=rig;source_actions[clip]={'frames':[start,end],'import_fps':fps,'resampled_30fps_frames':count}
 rig.hide_render=True;rig.hide_set(True)
source=rigs['Hold'];sr={b.name:b.matrix_local.copy() for b in source.data.bones}
mp={'pelvis':'B-hips','spine_01':'B-spine','spine_03':'B-chest','neck_01':'B-neck','Head':'B-head','root':'B-root'}
for side,S in [('l','L'),('r','R')]:
 for tn,sn in [('clavicle','shoulder'),('upperarm','upperArm'),('lowerarm','forearm'),('hand','hand'),('thigh','thigh'),('calf','shin'),('foot','foot'),('ball','toe')]:mp[f'{tn}_{side}']=f'B-{sn}.{S}'
 for f,sf in [('index','indexFinger'),('middle','middleFinger'),('ring','ringFinger'),('pinky','pinky'),('thumb','thumb')]:
  for i in range(1,4):mp[f'{f}_{i:02d}_{side}']=f'B-{sf}{i:02d}.{S}'
# Minimal swing aligns the fitted goblin pose limb direction to the source T-pose;
# preserve target roll through this change of reference, rather than copying foreign bone axes.
correction={}
for n,sn in mp.items():
 b=tgt.data.bones[n]
 q=rest[n].to_quaternion()
 if n.startswith(('upperarm','lowerarm','hand','index','middle','ring','pinky','thumb')):
  td=(b.tail_local-b.head_local).normalized()
  sb=source.data.bones[sn];sd=(sb.tail_local-sb.head_local).normalized()
  q=td.rotation_difference(sd)@q
 correction[n]=sr[sn].to_quaternion().inverted()@q
# Join original segments at their matching endpoints. Repeat authored Hold cycle twice.
timeline=[];segments=[]
for clip in ['Load','Hold','Hold','Release']:
 start=len(timeline);timeline+=samples[clip][:-1];segments.append({'clip':clip,'start':start,'end':len(timeline)})
timeline.append(samples['Release'][-1])
# Release and Load are separate authored clips, not a seamless full-cycle animation.
# Add a 16-frame review recovery between their endpoint poses; preserve bone lengths.
endpose=timeline[-1];startpose=timeline[0];recovery_start=len(timeline)-1
for i in range(1,17):
 u=i/16;u=u*u*(3-2*u);ps={}
 for b in source.data.bones:
  n=b.name;q=endpose[n].to_quaternion().slerp(startpose[n].to_quaternion(),u)
  if n in ['B-root','B-hips']:head=endpose[n].translation.lerp(startpose[n].translation,u)
  else:head=ps[b.parent.name]@sr[b.parent.name].inverted()@b.head_local
  ps[n]=Matrix.Translation(head)@q.to_matrix().to_4x4()
 timeline.append(ps)
segments.append({'clip':'Recovery - adapted blend','start':recovery_start,'end':len(timeline)-1})
# Match the authored sideways archery stance before transferring the upper body.
# Previously a forward-facing pelvis beneath a 90-degree chest twisted the torso.
pelvis_delta=timeline[35]['B-hips'].to_quaternion()@sr['B-hips'].to_quaternion().inverted()
yaw=pelvis_delta.to_euler('XYZ').z
pivot=rest['pelvis'].translation
stance_turn=Matrix.Translation(pivot)@Matrix.Rotation(yaw,4,'Z')@Matrix.Translation(-pivot)
base={n:stance_turn@m for n,m in base.items()}
print('STANCE YAW',math.degrees(yaw),flush=True)
action=bpy.data.actions.new('Goblin Kevin Male - Load Hold Release');action.use_fake_user=True
tgt.animation_data_create();tgt.animation_data.action=action
s.render.fps=30;s.render.fps_base=1
prev={};pose_cache=[]
for f,pose in enumerate(timeline):
 s.frame_set(f);desired={}
 for pb in tgt.pose.bones:
  b=pb.bone;n=b.name
  if n in fixed:
   q=base[n].to_quaternion();head=base[n].translation
  elif n.startswith('clavicle'):
   q=desired[b.parent.name].to_quaternion()@rest[b.parent.name].to_quaternion().inverted()@rest[n].to_quaternion();head=desired[b.parent.name]@b.parent.matrix_local.inverted()@b.head_local
  elif n=='spine_02':
   qa=pose['B-spine'].to_quaternion()@sr['B-spine'].to_quaternion().inverted()
   qb=pose['B-chest'].to_quaternion()@sr['B-chest'].to_quaternion().inverted()
   q=qa.slerp(qb,.5)@rest[n].to_quaternion();head=desired[b.parent.name]@b.parent.matrix_local.inverted()@b.head_local
  elif n in mp:
   sn=mp[n];q=pose[sn].to_quaternion()@correction[n]
   if n=='pelvis':head=b.head_local+(pose[sn].translation-sr[sn].translation)*(.94/96.771)
   else:head=desired[b.parent.name]@b.parent.matrix_local.inverted()@b.head_local
  else:
   desired[n]=desired[b.parent.name]@b.parent.matrix_local.inverted()@b.matrix_local
   pb.matrix_basis=Matrix.Identity(4);continue
  if n.startswith(('upperarm','lowerarm')):
   anatomical=desired[b.parent.name].to_quaternion()@rest[b.parent.name].to_quaternion().inverted()@rest[n].to_quaternion()
   q=(anatomical@Vector((0,1,0))).rotation_difference(q@Vector((0,1,0)))@anatomical
  M=Matrix.Translation(head)@q.to_matrix().to_4x4();desired[n]=M
  kwargs={'parent_matrix':desired[b.parent.name],'parent_matrix_local':b.parent.matrix_local} if b.parent else {}
  pb.matrix_basis=b.convert_local_to_pose(M,b.matrix_local,invert=True,**kwargs)
  pb.rotation_mode='QUATERNION';pb.scale=(1,1,1)
  # Keep exact matrix-derived translations, no foreign root scaling.
  if n in prev:pb.rotation_quaternion.make_compatible(prev[n])
  prev[n]=pb.rotation_quaternion.copy()
  for prop in ['location','rotation_quaternion']:pb.keyframe_insert(data_path=prop,frame=f)
 tgt.location=rig_location;tgt.keyframe_insert(data_path='location',frame=f)
 bpy.context.view_layer.update()
 pose_cache.append({b.name:(tgt.matrix_world@b.matrix).copy() for b in tgt.pose.bones})
for layer in action.layers:
 for strip in layer.strips:
  for bag in strip.channelbags:
   for c in bag.fcurves:
    for k in c.keyframe_points:k.interpolation='LINEAR'

s.frame_start=0;s.frame_end=len(timeline)-2;s.render.fps=30
s.frame_set(35)
for im in bpy.data.images:
 if im.size[0]>1024:im.scale(1024,1024)
 if im.size[0]>0:im.pack()
bpy.ops.wm.save_as_mainfile(filepath=str(O/'goblin-archery-body-trial.blend'),compress=True)
(O/'body-motion.json').write_text(json.dumps({'segments':segments,'frames':len(timeline),'source_actions':source_actions},indent=2))
