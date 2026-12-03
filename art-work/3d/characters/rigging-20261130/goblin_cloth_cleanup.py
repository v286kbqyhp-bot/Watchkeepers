"""Simulate only the goblin's three existing cloth components; bake portable shape keys."""
import bpy,bmesh,json,hashlib
import numpy as np
from pathlib import Path
from mathutils import Vector
R=Path(__file__).resolve().parents[4];W=R/'art-work/3d/characters/rafa-durand-goblin';O=R/'art-work/2d/characters/rafa-durand-goblin/cloth-review';O.mkdir(parents=True,exist_ok=True)
bpy.ops.wm.open_mainfile(filepath=str(W/'goblin-grounded-review.blend'),load_ui=False);s=bpy.context.scene;body=bpy.data.objects['GOBLIN'];rig=bpy.data.objects['rafa-durand-goblin fitted rig'];s.frame_set(0)
cs=json.loads(Path(__file__).with_name('goblin-original-components.json').read_text());ids=set(i for c in [34058,34362,35174] for i in cs['indices'][str(c)])
cloth=body.copy();cloth.data=body.data.copy();s.collection.objects.link(cloth);cloth.name='Goblin original waist cloth - baked motion'
def remove(ob,predicate):
 bm=bmesh.new();bm.from_mesh(ob.data);bm.verts.ensure_lookup_table();bmesh.ops.delete(bm,geom=[v for v in bm.verts if predicate(v.index)],context='VERTS');bm.to_mesh(ob.data);bm.free();ob.data.update()
remove(cloth,lambda i:i not in ids);remove(body,lambda i:i in ids)
pin=cloth.vertex_groups.new(name='Cloth Waist Pins')
for v in cloth.data.vertices:
 value=max(0,min(1,(v.co.z-1.06)/.065));value=value*value*(3-2*value)
 if value:pin.add([v.index],value,'REPLACE')
for ob in [body,bpy.data.objects['QA Ground - contact reference only']]:
 bpy.ops.object.select_all(action='DESELECT');ob.hide_set(False);ob.select_set(True);bpy.context.view_layer.objects.active=ob;bpy.ops.object.modifier_add(type='COLLISION');ob.collision.thickness_outer=.004;ob.collision.thickness_inner=.001;ob.collision.cloth_friction=8
mod=cloth.modifiers.new('Cloth contact - original panels only','CLOTH');st=mod.settings;st.quality=10;st.mass=.15;st.air_damping=3;st.tension_stiffness=35;st.compression_stiffness=35;st.shear_stiffness=20;st.bending_stiffness=2;st.vertex_group_mass=pin.name;st.pin_stiffness=1;st.time_scale=1
co=mod.collision_settings;co.use_collision=True;co.distance_min=.004;co.collision_quality=6;co.use_self_collision=False
mod.point_cache.frame_start=0;mod.point_cache.frame_end=96
bpy.ops.wm.save_as_mainfile(filepath=str(W/'goblin-cloth-simulation.blend'),compress=True)
frames=[];stats=[]
for f in range(97):
 s.frame_set(f);bpy.context.view_layer.update();dg=bpy.context.evaluated_depsgraph_get();ev=cloth.evaluated_get(dg);v=np.empty(len(ev.data.vertices)*3,dtype=np.float32);ev.data.vertices.foreach_get('co',v);v=v.reshape(-1,3).copy();assert len(v)==len(cloth.data.vertices) and np.isfinite(v).all()
 m=np.array(ev.matrix_world);world=v@m[:3,:3].T+m[:3,3];raw_min=float(world[:,2].min())
 # Final contact projection removes the solver's small residual floor penetration.
 lift=np.maximum(.001-world[:,2],0);v+=lift[:,None]*np.linalg.inv(m)[:3,2][None,:]
 frames.append(v);world=v@m[:3,:3].T+m[:3,3];stats.append({'frame':f,'raw_cloth_min_z':raw_min,'contact_projection_max_m':float(lift.max()),'cloth_min_z':float(world[:,2].min()),'bounds':(world.max(axis=0)-world.min(axis=0)).tolist()})
 if f%12==0:print('CLOTH FRAME',f,stats[-1],flush=True)
# Preserve original rest geometry as Basis, then store evaluated original cloth only.
for m in list(cloth.modifiers):cloth.modifiers.remove(m)
cloth.shape_key_add(name='Original source cloth rest geometry')
for f,v in enumerate(frames):
 k=cloth.shape_key_add(name=f'Cloth baked {f:03}');k.data.foreach_set('co',v.ravel());k.value=0
 for fr,val in ([(f-1,0),(f,1)] if f==len(frames)-1 else [(f-1,0),(f,1),(f+1,0)]):k.value=val;k.keyframe_insert(data_path='value',frame=fr)
 k.value=0
ka=cloth.data.shape_keys.animation_data.action
for l in ka.layers:
 for st in l.strips:
  for bag in st.channelbags:
   for c in bag.fcurves:
    for k in c.keyframe_points:k.interpolation='LINEAR'
cloth['source_components']=[34058,34362,35174];cloth['bake']='Original cloth physics, frames 0-96; keys avoid external cache dependency'
# Freeze the entire final pose, including cloth, at frame 96; preview resets only at loop boundary.
s.frame_start=0;s.frame_end=96;s.frame_set(0);s['status']='Goblin full body and cloth repair; pending final audit';s.name='Goblin - Defeat review'
bpy.ops.wm.save_as_mainfile(filepath=str(W/'goblin-defeat-review.blend'),compress=True)
(W/'cloth-cleanup-report.json').write_text(json.dumps({'original_components':[34058,34362,35174],'cloth_vertices':len(cloth.data.vertices),'body_vertices':len(body.data.vertices),'combined_vertices':len(body.data.vertices)+len(cloth.data.vertices),'physics':'Blender cloth on existing panels; body and QA floor collision; waist pins','portable_bake':'97 per-frame shape keys, no external cache needed for playback','frames':stats},indent=2))
for view,loc in {'front45':(-4,-4,2.4),'left':(-6,.4,1.2),'back45':(4,4.4,2.4)}.items():
 s.camera.location=loc;s.camera.rotation_euler=(Vector((0,.4,.75))-s.camera.location).to_track_quat('-Z','Y').to_euler()
 for f in [0,18,30,36,54,72,96]:
  s.frame_set(f);s.render.filepath=str(O/f'{view}-{f:03}.png');bpy.ops.render.render(write_still=True)
print('CLOTH BAKED',flush=True)
