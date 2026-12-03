"""Limit thoracic twist, solve arm swing in the parent frame, and match accessory skinning."""
import bpy,math,json,hashlib,numpy as np
from mathutils import Quaternion,Matrix,Vector
from pathlib import Path
W=Path(__file__).resolve().parent;bpy.ops.wm.open_mainfile(filepath=str(W/'goblin-sword-arm-trial.blend'),load_ui=False);s=bpy.context.scene;r=bpy.data.objects['rafa-durand-goblin fitted rig'];o=bpy.data.objects['GOBLIN'];rest={b.name:b.matrix_local.copy() for b in r.data.bones};cache=[]
for f in range(101):
 s.frame_set(f);bpy.context.view_layer.update();cache.append(({p.name:p.matrix.copy() for p in r.pose.bones},{p.name:p.matrix_basis.copy() for p in r.pose.bones},r.location.copy()))
r.animation_data_clear();r.animation_data_create();action=bpy.data.actions.new('Goblin Sword - anatomical torso and arm swing');r.animation_data.action=action;action.use_fake_user=True;prev={};twists=[]
for f,(original,basis,loc) in enumerate(cache):
 s.frame_set(f);r.location=loc;world={}
 for p in r.pose.bones:
  b=p.bone;n=b.name;q=original[n].to_quaternion()
  if n=='spine_03':
   l=basis[n].to_quaternion();tw=Quaternion((l.w,0,l.y,0));tw.normalize();swing=l@tw.inverted();ang=2*math.atan2(tw.y,tw.w);ang=(ang+math.pi)%(2*math.pi)-math.pi;lim=.48*math.tanh(ang/.48);l=swing@Quaternion((0,1,0),lim);q=world[b.parent.name].to_quaternion()@rest[b.parent.name].to_quaternion().inverted()@rest[n].to_quaternion()@l;twists.append([f,ang,lim])
  if n.startswith(('upperarm','lowerarm')):
   base=world[b.parent.name].to_quaternion()@rest[b.parent.name].to_quaternion().inverted()@rest[n].to_quaternion();q=(base@Vector((0,1,0))).rotation_difference(q@Vector((0,1,0)))@base
  if n.startswith('clavicle'):q=world[b.parent.name].to_quaternion()@rest[b.parent.name].to_quaternion().inverted()@rest[n].to_quaternion()
  h=original[n].translation if n in ['root','pelvis'] else world[b.parent.name]@b.parent.matrix_local.inverted()@b.head_local
  M=Matrix.Translation(h)@q.to_matrix().to_4x4();world[n]=M;kw={'parent_matrix':world[b.parent.name],'parent_matrix_local':b.parent.matrix_local} if b.parent else {};p.matrix_basis=b.convert_local_to_pose(M,b.matrix_local,invert=True,**kw);p.rotation_mode='QUATERNION';p.scale=(1,1,1)
  if n in prev:p.rotation_quaternion.make_compatible(prev[n])
  prev[n]=p.rotation_quaternion.copy()
  for prop in ['location','rotation_quaternion']:p.keyframe_insert(data_path=prop,frame=f)
 r.keyframe_insert(data_path='location',frame=f)
for l in action.layers:
 for st in l.strips:
  for bag in st.channelbags:
   for c in bag.fcurves:
    for k in c.keyframe_points:k.interpolation='LINEAR'
    c.modifiers.new('CYCLES')
# Existing separate straps follow the same elbow/wrist blend as the adjacent skin.
adj=[[] for _ in o.data.vertices]
for e in o.data.edges:
 a,b=e.vertices;adj[a].append(b);adj[b].append(a)
seen=set();cs=[]
for i in range(len(adj)):
 if i in seen:continue
 todo=[i];seen.add(i);c=[]
 while todo:
  j=todo.pop();c.append(j)
  for k in adj[j]:
   if k not in seen:seen.add(k);todo.append(k)
 cs.append(c)
skin=max(cs,key=len)
def sm(t):t=max(0,min(1,t));return t*t*(3-2*t)
parts=[]
for c in cs:
 if c is skin:continue
 center=np.array([o.data.vertices[i].co[:] for i in c]).mean(0);x,y,z=center
 if abs(x)<.17 or not 1.02<z<1.55:continue
 side='l' if x>0 else 'r'
 for i in c:
  z=o.data.vertices[i].co.z
  if z>1.34:d={'upperarm_'+side:1}
  elif z>1.27:
   t=sm((z-1.27)/.07);d={'upperarm_'+side:t,'lowerarm_'+side:1-t}
  elif z>1.145:d={'lowerarm_'+side:1}
  elif z>1.08:
   t=sm((z-1.08)/.065);d={'lowerarm_'+side:t,'hand_'+side:1-t}
  else:d={'hand_'+side:1}
  for vg in o.vertex_groups:vg.remove([i])
  for n,w in d.items():
   if w>1e-8:o.vertex_groups[n].add([i],w,'REPLACE')
 parts.append(len(c))
# Keep the skull and lower jaw rigid without dragging the upper trapezius into Head.
for i in skin:
 v=o.data.vertices[i];x,y,z=v.co
 if z<=1.55:continue
 if z<1.61:
  t=sm((z-1.55)/.06);d={'spine_03':1-t,'neck_01':t}
 else:
  t=sm((z-1.61)/.06);d={'neck_01':1-t,'Head':t}
 jaw=sm((z-1.62)/.015)*(1-sm((y+.055)/.025))
 skull=sm((z-1.65)/.015);t=max(jaw,skull)
 d={n:w*(1-t) for n,w in d.items()};d['Head']=d.get('Head',0)+t
 for vg in o.vertex_groups:vg.remove([i])
 for n,w in d.items():
  if w>1e-8:o.vertex_groups[n].add([i],w,'REPLACE')
s.frame_set(0);s.frame_start=0;s.frame_end=99;s.camera.location=(-4,-6,2.4);s.camera.rotation_euler=(Vector((0,-.05,1.0))-s.camera.location).to_track_quat('-Z','Y').to_euler();s.camera.data.ortho_scale=2.9;s['status']='Structure corrected candidate; multi-angle review pending';file=W/'goblin-sword-structure-fixed-review.blend';bpy.ops.wm.save_as_mainfile(filepath=str(file),compress=True)
(W/'sword-structure-report.json').write_text(json.dumps({'sha256':hashlib.sha256(file.read_bytes()).hexdigest(),'twist_limit_radians':.48,'torso_twists':twists,'arm_roll':'minimal swing in parent anatomical frame','accessory_components_reweighted':len(parts),'geometry':'original mesh retained','status':'candidate pending visual audit'},indent=2))
s.render.resolution_x=s.render.resolution_y=900;s.cycles.samples=10;s.render.use_persistent_data=False
for view,loc in {'user':(-6,-4,2.3),'front':(0,-7,1.35),'back':(0,7,1.35)}.items():
 s.camera.location=loc;s.camera.rotation_euler=(Vector((0,-.05,1.1))-s.camera.location).to_track_quat('-Z','Y').to_euler();s.camera.data.ortho_scale=2.1;s.frame_set(36);s.render.filepath=str(W/f'structure-{view}-036.png');bpy.ops.render.render(write_still=True)
