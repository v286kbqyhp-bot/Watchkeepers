"""Settle existing animation foot contacts with constant-length two-bone IK."""
import bpy,json,math
import numpy as np
from pathlib import Path
from mathutils import Vector,Matrix
W=Path(__file__).resolve().parent
bpy.ops.wm.open_mainfile(filepath=str(W/'elf-defeat-body-review.blend'),load_ui=False);s=bpy.context.scene;rig=bpy.data.objects['Elf Quaternius fitted rig'];boots=bpy.data.objects['Boat'];rest={b.name:b.matrix_local.copy() for b in rig.data.bones}
base=[]
for f in range(73):
 s.frame_set(f);bpy.context.view_layer.update();base.append({'q':{b.name:b.matrix.to_quaternion().copy() for b in rig.pose.bones},'root':rig.pose.bones['root'].head.copy(),'pelvis':rig.pose.bones['pelvis'].head.copy(),'z':rig.location.z})
rig.animation_data_clear();rig.animation_data_create();a=bpy.data.actions.new('Elf Defeat - fitted and settled');a.use_fake_user=True;rig.animation_data.action=a
regions={side:np.array([v.index for v in boots.data.vertices if v.co.x*(1 if side=='l' else -1)>0]) for side in ['l','r']}
def apply(q,fr):
 world={}
 for pb in rig.pose.bones:
  b=pb.bone;n=b.name;h=fr[n] if n in ['root','pelvis'] else world[b.parent.name]@b.parent.matrix_local.inverted()@b.head_local;m=Matrix.Translation(h)@q[n].to_matrix().to_4x4();world[n]=m
  kw={'parent_matrix':world[b.parent.name],'parent_matrix_local':b.parent.matrix_local} if b.parent else {}
  pb.matrix_basis=b.convert_local_to_pose(m,b.matrix_local,invert=True,**kw);pb.rotation_mode='QUATERNION';pb.scale=(1,1,1)
 bpy.context.view_layer.update();return world
def points():
 ev=boots.evaluated_get(bpy.context.evaluated_depsgraph_get());v=np.array([v.co[:] for v in ev.data.vertices]);m=np.array(ev.matrix_world);return v@m[:3,:3].T+m[:3,3]
def solve(q,w,side,goal):
 upper='thigh_'+side;lower='calf_'+side;end='foot_'+side;S=w[upper].translation;u=(goal-S).normalized();l1=(rest[lower].translation-rest[upper].translation).length;l2=(rest[end].translation-rest[lower].translation).length;d=max(abs(l1-l2)+1e-5,min((goal-S).length,l1+l2-1e-5));T=S+u*d;x=(l1*l1-l2*l2+d*d)/(2*d);p=w[lower].translation-S;p-=u*p.dot(u);p.normalize();E=S+u*x+p*math.sqrt(max(0,l1*l1-x*x))
 for n,direction in [(upper,E-S),(lower,T-E)]:q[n]=q[n].to_matrix().col[1].rotation_difference(direction)@q[n]
prev={};report=[]
for f,fr in enumerate(base):
 s.frame_set(f);rig.location=(0,0,fr['z']);q={n:v.copy() for n,v in fr['q'].items()};w=apply(q,fr);t=max(0,min(1,(f-43)/20));t=t*t*(3-2*t)
 for it in range(3):
  v=points()
  for side in ['l','r']:
   gap=float(v[regions[side],2].min())-.002
   if t and abs(gap)>.0001:
    goal=w['foot_'+side].translation.copy();goal.z-=gap*t;solve(q,w,side,goal);w=apply(q,fr)
 v=points();report.append({'frame':f,'left_heel_min_z':float(v[regions['l'],2].min()),'right_heel_min_z':float(v[regions['r'],2].min())})
 for pb in rig.pose.bones:
  if pb.name in prev:pb.rotation_quaternion.make_compatible(prev[pb.name])
  prev[pb.name]=pb.rotation_quaternion.copy()
  for prop in ['location','rotation_quaternion']:pb.keyframe_insert(data_path=prop,frame=f)
 rig.keyframe_insert(data_path='location',frame=f)
for l in a.layers:
 for st in l.strips:
  for bag in st.channelbags:
   for c in bag.fcurves:
    for k in c.keyframe_points:k.interpolation='LINEAR'
s.frame_set(0);bpy.ops.wm.save_as_mainfile(filepath=str(W/'elf-defeat-grounded.blend'),compress=True);(W/'defeat-contact-report.json').write_text(json.dumps(report,indent=2))
