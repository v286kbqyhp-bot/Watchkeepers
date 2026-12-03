"""White robe physics study driven by a source-derived proxy; preserve source mesh detail."""
import bpy,bmesh,json,math,time
raise RuntimeError('EIRVANNA paused by user on 2026-11-30. Do not resume this experiment without renewed user instruction.')
import numpy as np
from pathlib import Path
from mathutils import Vector
R=Path(__file__).resolve().parents[4];W=R/'art-work/3d/characters/eirvanna';OUT=R/'art-work/2d/characters/eirvanna/cloth';OUT.mkdir(parents=True,exist_ok=True)
bpy.ops.wm.open_mainfile(filepath=str(W/'bound-review.blend'),load_ui=False)
s=bpy.context.scene;body=bpy.data.objects['Mesh_0'];rig=bpy.data.objects['eirvanna fitted rig'];s.frame_set(0)
# Retain source proportions while reducing simulation cost. Proxy is never visible in final rendering.
proxy=body.copy();proxy.data=body.data.copy();s.collection.objects.link(proxy);proxy.name='EIRVANNA - source-derived cloth driver'
for mod in list(proxy.modifiers):proxy.modifiers.remove(mod)
bpy.ops.object.select_all(action='DESELECT');proxy.select_set(True);bpy.context.view_layer.objects.active=proxy
m=proxy.modifiers.new('Source cloth proxy decimation','DECIMATE');m.ratio=8000/len(proxy.data.polygons);bpy.ops.object.modifier_apply(modifier=m.name)
bm=bmesh.new();bm.from_mesh(proxy.data);bmesh.ops.remove_doubles(bm,verts=list(bm.verts),dist=.0002);bmesh.ops.triangulate(bm,faces=list(bm.faces));bmesh.ops.dissolve_degenerate(bm,dist=.00001,edges=list(bm.edges));bm.to_mesh(proxy.data);bm.free()
# Smoothly pin the body, hair, hands and garment attachments. Cloth is free only away from attachment bands.
pin=proxy.vertex_groups.new(name='Cloth fixed attachments');free=proxy.vertex_groups.new(name='Cloth moving garment')
region=proxy.vertex_groups.get('Cloth Simulation Region').index
for v in proxy.data.vertices:
 is_cloth=any(g.group==region and g.weight>.5 for g in v.groups)
 amount=0.
 if is_cloth:
  amount=max(0,min(1,(1.40-v.co.z)/.65))*.50
 pin.add([v.index],1.-amount,'REPLACE')
 if amount>.05:free.add([v.index],1.,'REPLACE')
arm=proxy.modifiers.new('Fitted skeleton input','ARMATURE');arm.object=rig;arm.use_deform_preserve_volume=True
cloth=proxy.modifiers.new('White robe cloth study','CLOTH');st=cloth.settings;st.quality=8;st.mass=.25;st.air_damping=4;st.tension_stiffness=18;st.compression_stiffness=18;st.shear_stiffness=12;st.bending_stiffness=.8;st.tension_damping=8;st.compression_damping=8;st.shear_damping=8;st.bending_damping=1.;st.vertex_group_mass=pin.name;st.pin_stiffness=1.;st.use_dynamic_mesh=True;st.effector_weights.gravity=.08
cc=cloth.collision_settings;cc.use_collision=True;cc.collision_quality=4;cc.distance_min=.003;cc.use_self_collision=True;cc.self_distance_min=.002;cc.self_friction=5;cc.vertex_group_self_collisions=free.name
# Separate pinned body surface acts as a collider; it is derived from the same existing model.
collider=proxy.copy();collider.data=proxy.data.copy();s.collection.objects.link(collider);collider.name='EIRVANNA - source body collision surface'
for m in list(collider.modifiers):collider.modifiers.remove(m)
bm=bmesh.new();bm.from_mesh(collider.data);bm.verts.ensure_lookup_table();layer=bm.verts.layers.deform.active
remove=[]
for v in bm.verts:
 if layer and v[layer].get(region,0)>.5:remove.append(v)
bmesh.ops.delete(bm,geom=remove,context='VERTS');bm.to_mesh(collider.data);bm.free()
a=collider.modifiers.new('Body collision follows skeleton','ARMATURE');a.object=rig;a.use_deform_preserve_volume=True
c=collider.modifiers.new('Body collision','COLLISION');collider.collision.thickness_outer=.003;collider.collision.thickness_inner=.001
collider.hide_render=True;collider.display_type='WIRE'
# All high-detail vertices follow one proxy chain, avoiding doubled armature deformation.
for m in list(body.modifiers):body.modifiers.remove(m)
surf=body.modifiers.new('Cloth driver - original high detail','SURFACE_DEFORM');surf.target=proxy;surf.falloff=4.
bpy.context.view_layer.objects.active=body;body.select_set(True);proxy.select_set(False)
s.frame_set(0);bpy.context.view_layer.update();print('BIND_SURFACE',len(body.data.vertices),len(proxy.data.vertices),flush=True)
bpy.ops.object.surfacedeform_bind(modifier=surf.name)
assert surf.is_bound,'Surface bind failed'
proxy.hide_render=True;proxy.display_type='WIRE'
# Existing binding-check action drives the cloth; no new performance is substituted.
s.frame_start=1;s.frame_end=60;cloth.point_cache.frame_start=1;cloth.point_cache.frame_end=60
s.camera.location=(-3,-6,1.8);s.camera.rotation_euler=(Vector((.1,0,.95))-s.camera.location).to_track_quat('-Z','Y').to_euler();s.camera.data.ortho_scale=2.25
bpy.ops.wm.save_as_mainfile(filepath=str(W/'cloth-review.blend'),compress=True)
print('BAKE_CLOTH',flush=True)
with bpy.context.temp_override(point_cache=cloth.point_cache):bpy.ops.ptcache.bake(bake=True)
print('BAKED',cloth.point_cache.is_baked,flush=True)
metrics=[]
for f in [1,10,20,30,40,50,60]:
 s.frame_set(f);dg=bpy.context.evaluated_depsgraph_get();dg.update();ev=proxy.evaluated_get(dg)
 points=np.array([tuple(v.co) for v in ev.data.vertices]);metrics.append({'frame':f,'finite':bool(np.isfinite(points).all()),'min':points.min(axis=0).tolist(),'max':points.max(axis=0).tolist()})
 if f in [1,20,40,60]:s.render.filepath=str(OUT/f'cloth-{f:03}.png');bpy.ops.render.render(write_still=True)
assert all(m['finite'] for m in metrics)
s.frame_set(1);bpy.ops.wm.save_as_mainfile(filepath=str(W/'cloth-review.blend'),compress=True)
(W/'cloth-report.json').write_text(json.dumps({'proxy_vertices':len(proxy.data.vertices),'high_detail_vertices':len(body.data.vertices),'surface_bound':surf.is_bound,'cache_baked':cloth.point_cache.is_baked,'range':[1,60],'body_collision_source':'same source model, garment region excluded; not a complete hidden nude body','settings':{'quality':8,'gravity_factor':.08,'collision_distance_m':.003,'self_collision':True,'pin_minimum':.5},'samples':metrics,'status':'physics study; large motions and defeat not certified'},ensure_ascii=False,indent=2)+'\n')
print('CLOTH_COMPLETE',flush=True)
