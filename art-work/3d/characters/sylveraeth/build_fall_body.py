"""Independent full-body Death01 adaptation from approved reaction geometry."""
import bpy,json,math,hashlib
import numpy as np
from pathlib import Path
from mathutils import Matrix,Vector,Quaternion
W=Path(__file__).resolve().parent;BASE=W/'druid-reactions-review.blend'
bpy.ops.wm.open_mainfile(filepath=str(BASE),load_ui=False);s=bpy.data.scenes['01 Druid - Hit_Chest'];bpy.context.window.scene=s;s.frame_set(0)
body=bpy.data.objects[s['body']];rig=bpy.data.objects[s['rig']];src=bpy.data.objects['Quaternius casting source - reference only'];bob=body.parent;root=bob.parent
for sc in list(bpy.data.scenes):
 if sc!=s:bpy.data.scenes.remove(sc)
for ob in list(bpy.data.objects):
 if ob.name not in s.objects:bpy.data.objects.remove(ob,do_unlink=True)
s.name='Druid - lose hover and fall';s.use_fake_user=True
rig.animation_data_clear();bob.animation_data_clear();root.animation_data_clear();body.data.shape_keys.animation_data_clear()
bob.location=(0,0,0);root.location=(0,0,0)
for k in body.data.shape_keys.key_blocks:k.value=0
for pb in rig.pose.bones:pb.matrix_basis.identity()
src.hide_set(False);a=bpy.data.actions['Death01'];src.animation_data.action=a;src.animation_data.action_slot=a.slots[0];samples=[]
for f in range(73):
 s.frame_set(f);samples.append({p.name:p.matrix.copy() for p in src.pose.bones})
src.hide_set(True)
bpy.ops.object.select_all(action='DESELECT');rig.hide_set(False);rig.select_set(True);bpy.context.view_layer.objects.active=rig;bpy.ops.object.mode_set(mode='EDIT')
coords={
 'pelvis':((-.12,-.25,.94),(-.12,-.25,1.04),'root'),
 'thigh_r':((-.19,-.26,.91),(-.16,-.25,.49),'pelvis'),
 'calf_r':((-.16,-.25,.49),(-.095,-.045,.13),'thigh_r'),
 'foot_r':((-.095,-.045,.13),(-.07,-.025,.02),'calf_r'),
 'thigh_l':((-.055,-.26,.91),(-.065,-.33,.56),'pelvis'),
 'calf_l':((-.065,-.33,.56),(.015,-.08,.24),'thigh_l'),
 'foot_l':((.015,-.08,.24),(.025,-.04,.13),'calf_l'),
 'upperarm_l':((.025,-.21,1.27),(.135,-.22,1.12),'spine_03'),
 'lowerarm_l':((.135,-.22,1.12),(.19,-.24,1.02),'upperarm_l'),
 'hand_l':((.19,-.24,1.02),(.25,-.27,.94),'lowerarm_l'),
}
for n,(h,t,p) in coords.items():
 b=rig.data.edit_bones.new(n);b.head=h;b.tail=t;b.parent=rig.data.edit_bones[p]
rig.data.edit_bones['spine_01'].parent=rig.data.edit_bones['pelvis']
bpy.ops.object.mode_set(mode='OBJECT')
v=np.empty(len(body.data.vertices)*3,np.float32);body.data.vertices.foreach_get('co',v);v=v.reshape(-1,3);x,y,z=v.T
def smooth(a,b,x):t=np.clip((x-a)/(b-a),0,1);return t*t*(3-2*t)
def distance(n):
 b=rig.data.bones[n];h=np.array(b.head_local);d=np.array(b.tail_local)-h;t=np.clip((v-h)@d/(d@d),0,1);return np.linalg.norm(v-h-t[:,None]*d,axis=1)
names=[b.name for b in rig.data.bones];weights={n:np.zeros(len(v),np.float32) for n in names}
# Start from the validated torso/head reaction weights.
for vertex in body.data.vertices:
 for g in vertex.groups:
  n=body.vertex_groups[g.group].name
  if n in weights:weights[n][vertex.index]=g.weight
weights['pelvis']=weights['root'].copy();weights['root'][:]=0
# Anatomical volumes come from orthographic slices of this actual mesh.
legnames=['thigh_r','calf_r','foot_r','thigh_l','calf_l','foot_l'];D=np.stack([distance(n) for n in legnames],axis=1)
region=(1-smooth(.08,.115,D.min(axis=1)))*(1-smooth(.86,.98,z))
raw=1/np.maximum(D,.018)**6;raw/=raw.sum(axis=1,keepdims=True)
for n in names:weights[n]*=1-region
for i,n in enumerate(legnames):weights[n]+=region*raw[:,i]
lnames=['upperarm_l','lowerarm_l','hand_l'];LD=np.stack([distance(n) for n in lnames],axis=1)
lm=(1-smooth(.04,.075,LD.min(axis=1)))*smooth(-.005,.04,x)*(1-smooth(1.23,1.29,z))*smooth(.85,.92,z)
lw=1/np.maximum(LD,.016)**6;lw/=lw.sum(axis=1,keepdims=True)
for n in names:weights[n]*=1-lm
for i,n in enumerate(lnames):weights[n]+=lm*lw[:,i]
total=sum(weights.values())
for n in names:weights[n]/=np.maximum(total,1e-9)
for g in list(body.vertex_groups):body.vertex_groups.remove(g)
for n in names:
 g=body.vertex_groups.new(name=n);q=np.rint(weights[n]*2048).astype(int)
 for val in np.unique(q):
  if val:g.add(np.flatnonzero(q==val).tolist(),int(val)/2048,'REPLACE')
# Cloth/projection mask: preserve torso, limb surfaces and all head/hair.
torso=((x+.12)/.175)**2+((y+.25)/.145)**2
skin=(1-smooth(.98,1.30,torso))*smooth(.81,.95,z)
skin=np.maximum(skin,1-smooth(.062,.095,D.min(axis=1)))
arms=np.minimum.reduce([distance(n) for n in ['upperarm_r','lowerarm_r','hand_r',*lnames]])
skin=np.maximum(skin,1-smooth(.045,.075,arms))
skin=np.maximum(skin,smooth(1.27,1.39,z))
cape=(1-skin)*(1-smooth(1.25,1.35,z))
attr=body.data.attributes.new('Fall cape free weight','FLOAT','POINT');attr.data.foreach_set('value',cape.astype(np.float32))
np.savez(W/'fall-region-masks.npz',cape=cape,body=skin,rest=v)
rest={b.name:b.matrix_local.copy() for b in rig.data.bones};order=[]
def visit(b):
 order.append(b.name)
 for c in b.children:visit(c)
visit(rig.data.bones['root'])
ref=samples[0];calibrated={}
for n in names:
 if n=='root':calibrated[n]=rest[n].to_quaternion();continue
 calibrated[n]=rest[n].to_3x3().col[1].rotation_difference(ref[n].to_3x3().col[1])@rest[n].to_quaternion()
rig.animation_data_create();act=bpy.data.actions.new('Druid Death01 - loss of hover and anatomical fall');act.use_fake_user=True;rig.animation_data.action=act
scale=.94/src.data.bones['pelvis'].head_local.z;prev={};checks=[]
contactmask=(skin>.97)&(z<1.36)&(arms>.075)
for f in range(121):
 sf=min(72,max(0,f-15));pose=samples[sf];blend=float(smooth(0,24,sf));s.frame_set(f);world={}
 for n in order:
  b=rig.data.bones[n];pb=rig.pose.bones[n]
  if n=='root':q=rest[n].to_quaternion();h=rest[n].translation
  else:
   initial=rest[n].to_quaternion().slerp(calibrated[n],blend)
   q=pose[n].to_quaternion()@ref[n].to_quaternion().inverted()@initial
   if n=='pelvis':h=b.head_local+(pose[n].translation-ref[n].translation)*scale
   else:h=world[b.parent.name]@rest[b.parent.name].inverted()@b.head_local
  world[n]=Matrix.Translation(h)@q.to_matrix().to_4x4();kw={'parent_matrix':world[b.parent.name],'parent_matrix_local':rest[b.parent.name]} if b.parent else {}
  pb.matrix_basis=b.convert_local_to_pose(world[n],b.matrix_local,invert=True,**kw);pb.rotation_mode='QUATERNION';pb.scale=(1,1,1)
  if n not in ['root','pelvis']:pb.location=(0,0,0)
  if n in prev:pb.rotation_quaternion.make_compatible(prev[n])
  prev[n]=pb.rotation_quaternion.copy()
  for prop in ['location','rotation_quaternion']:pb.keyframe_insert(data_path=prop,frame=f)
 # Find bodily support, excluding the free cape: it must not prop up the body.
 rig.location=(0,0,0);body.location=(0,0,0);bob.location=(0,0,0);bpy.context.view_layer.update();dg=bpy.context.evaluated_depsgraph_get();ev=body.evaluated_get(dg);p=np.empty(len(v)*3,np.float32);ev.data.vertices.foreach_get('co',p);p=p.reshape(-1,3)
 low=float(p[contactmask,2].min());height=.18*(1-float(smooth(0,22,sf)));bob.location.z=height-low+.004
 bob.keyframe_insert(data_path='location',frame=f)
 checks.append({'frame':f,'source_frame':sf,'body_low_before_correction':low,'body_low_target':height+.004})
# Anatomical contact corrections: the sculpt has much longer hair and hands
# than the source mannequin. Keep the skull above ground and settle wrists
# through two-bone IK rather than lifting the whole body on cape/hair geometry.
prev={}
for f in range(121):
 s.frame_set(f);bpy.context.view_layer.update();sf=min(72,max(0,f-15));contact=float(smooth(20,40,sf))
 for n,angle in [('neck_01',.06),('Head',.30)]:
  pb=rig.pose.bones[n];b=pb.bone;parent=rig.pose.bones[b.parent.name]
  q=pb.matrix.to_quaternion();target=Quaternion((1,0,0),angle)@rig.pose.bones['spine_03'].matrix.to_quaternion()@rest['spine_03'].to_quaternion().inverted()@rest[n].to_quaternion()
  q=q.slerp(target,contact);h=parent.matrix@rest[b.parent.name].inverted()@b.head_local
  pb.matrix=Matrix.Translation(h)@q.to_matrix().to_4x4();bpy.context.view_layer.update()
 for side in ['r','l']:
  un,ln,hn=[n+'_'+side for n in ['upperarm','lowerarm','hand']];u=rig.pose.bones[un];l=rig.pose.bones[ln];h=rig.pose.bones[hn]
  shoulder=u.head.copy();elbow=l.head.copy();wrist=h.head.copy();qhand=h.matrix.to_quaternion();direction=qhand@Vector((0,1,0));flat=Vector((direction.x,direction.y,0))
  if flat.length<1e-5:flat=Vector((1 if side=='l' else -1,0,0))
  qflat=direction.rotation_difference(flat.normalized())@qhand;qhand=qhand.slerp(qflat,contact)
  floor=-bob.location.z+.085;targetw=wrist.copy();targetw.z=max(targetw.z,floor);targetw=wrist.lerp(targetw,contact)
  delta=targetw-shoulder;length=min(delta.length,u.bone.length+l.bone.length-.001);axis=delta.normalized();targetw=shoulder+axis*length
  bend=(elbow-shoulder)-axis*(elbow-shoulder).dot(axis)
  if bend.length<1e-5:bend=axis.cross(Vector((0,0,1)))
  bend.normalize();a=(u.bone.length**2-l.bone.length**2+length**2)/(2*length);height=math.sqrt(max(0,u.bone.length**2-a*a));elbownew=shoulder+axis*a+bend*height
  for pb,head,tail in [(u,shoulder,elbownew),(l,elbownew,targetw)]:
   q=pb.matrix.to_quaternion();old=q@Vector((0,1,0));new=(tail-head).normalized();q=old.rotation_difference(new)@q;pb.matrix=Matrix.Translation(head)@q.to_matrix().to_4x4();bpy.context.view_layer.update()
  h.matrix=Matrix.Translation(targetw)@qhand.to_matrix().to_4x4();bpy.context.view_layer.update()
 for n in ['neck_01','Head','upperarm_r','lowerarm_r','hand_r','upperarm_l','lowerarm_l','hand_l']:
  pb=rig.pose.bones[n];pb.scale=(1,1,1);pb.location=(0,0,0)
  if n in prev:pb.rotation_quaternion.make_compatible(prev[n])
  prev[n]=pb.rotation_quaternion.copy()
  for prop in ['location','rotation_quaternion']:pb.keyframe_insert(data_path=prop,frame=f)
for action in [act,bob.animation_data.action]:
 for l in action.layers:
  for st in l.strips:
   for bag in st.channelbags:
    for c in bag.fcurves:
     for k in c.keyframe_points:k.interpolation='LINEAR'
s.frame_start=0;s.frame_end=120;s.render.fps=30;s.timeline_markers.clear()
for name,f in [('Original hover',0),('Lose hover / Death01 begins',15),('Ground contact',40),('Stay down',87)]:s.timeline_markers.new(name,frame=f)
s['body']=body.name;s['rig']=rig.name;s['status']='Body fall draft; cape settling not yet processed';s['source_action']='Death01'
s.camera.location=(3.6,-7,3.2);s.camera.rotation_euler=(Vector((-.1,.35,.85))-s.camera.location).to_track_quat('-Z','Y').to_euler();s.camera.data.ortho_scale=3.5;s.frame_set(0)
file=W/'druid-fall-body-trial.blend';bpy.ops.wm.save_as_mainfile(filepath=str(file),compress=True)
(W/'fall-body-build.json').write_text(json.dumps({'sha256':hashlib.sha256(file.read_bytes()).hexdigest(),'source':'Quaternius Death01 CC0, original frames 0-72','status':'body trial only, cloth pending','frames':checks},indent=2))
