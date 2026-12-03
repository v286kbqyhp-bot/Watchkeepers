import bpy,json,hashlib
import numpy as np
from pathlib import Path
R=Path(__file__).resolve().parents[4]
for name in ['sylveraeth','rafa-durand-goblin']:
 W=R/'art-work/3d/characters'/name;bpy.ops.wm.open_mainfile(filepath=str(W/'bound-review.blend'),load_ui=False)
 body=bpy.data.objects['Mesh_0' if name=='sylveraeth' else 'GOBLIN'];rig=bpy.data.objects[name+' fitted rig']
 with bpy.data.libraries.load(str(W/'binding-intake.blend'),link=False) as (a,b):b.objects=[body.name]
 ref=b.objects[0];assert len(ref.data.vertices)==len(body.data.vertices)
 v=np.empty(len(body.data.vertices)*3,dtype=np.float32);u=np.empty_like(v);body.data.vertices.foreach_get('co',v);ref.data.vertices.foreach_get('co',u);err=float(np.max(np.abs(v-u)));assert err<1e-5,err
 sums=[]
 for vert in body.data.vertices:sums.append(sum(g.weight for g in vert.groups if (b:=rig.data.bones.get(body.vertex_groups[g.group].name)) and b.use_deform))
 bpy.data.objects.remove(ref,do_unlink=True)
 report={'geometry_max_difference_from_intake_m':err,'vertex_count':len(body.data.vertices),'bones':len(rig.data.bones),'unweighted_vertex_count':sum(x<1e-5 for x in sums),'weight_sum_range':[min(sums),max(sums)],'hashes':{f:hashlib.sha256((W/f).read_bytes()).hexdigest() for f in ['bound-review.blend','defeat-review.blend']},'pixel_target':[80,80],'status':'review draft; minor hidden intersections accepted by user; large silhouette distortion checked separately','finger_motion':'individual finger deformation not fitted','native_blender':'kept closed per user request'}
 if name=='sylveraeth':
  s=bpy.context.scene;positions=[]
  for f in [0,22,45,67,90]:s.frame_set(f);positions.append({'frame':f,'location':list(rig.location)})
  report['hover_samples']=positions;report['hover_loop_endpoint_error_m']=float(np.linalg.norm(np.array(positions[0]['location'])-np.array(positions[-1]['location'])))
 assert report['unweighted_vertex_count']==0
 (W/'validation-final.json').write_text(json.dumps(report,ensure_ascii=False,indent=2)+'\n');print('VALIDATED',name,json.dumps(report),flush=True)
