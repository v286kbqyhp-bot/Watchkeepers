import bpy,json,hashlib,numpy as np
from pathlib import Path
from mathutils import Vector
W=Path(__file__).resolve().parent;file=W/'goblin-sword-structure-fixed-review.blend';base=W/'goblin-defeat-review.blend';bpy.ops.wm.open_mainfile(filepath=str(file),load_ui=False);s=bpy.context.scene;rig=bpy.data.objects['rafa-durand-goblin fitted rig'];body=bpy.data.objects['GOBLIN'];cloth=bpy.data.objects['Goblin original waist cloth - sword motion'];sword=bpy.data.objects['SWORD']
def sig(o,weight=False):
 h=hashlib.sha256()
 for v in o.data.vertices:
  h.update(np.asarray(v.co,dtype=np.float32).tobytes())
  if weight:
   for g in v.groups:h.update(f'{o.vertex_groups[g.group].name}:{g.weight:.9g};'.encode())
 return h.hexdigest()
cur={o.name:sig(o) for o in [body,sword]};rawcloth=np.array([v.co[:] for v in cloth.data.vertices]);
with bpy.data.libraries.load(str(base),link=False) as (a,b):b.objects=['GOBLIN','SWORD','Goblin original waist cloth - baked motion']
checks={n:sig(o)==cur[n] for n,o in zip(['GOBLIN','SWORD'],b.objects[:2])};clothrawdelta=float(np.abs(rawcloth-np.array([v.co[:] for v in b.objects[2].data.vertices])).max())
for o in b.objects:bpy.data.objects.remove(o,do_unlink=True)
# Restrict the rigid-head check to the actual connected skin component, excluding shoulder accessories.
adj=[[] for v in body.data.vertices]
for e in body.data.edges:
 a,b=e.vertices;adj[a].append(b);adj[b].append(a)
seen=set();components=[]
for i in range(len(adj)):
 if i in seen:continue
 todo=[i];seen.add(i);comp=[]
 while todo:
  j=todo.pop();comp.append(j)
  for k in adj[j]:
   if k not in seen:seen.add(k);todo.append(k)
 components.append(comp)
skin=max(components,key=len);headids=np.array([i for i in skin if body.data.vertices[i].co.z>=1.665 or (body.data.vertices[i].co.z>=1.635 and body.data.vertices[i].co.y<=-.055)]);print('HEAD_REGION',len(skin),len(headids),flush=True);
headrest=rig.data.bones['Head'].matrix_local.inverted();expected=np.array([headrest@body.data.vertices[int(i)].co for i in headids]);headerror=0.;length=0.;scale=0.;ground=0.;seam={};previous=None;steps=[];coords={};clothbounds=[]
for f in range(101):
 s.frame_set(f);bpy.context.view_layer.update();dg=bpy.context.evaluated_depsgraph_get();row={}
 for pb in rig.pose.bones:length=max(length,abs((pb.tail-pb.head).length-pb.bone.length));scale=max(scale,max(abs(x-1) for x in pb.scale))
 for o in [body,cloth,sword]:
  ev=o.evaluated_get(dg);v=np.array([v.co[:] for v in ev.data.vertices]);assert np.isfinite(v).all();M=np.array(ev.matrix_world);world=v@M[:3,:3].T+M[:3,3];row[o.name]=world
  if o==body:
   H=np.array(rig.pose.bones['Head'].matrix.inverted());local=v[headids]@H[:3,:3].T+H[:3,3];headerror=max(headerror,float(np.max(np.abs(local-expected))));ground=max(ground,abs(float(world[:,2].min())))
  if o==cloth:clothbounds.append({'frame':f,'min_z':float(world[:,2].min()),'size':(world.max(0)-world.min(0)).tolist()})
  if f in [0,100]:coords.setdefault(f,{})[o.name]=world
 if previous:steps.append({'frame':f,'max_mesh_step_m':{n:float(np.linalg.norm(row[n]-previous[n],axis=1).max()) for n in row}})
 previous=row
seam={n:float(np.max(np.abs(coords[0][n]-coords[100][n]))) for n in coords[0]};print("METRICS",checks,clothrawdelta,length,scale,headerror,seam,flush=True);assert all(checks.values()) and clothrawdelta==0 and length<1e-5 and scale<1e-6 and headerror<1e-5 and max(seam.values())<1e-4
r={'sha256':hashlib.sha256(file.read_bytes()).hexdigest(),'source_body_and_sword_geometry_unchanged':checks,'cloth_original_basis_max_delta_m':clothrawdelta,'skull_and_jaw_rigid_shape_error_m':headerror,'bone_length_error_m':length,'bone_scale_error':scale,'ground_error_m':ground,'seam_vertex_error_m':seam,'frames_checked':101,'cloth_bounds':clothbounds,'mesh_steps':steps,'status':'technical check only; visual review required'};(W/'sword-structure-readback.json').write_text(json.dumps(r,indent=2));print(json.dumps({k:v for k,v in r.items() if k not in ['cloth_bounds','mesh_steps']}),flush=True)
