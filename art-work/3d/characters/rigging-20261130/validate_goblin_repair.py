import bpy,json,hashlib
import numpy as np
from pathlib import Path
R=Path(__file__).resolve().parents[4];W=R/'art-work/3d/characters/rafa-durand-goblin';file=W/'goblin-grounded-review.blend'
bpy.ops.wm.open_mainfile(filepath=str(file),load_ui=False);s=bpy.context.scene;rig=bpy.data.objects['rafa-durand-goblin fitted rig'];body=bpy.data.objects['GOBLIN']
coords=np.array([v.co[:] for v in body.data.vertices]);ids=np.array(json.loads(Path(__file__).with_name('goblin-original-components.json').read_text())['indices']['2396'])
with bpy.data.libraries.load(str(W/'binding-intake.blend'),link=False) as (a,b):b.objects=['GOBLIN']
orig=b.objects[0];geometry_error=float(np.max(np.abs(coords-np.array([v.co[:] for v in orig.data.vertices]))));bpy.data.objects.remove(orig,do_unlink=True)
prev={};frames=[];max_len=0;max_scale=0;steps=[]
for f in range(97):
 s.frame_set(f);bpy.context.view_layer.update();dg=bpy.context.evaluated_depsgraph_get();e=body.evaluated_get(dg);v=np.empty(len(e.data.vertices)*3,dtype=np.float32);e.data.vertices.foreach_get('co',v);v=v.reshape(-1,3);m=np.array(e.matrix_world);world=v@m[:3,:3].T+m[:3,3]
 frames.append({'frame':f,'skin_min_z':float(world[ids,2].min()),'all_body_parts_min_z':float(world[:,2].min()),'finite':bool(np.isfinite(world).all())})
 for pb in rig.pose.bones:
  max_len=max(max_len,abs((pb.tail-pb.head).length-pb.bone.length));max_scale=max(max_scale,max(abs(x-1) for x in pb.scale));q=pb.rotation_quaternion.copy()
  if pb.name in prev:
   angle=q.rotation_difference(prev[pb.name]).angle;angle=min(angle,2*np.pi-angle)
   if pb.name.startswith(('upperarm','lowerarm','thigh','calf','neck','Head','pelvis')):steps.append({'frame':f,'bone':pb.name,'angle_degrees':float(angle*180/np.pi)})
  prev[pb.name]=q
 if f==72:end=world.copy()
 if f==96:hold_error=float(np.max(np.abs(end-world)))
unweighted=sum(not any(g.weight>1e-6 and body.vertex_groups[g.group].name in rig.data.bones and rig.data.bones[body.vertex_groups[g.group].name].use_deform for g in v.groups) for v in body.data.vertices)
result={'sha256':hashlib.sha256(file.read_bytes()).hexdigest(),'geometry_rest_max_difference_m':geometry_error,'unweighted_vertices':unweighted,'bone_length_error_m':max_len,'bone_scale_error':max_scale,'hold_72_to_96_error_m':hold_error,'largest_joint_steps':sorted(steps,key=lambda x:x['angle_degrees'],reverse=True)[:15],'frames':frames,'status':'numerical checks only; visual audit is separate'}
(W/'repair-validation.json').write_text(json.dumps(result,indent=2));print(json.dumps({k:v for k,v in result.items() if k!='frames'}),flush=True)
