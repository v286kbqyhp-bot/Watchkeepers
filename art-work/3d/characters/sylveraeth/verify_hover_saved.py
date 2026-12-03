"""Read back actual saved file: original geometry and shared phase, including stop/start."""
import bpy,json,hashlib,math
import numpy as np
from pathlib import Path
W=Path(__file__).resolve().parent;file=W/'druid-hover-review.blend';expected=json.loads((W/'hover-validation.json').read_text());bpy.ops.wm.open_mainfile(filepath=str(file),load_ui=False)
checks=[]
for scene,mesh,hover,limit in [('01 Druid - Hover idle','Mesh_0','Druid hover - shared loop',90),('02 Druid - Hover idle and move','SYLVERAETH original pose - moving','Druid hover - moving instance',360)]:
 s=bpy.data.scenes[scene];bpy.context.window.scene=s;o=bpy.data.objects[mesh];b=bpy.data.objects[hover];r=np.empty(len(o.data.vertices)*3,dtype=np.float32);o.data.vertices.foreach_get('co',r);assert hashlib.sha256(r.tobytes()).hexdigest()==expected['original_geometry_sha256'];maxerr=0.;positions={}
 for f in range(limit+1):
  s.frame_set(f);bpy.context.view_layer.update();m=o.matrix_world;assert np.max(np.abs(np.array(m)[:3,:3]-np.eye(3)))<1e-7;maxerr=max(maxerr,abs(b.location.z-.025*math.sin(2*math.pi*f/90)));positions[f]=list(m.translation)
 for f in [0,22,67,90,limit]:
  s.frame_set(f);bpy.context.view_layer.update();ev=o.evaluated_get(bpy.context.evaluated_depsgraph_get());v=np.empty(len(ev.data.vertices)*3,dtype=np.float32);ev.data.vertices.foreach_get('co',v);assert np.array_equal(v,r)
 assert maxerr<1e-7 and np.max(np.abs(np.array(positions[0])-positions[limit]))<1e-7
 checks.append({'scene':scene,'frames_checked':[0,limit],'original_pose_vertex_difference':0,'hover_phase_error_m':maxerr,'loop_world_position_error_m':float(np.max(np.abs(np.array(positions[0])-positions[limit]))),'transition_positions':{f:positions[f] for f in [f for f in [0,89,90,91,179,180,181,269,270,271,359,360] if f<=limit]}})
a=bpy.data.objects['Druid hover - shared loop'];b=bpy.data.objects['Druid hover - moving instance'];assert a.animation_data.action==b.animation_data.action
(W/'hover-saved-readback.json').write_text(json.dumps({'sha256':hashlib.sha256(file.read_bytes()).hexdigest(),'shared_hover_action':a.animation_data.action.name,'scenes':checks},indent=2));print('SAVED HOVER VERIFIED',flush=True)
