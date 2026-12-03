"""Simulate the original tunic hem; pin the original upper garment to its existing rig."""
import bpy,bmesh,json,sys
import numpy as np
from pathlib import Path
W=Path(__file__).resolve().parent;LIMIT=24 if "--trial" in sys.argv else 96
bpy.ops.wm.open_mainfile(filepath=str(W/'elf-defeat-grounded.blend'),load_ui=False);s=bpy.context.scene;s.frame_set(0);body=bpy.data.objects['Cloth'];rig=bpy.data.objects['Elf Quaternius fitted rig']
intake=json.loads((W/'defeat-intake.json').read_text());ids=set(next(c['ids'] for m in intake['meshes'] if m['name']=='Cloth' for c in m['components'] if c['id']==2404))
cloth=body.copy();cloth.data=body.data.copy();s.collection.objects.link(cloth);cloth.name='Original tunic - simulated hem'
def remove(o,pred):
 bm=bmesh.new();bm.from_mesh(o.data);bm.verts.ensure_lookup_table();bmesh.ops.delete(bm,geom=[v for v in bm.verts if pred(v.index)],context='VERTS');bm.to_mesh(o.data);bm.free();o.data.update()
remove(cloth,lambda i:i not in ids);remove(body,lambda i:i in ids)
pin=cloth.vertex_groups.new(name='Upper tunic pins')
for v in cloth.data.vertices:
 t=max(0,min(1,(v.co.z-.96)/.055));t=.35+.65*t*t*(3-2*t)
 if t:pin.add([v.index],t,'REPLACE')
for name in ['Cloth','Chest','Belt','Bag','Boat','QA Ground - contact reference only']:
 o=bpy.data.objects[name];bpy.ops.object.select_all(action='DESELECT');o.hide_set(False);o.select_set(True);bpy.context.view_layer.objects.active=o;bpy.ops.object.modifier_add(type='COLLISION');o.collision.thickness_outer=.003;o.collision.thickness_inner=.001;o.collision.cloth_friction=6
mod=cloth.modifiers.new('Original hem cloth physics','CLOTH');st=mod.settings;st.quality=12;st.mass=.15;st.air_damping=3;st.tension_stiffness=40;st.compression_stiffness=40;st.shear_stiffness=25;st.bending_stiffness=5;st.vertex_group_mass=pin.name;st.pin_stiffness=10
co=mod.collision_settings;co.use_collision=True;co.distance_min=.003;co.collision_quality=6;co.use_self_collision=False;mod.point_cache.frame_start=0;mod.point_cache.frame_end=96
bpy.ops.wm.save_as_mainfile(filepath=str(W/'elf-defeat-cloth-simulation.blend'),compress=True)
frames=[];stats=[]
for f in range(LIMIT+1):
 s.frame_set(f);bpy.context.view_layer.update();ev=cloth.evaluated_get(bpy.context.evaluated_depsgraph_get());v=np.empty(len(ev.data.vertices)*3,dtype=np.float32);ev.data.vertices.foreach_get('co',v);v=v.reshape(-1,3).copy();assert np.isfinite(v).all();m=np.array(ev.matrix_world);world=v@m[:3,:3].T+m[:3,3]
 lift=np.maximum(.001-world[:,2],0);v+=lift[:,None]*np.linalg.inv(m)[:3,2][None,:];frames.append(v);stats.append({'frame':f,'floor_correction_max':float(lift.max()),'bounds':(world.max(axis=0)-world.min(axis=0)).tolist()})
 if f%12==0:print('ELF CLOTH',f,stats[-1],flush=True)
for mod in list(cloth.modifiers):cloth.modifiers.remove(mod)
cloth.shape_key_add(name='Original source rest geometry')
for f,v in enumerate(frames):
 k=cloth.shape_key_add(name=f'Tunic baked {f:03}');k.data.foreach_set('co',v.ravel())
 for fr,value in ([(f-1,0),(f,1)] if f==LIMIT else [(f-1,0),(f,1),(f+1,0)]):k.value=value;k.keyframe_insert(data_path='value',frame=fr)
 k.value=0
for l in cloth.data.shape_keys.animation_data.action.layers:
 for st in l.strips:
  for bag in st.channelbags:
   for c in bag.fcurves:
    for k in c.keyframe_points:k.interpolation='LINEAR'
cloth['bake']='Original tunic cloth, 97 baked frames; rest mesh/UV unchanged; no external cache'
s.frame_set(0);bpy.ops.wm.save_as_mainfile(filepath=str(W/('elf-defeat-cloth-trial.blend' if LIMIT==24 else 'elf-defeat-review.blend')),compress=True)
(W/'defeat-cloth-report.json').write_text(json.dumps({'original_tunic_vertices':len(cloth.data.vertices),'remaining_cloth_vertices':len(body.data.vertices),'physics':'Original tunic only, upper garment pinned; collisions with existing trousers, armor, belt, bag, boots and QA floor','frames':stats},indent=2))
print('ELF CLOTH SAVED',flush=True)
