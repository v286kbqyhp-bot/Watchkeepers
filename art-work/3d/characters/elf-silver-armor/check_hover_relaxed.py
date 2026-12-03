"""Read back all frames; compare binding, face, and loop against selected base."""
import bpy,json,hashlib,re,numpy as np
from pathlib import Path
W=Path(__file__).resolve().parent;src=W/'elf-idle-review.blend';file=W/'elf-hover-relaxed-review.blend'
def signature(o):
 h=hashlib.sha256()
 for v in o.data.vertices:
  h.update(np.asarray(v.co,np.float32).tobytes())
  for g in v.groups:h.update(f'{g.group}:{g.weight:.9g};'.encode())
 for uv in o.data.uv_layers:
  a=np.empty(len(uv.data)*2,np.float32);uv.data.foreach_get('uv',a);h.update(a.tobytes())
 return h.hexdigest()
def meshworld(o,dg):
 ev=o.evaluated_get(dg);v=np.empty(len(ev.data.vertices)*3,np.float32);ev.data.vertices.foreach_get('co',v);v=v.reshape(-1,3);m=np.asarray(ev.matrix_world);return v@m[:3,:3].T+m[:3,3]
bpy.ops.wm.open_mainfile(filepath=str(src),load_ui=False);s=bpy.context.scene
meshes=[o for o in s.objects if o.type=='MESH' and not o.hide_render and o.get('source_asset')];names=[o.name for o in meshes];signatures={o.name:signature(o) for o in meshes};faces={};edge_baseline={}
rig=bpy.data.objects['Elf Quaternius fitted rig']
for f in range(76):
 s.frame_set(f);dg=bpy.context.evaluated_depsgraph_get();face=bpy.data.objects['Face'];head=np.asarray((rig.matrix_world@rig.pose.bones['Head'].matrix).inverted());v=meshworld(face,dg);faces[f]=v@head[:3,:3].T+head[:3,3]
 if f==0:
  for o in meshes:
   v=meshworld(o,dg);e=np.asarray([tuple(e.vertices) for e in o.data.edges]);edge_baseline[o.name]=(e,np.linalg.norm(v[e[:,0]]-v[e[:,1]],axis=1))
bpy.ops.wm.open_mainfile(filepath=str(file),load_ui=False);results=[]
for s in sorted(bpy.data.scenes,key=lambda s:s.name):
 bpy.context.window.scene=s;rig=next(o for o in s.objects if o.type=='ARMATURE' and o.name.startswith('Elf Quaternius'))
 meshes={n:next(o for o in s.objects if re.sub(r'\.\d+$','',o.name)==re.sub(r'\.\d+$','',n)) for n in names}
 checks={n:signature(o)==signatures[n] for n,o in meshes.items()};assert all(checks.values()),checks
 maxscale=maxlength=maxface=maxstep=0.;footmin=100.;start=None;prev=None;edges={n:0. for n in names};steps=[]
 for f in range(76):
  s.frame_set(f);dg=bpy.context.evaluated_depsgraph_get();coords={n:meshworld(o,dg) for n,o in meshes.items()}
  for b in rig.pose.bones:
   maxscale=max(maxscale,max(abs(v-1) for v in b.scale));maxlength=max(maxlength,abs((b.tail-b.head).length-b.bone.length))
  head=np.asarray((rig.matrix_world@rig.pose.bones['Head'].matrix).inverted());face=coords['Face']@head[:3,:3].T+head[:3,3];maxface=max(maxface,float(np.max(np.abs(face-faces[f]))))
  footmin=min(footmin,float(coords['Boat'][:,2].min()))
  for n,v in coords.items():
   e,base=edge_baseline[n];edges[n]=max(edges[n],float(np.max(np.linalg.norm(v[e[:,0]]-v[e[:,1]],axis=1)-base)))
  if prev:
   step=max(float(np.max(np.linalg.norm(coords[n]-prev[n],axis=1))) for n in names);steps.append(step);maxstep=max(maxstep,step)
  if start is None:start=coords
  prev=coords
 seam=max(float(np.max(np.abs(coords[n]-start[n]))) for n in names)
 assert maxscale<1e-6 and maxlength<2e-5 and maxface<1e-5 and seam<1e-5 and footmin>.05,(maxscale,maxlength,maxface,seam,footmin)
 results.append({'scene':s.name,'geometry_weights_uv_unchanged':checks,'bone_scale_error':maxscale,'bone_length_error_m':maxlength,'face_relative_to_head_error_m':maxface,'loop_endpoint_error_m':seam,'minimum_boot_height_m':footmin,'max_frame_vertex_step_m':maxstep,'last_step_m':steps[-1],'first_step_m':steps[0],'extra_edge_extension_vs_original_idle_m':edges})
report={'sha256':hashlib.sha256(file.read_bytes()).hexdigest(),'source_sha256':hashlib.sha256(src.read_bytes()).hexdigest(),'scenes':results,'status':'Numeric checks only; separate visual review required'}
(W/'hover-relaxed-verification.json').write_text(json.dumps(report,indent=2));print(json.dumps(report),flush=True)
