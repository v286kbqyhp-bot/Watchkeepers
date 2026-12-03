"""Readback checks; these complement, never replace, multi-angle inspection."""
import bpy,numpy as np,json,hashlib
from pathlib import Path
W=Path(__file__).resolve().parent;file=W/'goblin-walk-review.blend';basefile=W/'goblin-sword-structure-fixed-review.blend'
def digest(o, include_weights=True):
 h=hashlib.sha256();v=np.empty(len(o.data.vertices)*3,np.float32);o.data.vertices.foreach_get('co',v);h.update(v.tobytes())
 for vertex in o.data.vertices if include_weights else []:
  for g in vertex.groups:h.update(f'{o.vertex_groups[g.group].name}:{g.weight:.9g};'.encode())
 for uv in o.data.uv_layers:
  a=np.empty(len(uv.data)*2,np.float32);uv.data.foreach_get('uv',a);h.update(a.tobytes())
 return h.hexdigest()
def evaluated(o,dg):
 e=o.evaluated_get(dg);v=np.empty(len(e.data.vertices)*3,np.float32);e.data.vertices.foreach_get('co',v);v=v.reshape(-1,3);M=np.array(e.matrix_world);return v,v@M[:3,:3].T+M[:3,3]
names=['GOBLIN','Goblin original waist cloth - sword motion','SWORD']
bpy.ops.wm.open_mainfile(filepath=str(basefile),load_ui=False);s=bpy.context.scene;s.frame_set(0);dg=bpy.context.evaluated_depsgraph_get();signatures={n:digest(bpy.data.objects[n]) for n in names};geometry={n:digest(bpy.data.objects[n],False) for n in names};baseweights=[{g.group:g.weight for g in v.groups} for v in bpy.data.objects['GOBLIN'].data.vertices];reference={n:evaluated(bpy.data.objects[n],dg)[1] for n in names}
bpy.ops.wm.open_mainfile(filepath=str(file),load_ui=False);s=bpy.context.scene;r=bpy.data.objects[s['rig']];body=bpy.data.objects[s['body']];signature_checks={n:digest(bpy.data.objects[n])==signatures[n] for n in names};geometry_checks={n:digest(bpy.data.objects[n],False)==geometry[n] for n in names};changed_weights=[v.index for v in body.data.vertices if {g.group:g.weight for g in v.groups}!=baseweights[v.index]]
adj=[[] for _ in body.data.vertices]
for edge in body.data.edges:
 a,b=edge.vertices;adj[a].append(b);adj[b].append(a)
seen=set();cs=[]
for i in range(len(adj)):
 if i in seen:continue
 todo=[i];seen.add(i);comp=[]
 while todo:
  j=todo.pop();comp.append(j)
  for k in adj[j]:
   if k not in seen:seen.add(k);todo.append(k)
 cs.append(comp)
skin=max(cs,key=len);headids=np.array([i for i in skin if body.data.vertices[i].co.z>=1.665 or (body.data.vertices[i].co.z>=1.635 and body.data.vertices[i].co.y<=-.055)]);headrest=r.data.bones['Head'].matrix_local.inverted();expected=np.array([headrest@body.data.vertices[int(i)].co for i in headids]);lowerids=np.array([i for i in skin if body.data.vertices[i].co.z<.9]);edges=np.array([e.vertices[:] for e in body.data.edges],int);start={};prev=None;rows=[]
for f in range(121):
 s.frame_set(f);dg=bpy.context.evaluated_depsgraph_get();row={'frame':f,'head_position':list(r.matrix_world @ r.pose.bones['Head'].head)};vertices={};rigid_error=0.;lower_error=0.
 for n in names:
  o=bpy.data.objects[n];v,world=evaluated(o,dg);assert np.isfinite(world).all();vertices[n]=world
  if n=='GOBLIN':
   H=np.array(r.pose.bones['Head'].matrix.inverted());local=v[headids]@H[:3,:3].T+H[:3,3];rigid_error=float(np.abs(local-expected).max());lower_error=float(np.abs(world[lowerids]-reference[n][lowerids]).max());row['foot_min_m']={side:float(world[np.array([v.index for v in body.data.vertices if v.co.z<.30 and (v.co.x>0)==(side=='l')]),2].min()) for side in ['l','r']};row['body_floor_min_m']=float(world[:,2].min());lengths=np.linalg.norm(world[edges[:,0]]-world[edges[:,1]],axis=1)
   if f==0:base_edges=lengths
   row['max_extra_edge_extension_m']=float((lengths-base_edges).max())
 if f==0:start={n:v.copy() for n,v in vertices.items()};row['ready_pose_error_m']={n:float(np.abs(vertices[n]-reference[n]).max()) for n in names}
 row['skull_jaw_rigid_error_m']=rigid_error;row['lower_body_error_m']=lower_error;row['bone_scale_error']=max(max(abs(x-1) for x in pb.scale) for pb in r.pose.bones);row['bone_length_error_m']=max(abs((pb.tail-pb.head).length-pb.bone.length) for pb in r.pose.bones)
 row['max_step_m']=max(float(np.linalg.norm(vertices[n]-prev[n],axis=1).max()) for n in names) if prev else 0
 if f==120:seam={n:float(np.abs(vertices[n]-start[n]).max()) for n in names}
 rows.append(row);prev=vertices
period_errors=[abs(rows[i]['head_position'][j]-rows[i+40]['head_position'][j]) for i in range(81) for j in range(3)]
assert max(period_errors)<1e-6
report={'max_periodic_head_error_m':max(period_errors),'head_motion_range_xyz_m':np.ptp(np.array([x['head_position'] for x in rows[:40]]),axis=0).tolist(),'max_vertex_step_m':max(x['max_step_m'] for x in rows),'seam_vertex_step_m':rows[40]['max_step_m'],'file':file.name,'sha256':hashlib.sha256(file.read_bytes()).hexdigest(),'source_sha256':hashlib.sha256(basefile.read_bytes()).hexdigest(),'geometry_weights_uv_unchanged':signature_checks,'geometry_uv_unchanged':geometry_checks,'changed_body_weight_vertices':len(changed_weights),'changed_weights_bounds':{axis:[float(min(body.data.vertices[i].co[j] for i in changed_weights)),float(max(body.data.vertices[i].co[j] for i in changed_weights))] for j,axis in enumerate('xyz')},'ready_pose_error_m':rows[0]['ready_pose_error_m'],'head_vertices':len(headids),'max_head_rigid_error_m':max(x['skull_jaw_rigid_error_m'] for x in rows),'max_lower_body_error_m':max(x['lower_body_error_m'] for x in rows),'max_bone_scale_error':max(x['bone_scale_error'] for x in rows),'max_bone_length_error_m':max(x['bone_length_error_m'] for x in rows),'floor_min_m':min(x['body_floor_min_m'] for x in rows),'max_extra_edge_extension_m':max(x['max_extra_edge_extension_m'] for x in rows),'loop_seam_error_m':seam,'frames_checked':len(rows),'foot_clearance_m':{side:[x['foot_min_m'][side] for x in rows[:40]] for side in ['l','r']},'rows':rows,'status':'technical checks; author visual review required'}
(W/'walk-verification.json').write_text(json.dumps(report,indent=2));print(json.dumps({k:v for k,v in report.items() if k!='rows'},indent=2),flush=True)
assert all(geometry_checks.values()) and signature_checks['SWORD'] and signature_checks['Goblin original waist cloth - sword motion'] and report['max_head_rigid_error_m']<1e-5 and report['max_bone_length_error_m']<1e-5 and report['max_bone_scale_error']<1e-6 and max(seam.values())<1e-5
