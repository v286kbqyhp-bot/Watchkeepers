import bpy,json,hashlib,time,statistics,numpy as np
from pathlib import Path
W=Path(__file__).resolve().parent;src=W/'druid-floating-attacks-review.blend';dst=W/'druid-reduced-preview.blend';report=json.loads((W/'reduced-preview-build.json').read_text());assert hashlib.sha256(src.read_bytes()).hexdigest()==report['source_sha256'];bpy.ops.wm.open_mainfile(filepath=str(dst),load_ui=False);s=bpy.data.scenes['01 Druid - Floating staff'];bpy.context.window.scene=s;body=s.objects['Mesh_0'];rig=s.objects['Druid shared casting rig'];times=[];poseframes={};geometry={};shapevals={}
for f in range(181):
 t=time.perf_counter();s.frame_set(f);bpy.context.view_layer.update();times.append(time.perf_counter()-t)
 if f in [0,31,65,95,100,124,180]:
  ev=body.evaluated_get(bpy.context.evaluated_depsgraph_get());a=np.empty(len(ev.data.vertices)*3,np.float32);ev.data.vertices.foreach_get('co',a);a=a.reshape(-1,3);assert np.isfinite(a).all();geometry[f]=a;poseframes[f]={p.name:np.array(p.matrix) for p in rig.pose.bones};shapevals[f]={k.name:k.value for k in body.data.shape_keys.key_blocks}
assert len(body.data.shape_keys.key_blocks)==8;assert all(sc.objects.get('Mesh_0')==body for sc in bpy.data.scenes);assert all(m.type!='DECIMATE' for m in body.modifiers)
seam=float(np.max(np.abs(geometry[0]-geometry[180])));assert seam<1e-5;lo=np.min(geometry[0],axis=0);hi=np.max(geometry[0],axis=0);new_bounds={f:[v.min(axis=0).tolist(),v.max(axis=0).tolist()] for f,v in geometry.items()}
bpy.ops.wm.open_mainfile(filepath=str(src),load_ui=False);s=bpy.data.scenes['01 Druid - Floating staff'];bpy.context.window.scene=s;body=s.objects['Mesh_0'];rig=s.objects['Druid shared casting rig'];bone_error=0.;key_error=0.;bounds_error=0.
for f in poseframes:
 s.frame_set(f);bpy.context.view_layer.update()
 for p in rig.pose.bones:bone_error=max(bone_error,float(np.max(np.abs(np.array(p.matrix)-poseframes[f][p.name]))))
 for k in body.data.shape_keys.key_blocks:key_error=max(key_error,abs(k.value-shapevals[f][k.name]))
 ev=body.evaluated_get(bpy.context.evaluated_depsgraph_get());a=np.empty(len(ev.data.vertices)*3,np.float32);ev.data.vertices.foreach_get('co',a);a=a.reshape(-1,3);bounds_error=max(bounds_error,float(np.max(np.abs(np.array([a.min(axis=0),a.max(axis=0)])-np.array(new_bounds[f])))))
assert bone_error<1e-5 and key_error<1e-5
r={'sha256':hashlib.sha256(dst.read_bytes()).hexdigest(),'source_sha256':hashlib.sha256(src.read_bytes()).hexdigest(),'frames_checked':181,'shared_reduced_body_all_scenes':True,'decimation_baked_not_evaluated_per_frame':True,'shape_keys_retained':8,'bone_pose_error_vs_approved':bone_error,'shape_key_value_error_vs_approved':key_error,'deformed_loop_seam_m':seam,'whole_body_bounds_max_difference_m':bounds_error,'median_evaluation_ms':statistics.median(times[5:])*1000,'p95_evaluation_ms':float(np.percentile(times[5:],95))*1000,'status':'numerical checks complete, visual/performance acceptance separate'};(W/'reduced-preview-readback.json').write_text(json.dumps(r,indent=2));print(json.dumps(r),flush=True)
