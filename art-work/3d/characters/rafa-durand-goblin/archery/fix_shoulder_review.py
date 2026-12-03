"""Rejected archery revision: restrict shoulder blend to anatomical joint region."""
import bpy,json,hashlib
from pathlib import Path
from mathutils import Vector
O=Path(__file__).resolve().parent;src=O/'goblin-archery-low-memory-review.blend';bpy.ops.wm.open_mainfile(filepath=str(src));s=bpy.context.scene;o=bpy.data.objects['GOBLIN']
adj=[[] for _ in o.data.vertices]
for e in o.data.edges:
 a,b=e.vertices;adj[a].append(b);adj[b].append(a)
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
def sm(a,b,x):x=max(0,min(1,(x-a)/(b-a)));return x*x*(3-2*x)
count=0
for i in skin:
 v=o.data.vertices[i];x,y,z=v.co
 if not 1.36<z<1.61:continue
 side='l' if x>=0 else 'r';arm=sm(.15,.225,abs(x))*(1-sm(1.49,1.60,z));neck=sm(1.55,1.61,z)
 new={'upperarm_'+side:arm,'spine_03':(1-arm)*(1-neck),'neck_01':(1-arm)*neck};fade=sm(1.36,1.40,z)*(1-sm(1.59,1.61,z));d={o.vertex_groups[g.group].name:g.weight*(1-fade) for g in v.groups}
 for n,w in new.items():d[n]=d.get(n,0)+w*fade
 for vg in o.vertex_groups:vg.remove([i])
 for n,w in d.items():
  if w>1e-7:o.vertex_groups[n].add([i],w,'REPLACE')
 count+=1
s.name='Goblin - Archery shoulder revision';s['status']='Rejected v1 shoulder weight correction; pending author review';s.camera.location=(0,6,1.5);s.camera.rotation_euler=(Vector((0,-.1,1))-s.camera.location).to_track_quat('-Z','Y').to_euler();s.camera.data.ortho_scale=2.6;s.frame_set(0)
file=O/'goblin-archery-shoulder-fixed-review.blend';bpy.ops.wm.save_as_mainfile(filepath=str(file),compress=True)
(O/'shoulder-fix-build.json').write_text(json.dumps({'source_sha256':hashlib.sha256(src.read_bytes()).hexdigest(),'file':file.name,'sha256':hashlib.sha256(file.read_bytes()).hexdigest(),'changed_skin_vertices':count,'geometry':'original vertex coordinates/topology preserved','actions':'unchanged from rejected archery; weight correction only','status':'pending visual check'},indent=2))
out=O/'shoulder-fix-qa';out.mkdir(exist_ok=True);s.render.resolution_x=s.render.resolution_y=800
for mode in ['dq','lbs']:
 for m in o.modifiers:
  if m.type=='ARMATURE':m.use_deform_preserve_volume=mode=='dq'
 for view,loc in {'back':(0,6,1.5),'right':(6,0,1.5),'front':(0,-6,1.5),'oblique':(-4,-6,2.4)}.items():
  s.camera.location=loc;s.camera.rotation_euler=(Vector((0,-.1,1))-s.camera.location).to_track_quat('-Z','Y').to_euler();s.frame_set(70);s.render.filepath=str(out/f'{mode}-{view}-070.png');bpy.ops.render.render(write_still=True)
