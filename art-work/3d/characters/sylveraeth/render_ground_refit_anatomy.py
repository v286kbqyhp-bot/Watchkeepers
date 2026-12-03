"""Diagnostic-only copies of existing evaluated leg polygons; no saved mesh edits."""
import bpy,numpy as np,json,hashlib
from pathlib import Path
from mathutils import Vector
W=Path(__file__).resolve().parent;R=W.parents[3];out=R/'art-work/2d/characters/sylveraeth/ground-idle-anatomy-refit-review/anatomy';out.mkdir(parents=True,exist_ok=True)
masks=np.load(W/'ground-idle-anatomy-refit-masks.npz');mask=set(np.concatenate([masks['r'],masks['l']]).tolist());views={'front':(0,-7,.5),'back':(0,7,.5),'left':(-7,0,.5),'right':(7,0,.5),'front45':(-4,-6,1.5),'back45':(4,6,1.5),'top':(-.1,-.2,7),'sole':(-.1,-.2,-7)};receipt={}
for kind,filename in [('fixed','druid-ground-idle-anatomy-refit-review.blend')]:
 file=W/filename;bpy.ops.wm.open_mainfile(filepath=str(file),load_ui=False);s=bpy.context.scene;b=bpy.data.objects[s['body']];r=bpy.data.objects[s['rig']]
 if kind=='rest':
  for ob in [r,b.parent,b.parent.parent]:ob.animation_data_clear();ob.location=(0,0,0)
  for pb in r.pose.bones:pb.matrix_basis.identity()
  b.data.shape_keys.animation_data_clear()
  for k in b.data.shape_keys.key_blocks:k.value=0
 s.frame_set(0);bpy.context.view_layer.update();dg=bpy.context.evaluated_depsgraph_get();ev=b.evaluated_get(dg);mesh=bpy.data.meshes.new_from_object(ev,depsgraph=dg)
 verts=[v.co[:] for v in mesh.vertices];faces=[list(p.vertices) for p in mesh.polygons if all(i in mask for i in p.vertices)]
 diagnostic=bpy.data.meshes.new('QA exact leg surfaces');diagnostic.from_pydata(verts,[],faces);diagnostic.update();obj=bpy.data.objects.new('QA isolated source legs',diagnostic);s.collection.objects.link(obj);obj.matrix_world=ev.matrix_world.copy()
 for ob in s.objects:
  if ob.type=='MESH' and ob!=obj:ob.hide_render=True
 for p in diagnostic.polygons:p.use_smooth=True
 s.render.engine='BLENDER_WORKBENCH';s.display.shading.color_type='SINGLE';s.display.shading.single_color=(.65,.65,.65);s.display.shading.light='STUDIO';s.display.shading.show_cavity=True;s.display.shading.show_shadows=True;s.render.resolution_x=s.render.resolution_y=900;s.render.resolution_percentage=100
 for name,pos in views.items():
  s.camera.location=pos;target=Vector((-.1,-.16,.40));s.camera.rotation_euler=(target-s.camera.location).to_track_quat('-Z','Y').to_euler();s.camera.data.ortho_scale=.95
  if name in ['top','sole']:
   target=Vector((-.1,-.25,.12));s.camera.rotation_euler=(target-s.camera.location).to_track_quat('-Z','Y').to_euler();s.camera.data.ortho_scale=.65
  s.render.filepath=str(out/f'{kind}-{name}.png');bpy.ops.render.render(write_still=True)
 receipt[kind]={'file':filename,'sha256':hashlib.sha256(file.read_bytes()).hexdigest(),'frame':0,'views':list(views)}
(out/'receipt.json').write_text(json.dumps(receipt,indent=2))
