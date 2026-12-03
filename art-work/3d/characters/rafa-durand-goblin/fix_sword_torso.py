"""Repair arm-weight leakage into the goblin torso; preserve original geometry and face."""
import bpy,json,numpy as np,hashlib
from pathlib import Path
from mathutils import Vector
W=Path(__file__).resolve().parent;bpy.ops.wm.open_mainfile(filepath=str(W/'goblin-sword-review.blend'),load_ui=False);s=bpy.context.scene;r=bpy.data.objects['rafa-durand-goblin fitted rig'];ob=bpy.data.objects['GOBLIN'];s.frame_set(0)
adj=[[] for _ in ob.data.vertices]
for e in ob.data.edges:
 a,b=e.vertices;adj[a].append(b);adj[b].append(a)
seen=set();components=[]
for i in range(len(adj)):
 if i in seen:continue
 todo=[i];seen.add(i);c=[]
 while todo:
  j=todo.pop();c.append(j)
  for k in adj[j]:
   if k not in seen:seen.add(k);todo.append(k)
 components.append(c)
skin=max(components,key=len);skinset=set(skin)
def smooth(t):t=max(0,min(1,t));return t*t*(3-2*t)
def weights(i):return {ob.vertex_groups[g.group].name:g.weight for g in ob.data.vertices[i].groups if g.weight>1e-9}
def setweights(i,d):
 for vg in ob.vertex_groups:vg.remove([i])
 total=sum(d.values())
 for n,w in d.items():
  if w>1e-9:ob.vertex_groups[n].add([i],w/total,'REPLACE')
def torso(z):
 anchors=[(1.13,'pelvis'),(1.23,'spine_01'),(1.34,'spine_02'),(1.46,'spine_03'),(1.58,'neck_01')]
 if z<=anchors[0][0]:return {anchors[0][1]:1}
 if z>=anchors[-1][0]:return {anchors[-1][1]:1}
 for (a,n),(b,m) in zip(anchors,anchors[1:]):
  if a<=z<=b:
   t=smooth((z-a)/(b-a));return {n:1-t,m:t}
changes=[]
for i in skin:
 v=ob.data.vertices[i];x,y,z=v.co
 if z<1.16 or z>1.58:continue
 # Central torso excludes the neighboring arms; shoulders transition to their existing weights.
 width=.12 if z<1.34 else .12+.02*smooth((z-1.34)/.13)
 influence=(1-smooth((abs(x)-width)/.065))*smooth((z-1.16)/.07)*(1-smooth((z-1.52)/.06))
 if influence<=0:continue
 old=weights(i);target=torso(z);new={n:w*(1-influence) for n,w in old.items()}
 for n,w in target.items():new[n]=new.get(n,0)+w*influence
 setweights(i,new);changes.append(i)
# Assign each disconnected arm accessory to the anatomical bone segment, not a generic z cutoff.
def distance(p,b):
 a=b.head_local;v=b.tail_local-a;t=max(0,min(1,(p-a).dot(v)/v.length_squared));return (p-a-v*t).length
parts=[]
for c in components:
 if c is skin:continue
 vs=np.array([ob.data.vertices[i].co[:] for i in c]);center=Vector(vs.mean(0));x,y,z=center
 if abs(x)<.17 or not 1.02<z<1.49:continue
 side='l' if x>0 else 'r';names=['upperarm_'+side,'lowerarm_'+side,'hand_'+side];n=min(names,key=lambda n:distance(center,r.data.bones[n]))
 for i in c:setweights(i,{n:1})
 parts.append({'vertices':len(c),'center':list(center),'bone':n})
s['status']='Torso and accessory weight correction trial; NOT approved';s.frame_set(0)
file=W/'goblin-sword-torso-review.blend';bpy.ops.wm.save_as_mainfile(filepath=str(file),compress=True)
(W/'sword-torso-report.json').write_text(json.dumps({'sha256':hashlib.sha256(file.read_bytes()).hexdigest(),'skin_vertices_reweighted':len(changes),'accessories':parts,'status':'trial pending close-up comparison','geometry':'unchanged','head_above_1_58':'weights unchanged'},indent=2))
s.render.resolution_x=s.render.resolution_y=800;s.render.resolution_percentage=100;s.cycles.samples=10;s.render.use_persistent_data=False
for view,loc in {'user-angle':(-6,-4,2.3),'front':(0,-7,1.35),'back':(0,7,1.35)}.items():
 target=Vector((0,-.05,1.14));s.camera.location=loc;s.camera.rotation_euler=(target-s.camera.location).to_track_quat('-Z','Y').to_euler();s.camera.data.ortho_scale=1.95
 for f in [0,36]:
  s.frame_set(f);s.render.filepath=str(W/f'torso-trial-{view}-{f:03}.png');bpy.ops.render.render(write_still=True)
