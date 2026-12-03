"""Validate the actual saved review, including its portable cloth and held final pose."""
import bpy,json,hashlib
import numpy as np
from pathlib import Path
W=Path(__file__).resolve().parent;file=W/'elf-defeat-review.blend';bpy.ops.wm.open_mainfile(filepath=str(file),load_ui=False);s=bpy.context.scene;rig=bpy.data.objects['Elf Quaternius fitted rig'];meshes=[o for o in s.objects if o.type=='MESH' and not o.hide_render and o.get('source_asset')]
base_names=[o.name for o in meshes if o.name!='Original tunic - simulated hem']
with bpy.data.libraries.load(str(W/'elf-defeat-body-review.blend'),link=False) as (a,b):b.objects=list(base_names)
originals=dict(zip(base_names,b.objects));intake=json.loads((W/'defeat-intake.json').read_text());ids=set(next(c['ids'] for m in intake['meshes'] if m['name']=='Cloth' for c in m['components'] if c['id']==2404));geometry={}
for o in meshes:
 original=originals['Cloth' if o.name=='Original tunic - simulated hem' else o.name];raw=np.array([v.co[:] for v in original.data.vertices]);new=np.array([v.co[:] for v in o.data.vertices])
 if o.name=='Cloth':raw=raw[[i for i in range(len(raw)) if i not in ids]]
 elif o.name=='Original tunic - simulated hem':raw=raw[sorted(ids)]
 geometry[o.name]=float(np.max(np.abs(raw-new)))
for o in originals.values():bpy.data.objects.remove(o,do_unlink=True)
frames=[];last={};steps=[];maxlen=0.;maxscale=0.;edges={};maxextensions={}
for o in meshes:
 v=np.array([v.co[:] for v in o.data.vertices]);e=np.array([tuple(e.vertices) for e in o.data.edges]);edges[o.name]=(e,np.linalg.norm(v[e[:,0]]-v[e[:,1]],axis=1));maxextensions[o.name]=0.
for f in list(range(97))+[120]:
 s.frame_set(f);bpy.context.view_layer.update();dg=bpy.context.evaluated_depsgraph_get();rec={'frame':f,'mesh_min_z':{}}
 for o in meshes:
  ev=o.evaluated_get(dg);v=np.empty(len(ev.data.vertices)*3);ev.data.vertices.foreach_get('co',v);v=v.reshape(-1,3);e,rest=edges[o.name];maxextensions[o.name]=max(maxextensions[o.name],float(np.max(np.linalg.norm(v[e[:,0]]-v[e[:,1]],axis=1)-rest)));m=np.array(ev.matrix_world);v=v@m[:3,:3].T+m[:3,3];assert np.isfinite(v).all();rec['mesh_min_z'][o.name]=float(v[:,2].min())
  if o.name in last and f<97:steps.append({'frame':f,'mesh':o.name,'max_vertex_motion_m':float(np.linalg.norm(v-last[o.name],axis=1).max())})
  if f==120:rec.setdefault('hold_96_to_120',{})[o.name]=float(np.max(np.abs(v-last[o.name])))
  last[o.name]=v.copy()
 for pb in rig.pose.bones:maxlen=max(maxlen,abs((pb.tail-pb.head).length-pb.bone.length));maxscale=max(maxscale,max(abs(x-1) for x in pb.scale))
 frames.append(rec)
assert max(geometry.values())<1e-7 and maxlen<1e-5 and maxscale<1e-6
assert max(frames[-1]['hold_96_to_120'].values())<1e-7
result={'sha256':hashlib.sha256(file.read_bytes()).hexdigest(),'source_rest_geometry_error_m':geometry,'bone_length_error_m':maxlen,'bone_scale_error':maxscale,'max_edge_extension_m':maxextensions,'largest_vertex_steps':sorted(steps,key=lambda x:x['max_vertex_motion_m'],reverse=True)[:12],'frames':frames,'status':'technical checks only; separate multi-angle visual review required'}
(W/'defeat-validation.json').write_text(json.dumps(result,indent=2));print(json.dumps({k:v for k,v in result.items() if k!='frames'}),flush=True)
