"""Lightweight native review derivative; preserve source, pose timing and weapon tracks."""
import bpy,json,hashlib,numpy as np
from pathlib import Path
from mathutils import Vector
from mathutils.kdtree import KDTree
O=Path(__file__).resolve().parent;src=O/'eirvanna-ground-sword-fast-downslash-review.blend';out=O/'eirvanna-ground-sword-downslash-lightweight-review.blend';bpy.ops.wm.open_mainfile(filepath=str(src));s=bpy.context.scene;s.frame_set(30);orig=max((o for o in s.objects if o.type=='MESH' and o.data.shape_keys and not o.hide_get() and not o.hide_render),key=lambda o:len(o.data.vertices));keys=orig.data.shape_keys;act=keys.animation_data.action;slot=keys.animation_data.action_slot
basis=np.empty((len(orig.data.vertices),3),dtype=np.float32);keys.key_blocks[0].data.foreach_get('co',basis.ravel());coords=np.empty_like(basis);keys.key_blocks[1].data.foreach_get('co',coords.ravel());delta=coords-basis
proxy=orig.copy();proxy.data=orig.data.copy();proxy.name='EIRVANNA lightweight review mesh';s.collection.objects.link(proxy);proxy.shape_key_clear();proxy.data.vertices.foreach_set('co',basis.ravel())
bpy.ops.object.select_all(action='DESELECT');proxy.hide_set(False);proxy.select_set(True);bpy.context.view_layer.objects.active=proxy
m=proxy.modifiers.new('Review reduction preserving UVs','DECIMATE');m.ratio=.12;bpy.ops.object.modifier_apply(modifier=m.name)
kd=KDTree(len(basis))
for i,co in enumerate(basis):kd.insert(co,i)
kd.balance();reduced=np.empty((len(proxy.data.vertices),3),dtype=np.float32);proxy.data.vertices.foreach_get('co',reduced.ravel());mapped=[];distances=[]
for v in reduced:
 _,i,dist=kd.find(v);mapped.append(i);distances.append(dist)
proxy.shape_key_add(name=keys.key_blocks[0].name);breath=proxy.shape_key_add(name=keys.key_blocks[1].name);breath.data.foreach_set('co',(reduced+delta[np.array(mapped)]).ravel());proxy.data.shape_keys.animation_data_create();proxy.data.shape_keys.animation_data.action=act;proxy.data.shape_keys.animation_data.action_slot=slot
# Preserve original sculpt in this file, but keep its million-vertex key evaluation disabled in review.
act.use_fake_user=True;keys.animation_data_clear();orig.hide_set(True);orig.hide_render=True;proxy.hide_render=False
s['review_status']='Lightweight derivative, source geometry retained hidden; pending native author review';s.frame_set(0);s.sync_mode='FRAME_DROP';bpy.ops.wm.save_as_mainfile(filepath=str(out),compress=True)
report={'source':src.name,'source_sha256':hashlib.sha256(src.read_bytes()).hexdigest(),'file':out.name,'sha256':hashlib.sha256(out.read_bytes()).hexdigest(),'original_vertices':len(basis),'review_vertices':len(reduced),'review_triangles':len(proxy.data.polygons),'breathing_action':act.name,'nearest_breath_delta_transfer_max_rest_distance':max(distances),'weapon_animation':'unchanged','source_file':'untouched','status':'pending visual and native check'};(O/'ground-sword-lightweight-build.json').write_text(json.dumps(report,indent=2));print(json.dumps(report),flush=True)
qa=O/'ground-sword-lightweight-qa';qa.mkdir(exist_ok=True);s.render.engine='BLENDER_WORKBENCH';s.display.shading.color_type='TEXTURE';s.render.resolution_x=s.render.resolution_y=600;s.render.resolution_percentage=100
for n,loc in {'front':(0,-6,1.5),'back':(0,6,1.5),'left':(-6,0,1.5),'right':(6,0,1.5),'front-oblique':(-4,-6,2.4),'back-oblique':(4,6,2.4)}.items():
 s.camera.location=loc;s.camera.rotation_euler=(Vector((0,-.45,1.2))-s.camera.location).to_track_quat('-Z','Y').to_euler();s.camera.data.ortho_scale=3.8
 for f in [0,87,115]:
  s.frame_set(f);s.render.filepath=str(qa/f'{n}-{f:03}.png');bpy.ops.render.render(write_still=True)
(qa/'version.json').write_text(json.dumps(report,indent=2))
