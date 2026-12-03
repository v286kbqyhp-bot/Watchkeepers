"""Source-derived proxy cloth for the Druid cape and long hair, baked back to source topology."""
import bpy,bmesh,numpy as np,json,sys,struct,hashlib
from pathlib import Path
from mathutils.bvhtree import BVHTree
from mathutils import Vector
W=Path(__file__).resolve().parent
LIMIT=55 if '--trial' in sys.argv else 120
bpy.ops.wm.open_mainfile(filepath=str(W/'druid-fall-body-trial.blend'),load_ui=False);s=bpy.context.scene;s.frame_set(0)
body=bpy.data.objects[s['body']];rig=bpy.data.objects[s['rig']]
proxy=body.copy();proxy.data=body.data.copy();s.collection.objects.link(proxy);proxy.name='Original-derived cloth computation mesh';proxy.shape_key_clear()
bpy.ops.object.select_all(action='DESELECT');proxy.select_set(True);bpy.context.view_layer.objects.active=proxy
arm=next(m for m in proxy.modifiers if m.type=='ARMATURE');arm.show_viewport=False;arm.show_render=False
dec=proxy.modifiers.new('Simulation reduction only','DECIMATE');dec.ratio=.065;bpy.ops.object.modifier_apply(modifier=dec.name)
bm=bmesh.new();bm.from_mesh(proxy.data);bmesh.ops.remove_doubles(bm,verts=list(bm.verts),dist=.0003);bmesh.ops.dissolve_degenerate(bm,dist=.00001,edges=list(bm.edges));bm.to_mesh(proxy.data);bm.free();proxy.data.update();arm.show_viewport=True;arm.show_render=True
def coords(ob):
 a=np.empty(len(ob.data.vertices)*3,np.float32);ob.data.vertices.foreach_get('co',a);return a.reshape(-1,3)
pv=coords(proxy);hv=coords(body);npv=len(pv)
def smooth(a,b,x):t=np.clip((x-a)/(b-a),0,1);return t*t*(3-2*t)
free=np.empty(npv,np.float32);proxy.data.attributes['Fall cape free weight'].data.foreach_get('value',free)
r=np.linalg.norm((pv-[-.13,-.18,1.51])/[.17,.20,.18],axis=1)
hair=smooth(1.25,2.8,r)*np.maximum(smooth(1.34,1.48,pv[:,2]),smooth(-.02,.10,pv[:,1])*smooth(1.28,1.38,pv[:,2]))
free=np.maximum(free,hair)
pin=proxy.vertex_groups.new(name='Body and scalp fixed - cape hair free')
pinvals=np.rint((1-free)*100).astype(int)
for val in np.unique(pinvals):
 if val:pin.add(np.flatnonzero(pinvals==val).tolist(),float(val)/100,'REPLACE')
baseline=proxy.copy();baseline.data=proxy.data.copy();baseline.name='Deformed cloth baseline';s.collection.objects.link(baseline);baseline.hide_render=True
# Collider is extracted from this very model, excluding the free cape and hair.
collision=baseline.copy();collision.data=baseline.data.copy();collision.name='Original body collision surface';s.collection.objects.link(collision)
bm=bmesh.new();bm.from_mesh(collision.data);bm.verts.ensure_lookup_table();bmesh.ops.delete(bm,geom=[v for v in bm.verts if free[v.index]>.05],context='VERTS');bm.to_mesh(collision.data);bm.free()
for ob in [collision,bpy.data.objects['QA Ground - height reference only']]:
 bpy.ops.object.select_all(action='DESELECT');ob.select_set(True);bpy.context.view_layer.objects.active=ob;bpy.ops.object.modifier_add(type='COLLISION');ob.collision.thickness_outer=.004;ob.collision.thickness_inner=.002;ob.collision.cloth_friction=5
collision.hide_render=True
mod=proxy.modifiers.new('Cape hair contact simulation','CLOTH');st=mod.settings;st.quality=8;st.mass=.12;st.air_damping=3.;st.tension_stiffness=35;st.compression_stiffness=35;st.shear_stiffness=25;st.bending_stiffness=2.;st.vertex_group_mass=pin.name;st.pin_stiffness=12;st.use_dynamic_mesh=True
st.effector_weights.gravity=0;st.effector_weights.keyframe_insert(data_path='gravity',frame=0);st.effector_weights.keyframe_insert(data_path='gravity',frame=15);st.effector_weights.gravity=1;st.effector_weights.keyframe_insert(data_path='gravity',frame=22)
co=mod.collision_settings;co.use_collision=True;co.distance_min=.004;co.collision_quality=5;co.use_self_collision=False
mod.point_cache.frame_start=0;mod.point_cache.frame_end=LIMIT
# Map fine vertices to the source-derived rest triangles for displacement transfer.
proxy.data.calc_loop_triangles();tris=np.array([list(t.vertices) for t in proxy.data.loop_triangles],np.int32);tree=BVHTree.FromPolygons(pv.tolist(),tris.tolist(),all_triangles=True)
ti=np.empty(len(hv),np.int32);bary=np.empty((len(hv),3),np.float32)
for i,p in enumerate(hv):
 nearest,normal,index,dist=tree.find_nearest(Vector(p));ti[i]=index;a,b,c=pv[tris[index]];v0=b-a;v1=c-a;v2=np.array(nearest)-a;d00=v0@v0;d01=v0@v1;d11=v1@v1;d20=v2@v0;d21=v2@v1;den=d00*d11-d01*d01
 if abs(den)<1e-15:uv=(0.,0.)
 else:uv=((d11*d20-d01*d21)/den,(d00*d21-d01*d20)/den)
 bary[i]=[1-uv[0]-uv[1],uv[0],uv[1]]
hi_free=np.empty(len(hv),np.float32);body.data.attributes['Fall cape free weight'].data.foreach_get('value',hi_free)
rr=np.linalg.norm((hv-[-.13,-.18,1.51])/[.17,.20,.18],axis=1)
hh=smooth(1.25,2.8,rr)*np.maximum(smooth(1.34,1.48,hv[:,2]),smooth(-.02,.10,hv[:,1])*smooth(1.28,1.38,hv[:,2]))
hi_free=np.maximum(hi_free,hh)
blend_file=W/('druid-fall-cloth-trial.blend' if LIMIT<120 else 'druid-fall-cloth-simulation.blend')
proxy.hide_render=True;bpy.ops.wm.save_as_mainfile(filepath=str(blend_file),compress=True)
frames=[];stats=[];tri_indices=tris[ti]
for f in range(LIMIT+1):
 s.frame_set(f);dg=bpy.context.evaluated_depsgraph_get();dg.update();pr=coords(proxy.evaluated_get(dg));raw=coords(baseline.evaluated_get(dg));high=coords(body.evaluated_get(dg));diff=pr-raw
 delta=(diff[tri_indices]*bary[:,:,None]).sum(axis=1);high+=delta*hi_free[:,None]
 matrix=np.array(body.matrix_world);world=high@matrix[:3,:3].T+matrix[:3,3]
 # Exact floor clearance for free fine detail omitted by the coarse surface.
 lift=np.maximum(.003-world[:,2],0)*smooth(.05,.7,hi_free);high+=lift[:,None]*np.linalg.inv(matrix)[:3,2]
 assert np.isfinite(high).all() and np.max(np.abs(high))<8,(f,np.max(np.abs(high)))
 frames.append(high.astype(np.float32));stats.append({'frame':f,'max_proxy_displacement':float(np.linalg.norm(diff,axis=1).max()),'fine_floor_correction_max_m':float(lift.max()),'minimum_world_z_after':float((high@matrix[:3,:3].T+matrix[:3,3])[:,2].min())})
 if f%10==0:print('CLOTH',f,stats[-1],flush=True)
np.savez_compressed(W/('fall-cloth-trial-cache.npz' if LIMIT<120 else 'fall-cloth-cache.npz'),frames=np.array(frames),free=hi_free)
(W/('fall-cloth-trial-report.json' if LIMIT<120 else 'fall-cloth-report.json')).write_text(json.dumps({'proxy_vertices':npv,'source_vertices':len(hv),'frames':stats,'self_collision':False,'method':'Blender cloth on reduced original; original body and floor collisions; barycentric correction transfer; exact free-detail floor clearance'},indent=2))
# Bake the trial into ordinary shape keys for immediate visual inspection.
for ob in [proxy,baseline,collision]:bpy.data.objects.remove(ob,do_unlink=True)
for m in list(body.modifiers):body.modifiers.remove(m)
body.shape_key_clear();body.shape_key_add(name='Original rest geometry')
for f,points in enumerate(frames):
 k=body.shape_key_add(name=f'Fall baked {f:03}');k.data.foreach_set('co',points.ravel())
 for fr,value in ([(f-1,0),(f,1)] if f==LIMIT else [(f-1,0),(f,1),(f+1,0)]):k.value=value;k.keyframe_insert(data_path='value',frame=fr)
 k.value=0
for l in body.data.shape_keys.animation_data.action.layers:
 for st in l.strips:
  for bag in st.channelbags:
   for c in bag.fcurves:
    for k in c.keyframe_points:k.interpolation='LINEAR'
s.frame_end=LIMIT;s.frame_set(0)
file=W/('druid-fall-settled-trial.blend' if LIMIT<120 else 'druid-fall-review.blend');bpy.ops.wm.save_as_mainfile(filepath=str(file),compress=True);print('SAVED',file,flush=True)
