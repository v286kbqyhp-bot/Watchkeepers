import bpy,numpy as np,json,hashlib,sys
from pathlib import Path
W=Path(__file__).resolve().parent;kind=sys.argv[sys.argv.index('--')+1]
file=W/({'walk':'druid-ground-walk-trial.blend','attacks':'druid-ground-attacks-review.blend','hits':'druid-ground-hits-review.blend'}[kind])
bpy.ops.wm.open_mainfile(filepath=str(file),load_ui=False);report={'file':file.name,'sha256':hashlib.sha256(file.read_bytes()).hexdigest(),'scenes':[]}
def coords(o):
 a=np.empty(len(o.data.vertices)*3,np.float32);o.data.vertices.foreach_get('co',a);return a.reshape(-1,3)
for s in bpy.data.scenes:
 bpy.context.window.scene=s;body=bpy.data.objects[s['body']];r=bpy.data.objects[s['rig']];v=coords(body);edges=np.array([e.vertices[:] for e in body.data.edges]);footids=[]
 for n in ['foot_l','foot_r']:
  gi=body.vertex_groups[n].index;footids.extend(p.index for p in body.data.vertices if any(g.group==gi and g.weight>.7 for g in p.groups))
 footids=np.array(footids);rows=[];previous=None;steps=[]
 for f in range(s.frame_end+2):
  s.frame_set(f);dg=bpy.context.evaluated_depsgraph_get();ev=body.evaluated_get(dg);a=coords(ev);M=np.array(ev.matrix_world);a=a@M[:3,:3].T+M[:3,3];assert np.isfinite(a).all()
  lengths=np.linalg.norm(a[edges[:,0]]-a[edges[:,1]],axis=1)
  if f==0:first=a.copy();base_edges=lengths.copy()
  row={'frame':f,'foot_min_m':float(a[footids,2].min()),'whole_mesh_min_m':float(a[:,2].min()),'foot_displacement_from_start_m':float(np.linalg.norm(a[footids]-first[footids],axis=1).max()),'extra_edge_extension_m':float((lengths-base_edges).max()),'bone_length_error_m':max(abs((p.tail-p.head).length-p.bone.length) for p in r.pose.bones),'bone_scale_error':max(abs(x-1) for p in r.pose.bones for x in p.scale)}
  if previous is not None:steps.append(float(np.linalg.norm(a-previous,axis=1).max()))
  previous=a;rows.append(row)
 row={'scene':s.name,'frames_checked':len(rows),'foot_min_m':min(x['foot_min_m'] for x in rows),'whole_mesh_min_m':min(x['whole_mesh_min_m'] for x in rows),'foot_displacement_m':max(x['foot_displacement_from_start_m'] for x in rows),'max_extra_edge_extension_m':max(x['extra_edge_extension_m'] for x in rows),'bone_length_error_m':max(x['bone_length_error_m'] for x in rows),'bone_scale_error':max(x['bone_scale_error'] for x in rows),'loop_error_m':float(np.abs(a-first).max()),'max_vertex_step_m':max(steps),'rows':rows}
 report['scenes'].append(row)
 print('SCENE_METRICS',json.dumps({k:v for k,v in row.items() if k!='rows'}),flush=True)
 if kind!='walk':assert row['foot_displacement_m']<1e-5
(W/f'ground-{kind}-verification.json').write_text(json.dumps(report,indent=2));print(json.dumps({**report,'scenes':[{k:v for k,v in r.items() if k!='rows'} for r in report['scenes']]},indent=2),flush=True)
# Single-precision matrix chains on the rebased 19-bone rig accumulate about
# 10 micrometres. 20 micrometres remains far below a visible length change.
assert all(row['bone_length_error_m']<2e-5 and row['bone_scale_error']<1e-6 for row in report['scenes'])
