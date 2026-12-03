"""User-requested reduced-mesh review copy. Original approved project is never saved."""
import bpy,numpy as np,json,hashlib,time
from pathlib import Path
W=Path(__file__).resolve().parent;source=W/'druid-floating-attacks-review.blend';source_sha=hashlib.sha256(source.read_bytes()).hexdigest();bpy.ops.wm.open_mainfile(filepath=str(source),load_ui=False);s=bpy.data.scenes['01 Druid - Floating staff'];bpy.context.window.scene=s;s.frame_set(0);body=bpy.data.objects['Mesh_0'];mesh=body.data;count=len(mesh.vertices)
def co(data):
 a=np.empty(len(data)*3,np.float32);data.foreach_get('co',a);return a.reshape(-1,3)
keys=mesh.shape_keys;basis_name=keys.key_blocks[0].name;basis=co(keys.key_blocks[0].data);shape_action=keys.animation_data.action;shape_slot=keys.animation_data.action_slot;spec=[]
for i,key in enumerate(list(keys.key_blocks)[1:]):
 name=f'lod_shape_delta_{i}';attr=mesh.attributes.new(name=name,type='FLOAT_VECTOR',domain='POINT');attr.data.foreach_set('vector',(co(key.data)-basis).reshape(-1));spec.append({'attribute':name,'name':key.name,'min':key.slider_min,'max':key.slider_max,'relative':key.relative_key.name})
original={'vertices':count,'polygons':len(mesh.polygons),'shape_action':shape_action.name,'body_action':bpy.data.objects['Druid shared casting rig'].animation_data.action.name,'uv_layers':[u.name for u in mesh.uv_layers]};body.shape_key_clear();mesh.vertices.foreach_set('co',basis.reshape(-1));arm=next(m for m in body.modifiers if m.type=='ARMATURE');arm.show_viewport=False;arm.show_render=False
bpy.ops.object.select_all(action='DESELECT');body.select_set(True);bpy.context.view_layer.objects.active=body
modifier=body.modifiers.new('Baked preview reduction to ten percent','DECIMATE');modifier.ratio=.10;modifier.use_collapse_triangulate=True
start=time.perf_counter();bpy.ops.object.modifier_apply(modifier=modifier.name);print('DECIMATED',len(body.data.vertices),len(body.data.polygons),'seconds',time.perf_counter()-start,flush=True)
mesh=body.data;newbasis=co(mesh.vertices);body.shape_key_add(name=basis_name,from_mix=False)
for item in spec:
 attr=mesh.attributes.get(item['attribute']);assert attr and len(attr.data)==len(mesh.vertices),item['attribute'];delta=np.empty(len(mesh.vertices)*3,np.float32);attr.data.foreach_get('vector',delta);assert np.isfinite(delta).all();key=body.shape_key_add(name=item['name'],from_mix=False);key.data.foreach_set('co',newbasis.reshape(-1)+delta);key.slider_min=item['min'];key.slider_max=item['max'];key.value=0;mesh.attributes.remove(attr)
mesh.shape_keys.animation_data_create();mesh.shape_keys.animation_data.action=shape_action;mesh.shape_keys.animation_data.action_slot=shape_slot
for item in spec:mesh.shape_keys.key_blocks[item['name']].relative_key=mesh.shape_keys.key_blocks[item['relative']]
arm.show_viewport=True;arm.show_render=True;body['preview_only']='Reduced copy of approved Druid; original high-resolution blend remains the source.'
for sc in bpy.data.scenes:
 sc['status']='Reduced-mesh preview pending visual review';sc.render.engine='BLENDER_EEVEE';sc.sync_mode='FRAME_DROP';sc.frame_set(0)
for screen in bpy.data.screens:
 for a in screen.areas:
  if a.type=='VIEW_3D':
   sp=a.spaces.active;sp.shading.type='SOLID';sp.shading.color_type='TEXTURE';sp.shading.light='STUDIO';sp.shading.show_shadows=False;sp.shading.show_cavity=False;sp.overlay.show_overlays=False;sp.region_3d.view_perspective='CAMERA';sp.region_3d.view_camera_zoom=12
file=W/'druid-reduced-preview.blend';bpy.ops.wm.save_as_mainfile(filepath=str(file),compress=True);assert hashlib.sha256(source.read_bytes()).hexdigest()==source_sha
report={'source_file':source.name,'source_sha256':source_sha,'file':file.name,'sha256':hashlib.sha256(file.read_bytes()).hexdigest(),'original':original,'reduced':{'vertices':len(mesh.vertices),'polygons':len(mesh.polygons),'shape_keys':len(mesh.shape_keys.key_blocks),'uv_layers':[u.name for u in mesh.uv_layers]},'method':'Apply decimation once to rest mesh, interpolate point attributes containing each original shape-key displacement, restore same key names/action and armature weights. No per-frame decimation.','original_bytes':source.stat().st_size,'reduced_bytes':file.stat().st_size,'status':'pending visual and native performance verification'};(W/'reduced-preview-build.json').write_text(json.dumps(report,indent=2));print(json.dumps(report),flush=True)
