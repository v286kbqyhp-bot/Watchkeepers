"""Anatomical contact cleanup on the calibrated source animation; no limb scaling."""
import bpy,json,math
import numpy as np
from pathlib import Path
from mathutils import Matrix,Vector
R=Path(__file__).resolve().parents[4];W=R/'art-work/3d/characters/rafa-durand-goblin';O=R/'art-work/2d/characters/rafa-durand-goblin/ground-review';O.mkdir(parents=True,exist_ok=True)
bpy.ops.wm.open_mainfile(filepath=str(W/'goblin-defeat-repaired.blend'),load_ui=False)
s=bpy.context.scene;rig=bpy.data.objects['rafa-durand-goblin fitted rig'];body=bpy.data.objects['GOBLIN'];rest={b.name:b.matrix_local.copy() for b in rig.data.bones}
coords=np.array([v.co[:] for v in body.data.vertices]);ids=np.array(json.loads(Path(__file__).with_name('goblin-original-components.json').read_text())['indices']['2396'])
core=ids[(np.abs(coords[ids,0])<.12)&(coords[ids,2]>1.05)&(coords[ids,2]<1.50)]
head_ids=ids[(coords[ids,2]>1.64)&(np.abs(coords[ids,0])<.12)]
regions={}
for side in ['l','r']:
 for part,ns in [('arm',['upperarm_'+side,'lowerarm_'+side,'hand_'+side]),('foot',['foot_'+side,'ball_'+side])]:
  gi={body.vertex_groups[n].index for n in ns};regions[part+side]=np.array([i for i in ids if sum(g.weight for g in body.data.vertices[i].groups if g.group in gi)>.65])
base=[]
for f in range(73):
 s.frame_set(f);bpy.context.view_layer.update();base.append({'q':{b.name:b.matrix.to_quaternion().copy() for b in rig.pose.bones},'root':rig.pose.bones['root'].head.copy(),'pelvis':rig.pose.bones['pelvis'].head.copy(),'z':rig.location.z})
rig.animation_data_clear();rig.animation_data_create();a=bpy.data.actions.new('Goblin Defeat - calibrated and grounded');a.use_fake_user=True;rig.animation_data.action=a

def apply(q,frame):
 world={}
 for pb in rig.pose.bones:
  b=pb.bone;n=b.name
  h=frame[n] if n in ['root','pelvis'] else world[b.parent.name]@b.parent.matrix_local.inverted()@b.head_local
  m=Matrix.Translation(h)@q[n].to_matrix().to_4x4();world[n]=m
  kw={'parent_matrix':world[b.parent.name],'parent_matrix_local':b.parent.matrix_local} if b.parent else {}
  pb.matrix_basis=b.convert_local_to_pose(m,b.matrix_local,invert=True,**kw);pb.rotation_mode='QUATERNION';pb.scale=(1,1,1)
 bpy.context.view_layer.update()
 return world

def points():
 ev=body.evaluated_get(bpy.context.evaluated_depsgraph_get());v=np.empty(len(ev.data.vertices)*3,dtype=np.float32);ev.data.vertices.foreach_get('co',v);v=v.reshape(-1,3);m=np.array(ev.matrix_world);return v@m[:3,:3].T+m[:3,3]

def solve(q,world,upper,lower,end,goal,pole):
 S=world[upper].translation;T=goal;dvec=T-S;d=dvec.length;u=dvec.normalized();l1=(rest[lower].translation-rest[upper].translation).length;l2=(rest[end].translation-rest[lower].translation).length
 d=max(abs(l1-l2)+.00001,min(d,l1+l2-.00001));T=S+u*d
 along=(l1*l1-l2*l2+d*d)/(2*d);height=math.sqrt(max(0,l1*l1-along*along));p=pole-S;p=p-u*p.dot(u)
 if p.length<1e-6:p=Vector((0,0,1))-u*u.z
 p.normalize();E=S+u*along+p*height
 for n,dr in [(upper,E-S),(lower,T-E)]:q[n]=q[n].to_matrix().col[1].rotation_difference(dr)@q[n]

reports=[];prev={}
for f,fr in enumerate(base):
 s.frame_set(f);q={n:v.copy() for n,v in fr['q'].items()};rig.location=(0,0,fr['z']);world=apply(q,fr);v=points()
 t=max(0,min(1,(f-26)/9));t=t*t*(3-2*t)
 rig.location.z-=float(v[core,2].min())*t
 settle=max(0,min(1,(f-36)/16));settle=settle*settle*(3-2*settle)
 if settle>0:
  for side in ['l','r']:
   world=apply(q,fr);upper='upperarm_'+side;lower='lowerarm_'+side;end='hand_'+side
   goal=world[end].translation.copy();pole=world[lower].translation.copy()
   goal.z=goal.z*(1-settle)+(.065-rig.location.z)*settle
   pole.z=pole.z*(1-settle)+(.09-rig.location.z)*settle
   pole.x+=.10*settle*(1 if side=='l' else -1)
   solve(q,world,upper,lower,end,goal,pole)
 # Floor-aware arm and ankle targets, with original elbow/knee pole direction preserved.
 for it in range(5):
  world=apply(q,fr);v=points()
  for side in ['l','r']:
   low=float(v[regions['arm'+side],2].min())
   if low<.002 and t>0:
    upper='upperarm_'+side;lower='lowerarm_'+side;end='hand_'+side
    goal=world[end].translation.copy();pole=world[lower].translation.copy();lift=min(.06,.004-low)
    goal.z=max(goal.z+lift,.055-rig.location.z);pole.z=max(pole.z+lift,.075-rig.location.z)
    solve(q,world,upper,lower,end,goal,pole);world=apply(q,fr)
   low=float(v[regions['foot'+side],2].min())
   if low<.001 and t>0:
    upper='thigh_'+side;lower='calf_'+side;end='foot_'+side
    goal=world[end].translation.copy();pole=world[lower].translation.copy();goal.z+=.002-low
    solve(q,world,upper,lower,end,goal,pole);world=apply(q,fr)
 # Let the occiput settle after the impact; preserve the head's source orientation.
 for _ in range(3):
  world=apply(q,fr);v=points();gap=float(v[head_ids,2].min())-.007
  if gap<=.001 or settle<=0:break
  goal=world['Head'].translation.copy();goal.z-=gap*settle
  neck_direction=goal-world['neck_01'].translation
  q['neck_01']=q['neck_01'].to_matrix().col[1].rotation_difference(neck_direction)@q['neck_01']
 world=apply(q,fr);v=points();reports.append({'frame':f,'core_min_z':float(v[core,2].min()),'skin_min_z':float(v[ids,2].min()),'root_z':rig.location.z})
 for pb in rig.pose.bones:
  if pb.name in prev:pb.rotation_quaternion.make_compatible(prev[pb.name])
  prev[pb.name]=pb.rotation_quaternion.copy()
  for prop in ['rotation_quaternion','location']:pb.keyframe_insert(data_path=prop,frame=f)
 rig.keyframe_insert(data_path='location',frame=f)
for l in a.layers:
 for st in l.strips:
  for bag in st.channelbags:
   for c in bag.fcurves:
    for k in c.keyframe_points:k.interpolation='LINEAR'
s.frame_set(0);s['status']='Goblin ground-contact correction; pending review';bpy.ops.wm.save_as_mainfile(filepath=str(W/'goblin-grounded-review.blend'),compress=True)
(W/'ground-cleanup-report.json').write_text(json.dumps(reports,indent=2))
for view,loc in {'front45':(-4,-4,2.4),'left':(-6,.4,1.2),'back45':(4,4,2.4)}.items():
 s.camera.location=loc;s.camera.rotation_euler=(Vector((0,.4,.75))-s.camera.location).to_track_quat('-Z','Y').to_euler()
 for f in [18,30,36,54,72]:
  s.frame_set(f);s.render.filepath=str(O/f'{view}-{f:03}.png');bpy.ops.render.render(write_still=True)
print('GROUND CLEANUP COMPLETE',flush=True)
