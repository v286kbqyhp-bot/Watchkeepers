"""Simulate the goblin's existing waist panels for the sword sequence and bake a portable loop."""
import bpy,json,hashlib,numpy as np
from pathlib import Path
W=Path(__file__).resolve().parent;bpy.ops.wm.open_mainfile(filepath=str(W/'goblin-sword-body-review.blend'),load_ui=False);s=bpy.context.scene;cloth=bpy.data.objects['Goblin original waist cloth - sword motion'];rig=bpy.data.objects['rafa-durand-goblin fitted rig'];s.frame_set(0)
mod=cloth.modifiers.new('Cloth contact - original waist panels','CLOTH');st=mod.settings;st.quality=10;st.mass=.15;st.air_damping=3;st.tension_stiffness=35;st.compression_stiffness=35;st.shear_stiffness=20;st.bending_stiffness=2;st.vertex_group_mass='Cloth Waist Pins';st.pin_stiffness=1;st.time_scale=1;co=mod.collision_settings;co.use_collision=True;co.distance_min=.004;co.collision_quality=6;co.use_self_collision=False;mod.point_cache.frame_start=0;mod.point_cache.frame_end=300;s.frame_end=300
bpy.ops.wm.save_as_mainfile(filepath=str(W/'goblin-sword-cloth-simulation.blend'),compress=True)
frames=[];metrics=[]
for f in range(301):
 s.frame_set(f);bpy.context.view_layer.update();ev=cloth.evaluated_get(bpy.context.evaluated_depsgraph_get());v=np.empty(len(ev.data.vertices)*3,dtype=np.float32);ev.data.vertices.foreach_get('co',v);v=v.reshape(-1,3).copy();assert np.isfinite(v).all()
 if f>=200:
  frames.append(v);metrics.append({'source_simulation_frame':f,'bounds_m':(v.max(0)-v.min(0)).tolist()})
 if f%25==0:print('CLOTH',f,flush=True)
seam=float(np.linalg.norm(frames[-1]-frames[0],axis=1).max());delta=frames[0]-frames[-1]
# The periodic source motion has settled for two cycles; blend any residual cloth seam.
for f in range(86,101):
 t=(f-85)/15;t=t*t*(3-2*t);frames[f]+=delta*t
for m in list(cloth.modifiers):cloth.modifiers.remove(m)
cloth.shape_key_add(name='Original source waist cloth rest geometry')
for f,v in enumerate(frames):
 key=cloth.shape_key_add(name=f'Sword waist baked {f:03}');key.data.foreach_set('co',v.ravel());key.value=0
 for fr,value in [(f-1,0),(f,1),(f+1,0)]:key.value=value;key.keyframe_insert(data_path='value',frame=fr)
 key.value=0
for layer in cloth.data.shape_keys.animation_data.action.layers:
 for strip in layer.strips:
  for bag in strip.channelbags:
   for curve in bag.fcurves:
    for key in curve.keyframe_points:key.interpolation='LINEAR'
cloth['bake']='Original panels, 2 warmup cycles + third simulated sword cycle; portable shape keys 0-100; small end residual matched';s.frame_start=0;s.frame_end=99;s.frame_set(0);s['status']='Goblin sword with original weapon and simulated waist cloth; awaiting saved readback and multi-angle review'
bpy.ops.wm.save_as_mainfile(filepath=str(W/'goblin-sword-review.blend'),compress=True)
report={'sha256':hashlib.sha256((W/'goblin-sword-review.blend').read_bytes()).hexdigest(),'original_cloth_vertices':len(cloth.data.vertices),'simulation_frames':[0,300],'used_cycle':[200,300],'playback_frames':[0,99],'unadjusted_seam_max_m':seam,'seam_correction_frames':[86,100],'corrected_seam_max_m':float(np.linalg.norm(frames[-1]-frames[0],axis=1).max()),'geometry_source':'same 3 existing panels, original rest Basis retained','frames':metrics};(W/'sword-cloth-report.json').write_text(json.dumps(report,indent=2));print('CLOTH_FINAL',report['sha256'],'seam',seam,flush=True)
