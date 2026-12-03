import bpy,json,hashlib
import numpy as np
from pathlib import Path
R=Path(__file__).resolve().parents[4];W=R/'art-work/3d/characters/rafa-durand-goblin';file=W/'goblin-defeat-review.blend';bpy.ops.wm.open_mainfile(filepath=str(file),load_ui=False);s=bpy.context.scene;rig=bpy.data.objects['rafa-durand-goblin fitted rig'];body=bpy.data.objects['GOBLIN'];cloth=bpy.data.objects['Goblin original waist cloth - baked motion'];meshes=[o for o in s.objects if o.type=='MESH' and not o.hide_render and o.get('source_asset')]
with bpy.data.libraries.load(str(W/'goblin-grounded-review.blend'),link=False) as (a,b):b.objects=['GOBLIN']
original=b.objects[0];cs=json.loads(Path(__file__).with_name('goblin-original-components.json').read_text());cloth_ids=set(i for c in [34058,34362,35174] for i in cs['indices'][str(c)]);keep=[i for i in range(len(original.data.vertices)) if i not in cloth_ids];raw=np.array([v.co[:] for v in original.data.vertices]);body_error=float(np.max(np.abs(raw[keep]-np.array([v.co[:] for v in body.data.vertices]))));cloth_error=float(np.max(np.abs(raw[sorted(cloth_ids)]-np.array([v.co[:] for v in cloth.data.vertices]))));bpy.data.objects.remove(original,do_unlink=True)
frames=[];last={};steps=[];maxlen=0;maxscale=0
for f in list(range(97))+[120]:
 s.frame_set(f);bpy.context.view_layer.update();dg=bpy.context.evaluated_depsgraph_get();rec={'frame':f,'mesh_min_z':{}}
 for o in meshes:
  e=o.evaluated_get(dg);v=np.empty(len(e.data.vertices)*3,dtype=np.float32);e.data.vertices.foreach_get('co',v);v=v.reshape(-1,3);m=np.array(e.matrix_world);v=v@m[:3,:3].T+m[:3,3];assert np.isfinite(v).all();rec['mesh_min_z'][o.name]=float(v[:,2].min())
  if o.name in last and f<97:steps.append({'frame':f,'mesh':o.name,'max_vertex_motion_m':float(np.linalg.norm(v-last[o.name],axis=1).max())})
  if f==120:rec.setdefault('hold_96_to_120',{})[o.name]=float(np.max(np.abs(v-last[o.name])))
  last[o.name]=v.copy()
 for pb in rig.pose.bones:maxlen=max(maxlen,abs((pb.tail-pb.head).length-pb.bone.length));maxscale=max(maxscale,max(abs(x-1) for x in pb.scale))
 frames.append(rec)
result={'sha256':hashlib.sha256(file.read_bytes()).hexdigest(),'source_body_rest_geometry_error_m':body_error,'source_cloth_basis_geometry_error_m':cloth_error,'body_vertices':len(body.data.vertices),'cloth_vertices':len(cloth.data.vertices),'bone_length_error_m':maxlen,'bone_scale_error':maxscale,'largest_vertex_steps':sorted(steps,key=lambda x:x['max_vertex_motion_m'],reverse=True)[:12],'frames':frames,'status':'geometry and playback checks; visual approval separate'}
(W/'delivery-validation.json').write_text(json.dumps(result,indent=2));print(json.dumps({k:v for k,v in result.items() if k!='frames'}),flush=True)
