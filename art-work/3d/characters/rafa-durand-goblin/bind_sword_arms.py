import bpy,numpy as np
from pathlib import Path
from mathutils import Vector
W=Path(__file__).resolve().parent;bpy.ops.wm.open_mainfile(filepath=str(W/'goblin-sword-ribcage-trial.blend'),load_ui=False);s=bpy.context.scene;o=bpy.data.objects['GOBLIN'];r=bpy.data.objects['rafa-durand-goblin fitted rig']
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
for i in skin:
 v=o.data.vertices[i];x,y,z=v.co
 if abs(x)<.13 or z<.94 or z>1.6:continue
 shoulder=sm((z-1.44)/.075);inner=.17-.035*shoulder;span=.018+.072*shoulder;inner=max(inner,.225) if z<1.22 else inner;span=.015 if z<1.22 else span;blend=sm((abs(x)-inner)/span);side='l' if x>0 else 'r'
 if z>1.34:target={'upperarm_'+side:1}
 elif z>1.27:
  t=sm((z-1.27)/.07);target={'upperarm_'+side:t,'lowerarm_'+side:1-t}
 elif z>1.145:target={'lowerarm_'+side:1}
 elif z>1.08:
  t=sm((z-1.08)/.065);target={'lowerarm_'+side:t,'hand_'+side:1-t}
 else:target={'hand_'+side:1}
 d={o.vertex_groups[g.group].name:g.weight*(1-blend) for g in v.groups}
 for n,w in target.items():d[n]=d.get(n,0)+w*blend
 for vg in o.vertex_groups:vg.remove([i])
 for n,w in d.items():
  if w>1e-8:o.vertex_groups[n].add([i],w,'REPLACE')
s.render.resolution_x=s.render.resolution_y=900;s.cycles.samples=10;s.render.use_persistent_data=False
for view,loc in {'user':(-6,-4,2.3),'front':(0,-7,1.3),'back':(0,7,1.3)}.items():
 s.camera.location=loc;s.camera.rotation_euler=(Vector((0,-.05,1.1))-s.camera.location).to_track_quat('-Z','Y').to_euler();s.camera.data.ortho_scale=2.1;s.frame_set(36);s.render.filepath='/tmp/goblin-arm-'+view+'.png';bpy.ops.render.render(write_still=True)
s.frame_set(0);bpy.ops.wm.save_as_mainfile(filepath=str(W/'goblin-sword-arm-trial.blend'),compress=True)
