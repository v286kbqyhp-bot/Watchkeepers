"""Render and check the saved Blender draft, including every attack frame."""
import bpy,json,math,hashlib
from pathlib import Path
from mathutils import Vector
from bpy_extras.object_utils import world_to_camera_view
O=Path(__file__).resolve().parent;R=O.parents[3]
P=R/'art-work/2d/characters/elf-silver-armor';P.mkdir(parents=True,exist_ok=True)
(P/'frames').mkdir(exist_ok=True)
blend=O/'elf-silver-attack.blend';bpy.ops.wm.open_mainfile(filepath=str(blend),load_ui=False)
sc=bpy.context.scene;sc.cycles.samples=20;sc.render.resolution_x=512;sc.render.resolution_y=512
report={'blend_sha256':hashlib.sha256(blend.read_bytes()).hexdigest(),'blender':bpy.app.version_string,'frames':[],'missing_connected_images':[],'mesh_weights':[],'limitations':['Original Bag_Roughness.png and Cloth_Opacity.png are absent; scalar defaults are review-only.','No independent cloth/hair dynamics, Godot integration, gameplay hit events, or Windows verification.']}
for mat in bpy.data.materials:
 if not mat.node_tree:continue
 for n in mat.node_tree.nodes:
  if n.type=='TEX_IMAGE' and n.image and any(o.is_linked for o in n.outputs):
   img=n.image
   if not img.packed_file and not Path(bpy.path.abspath(img.filepath)).is_file():report['missing_connected_images'].append(img.name)
for obj in sc.objects:
 if obj.type=='MESH' and obj.get('source_asset'):
  sums=[sum(g.weight for g in v.groups) for v in obj.data.vertices]
  report['mesh_weights'].append({'name':obj.name,'vertices':len(sums),'unweighted':sum(s<.99 for s in sums),'max_sum_error':max(abs(s-1) for s in sums)})
for f in range(24):
 sc.frame_set(f);dg=bpy.context.evaluated_depsgraph_get();dg.update()
 points=[];bootmin=100
 for obj in sc.objects:
  if obj.type!='MESH' or obj.hide_render:continue
  eo=obj.evaluated_get(dg)
  points.extend(world_to_camera_view(sc,sc.camera,eo.matrix_world@Vector(c)) for c in eo.bound_box)
  if obj.name=='Boat':bootmin=min((eo.matrix_world@v.co).z for v in eo.data.vertices)
 bounds=[min(v.x for v in points),min(v.y for v in points),max(v.x for v in points),max(v.y for v in points)]
 report['frames'].append({'frame':f,'boot_min_z':bootmin,'projected_bounds':bounds,'camera_clipped':any(b<0 for b in bounds[:2]) or any(b>1 for b in bounds[2:])})
 sc.render.filepath=str(P/'frames'/f'{f:03d}.png');bpy.ops.render.render(write_still=True)
# Additional views at the release frame expose hidden attachment and sleeve issues.
sc.frame_set(15);sc.render.resolution_x=640;sc.render.resolution_y=640
for name,loc in [('side',(5,0,1.9)),('back',(-2,5,2.4))]:
 cam=sc.camera;cam.location=loc;cam.rotation_euler=(Vector((.15,0,.85))-cam.location).to_track_quat('-Z','Y').to_euler()
 sc.render.filepath=str(P/f'attack-{name}.png');bpy.ops.render.render(write_still=True)
(O/'validation.json').write_text(json.dumps(report,ensure_ascii=False,indent=2)+'\n')
print('REPORT',json.dumps({'missing':report['missing_connected_images'],'clipped':sum(f['camera_clipped'] for f in report['frames']),'boot_z_range':[min(f['boot_min_z'] for f in report['frames']),max(f['boot_min_z'] for f in report['frames'])]}))
