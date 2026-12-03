"""Render V2 body and project the existing staff VFX onto the gem for offline compositing."""
import bpy,json,hashlib
from pathlib import Path
from mathutils import Vector
from bpy_extras.object_utils import world_to_camera_view
O=Path(__file__).resolve().parent;R=O.parents[3];P=R/'art-work/2d/characters/elf-silver-armor/hold-cast-v2'
bpy.ops.wm.open_mainfile(filepath=str(O/'hold-cast-v2.blend'),load_ui=False)
s=bpy.context.scene;s.render.resolution_x=512;s.render.resolution_y=512;s.cycles.samples=16
meta=json.loads((P/'timing.json').read_text());gem=bpy.data.objects['05 | FLOATING CUT GEM'];mat=gem.data.materials[0];node=mat.node_tree.nodes.get('Principled BSDF');base=node.inputs['Emission Strength'].default_value
for f in meta['frames']:
 i=f['frame'];s.frame_set(i);node.inputs['Emission Strength'].default_value=base*(1+.68*f['charge']+.55*f['flash']);node.inputs['Emission Strength'].keyframe_insert(data_path='default_value',frame=i)
s.frame_set(60);bpy.ops.wm.save_as_mainfile(filepath=str(O/'hold-cast-v2.blend'))
(P/'base-frames').mkdir(exist_ok=True);projected=[]
for f in meta['frames']:
 i=f['frame'];s.frame_set(i);dg=bpy.context.evaluated_depsgraph_get();dg.update()
 point=bpy.data.objects['GemRig'].matrix_world.translation;ndc=world_to_camera_view(s,s.camera,point)
 bounds=[]
 for obj in s.objects:
  if obj.type=='MESH' and not obj.hide_render:
   eo=obj.evaluated_get(dg);bounds.extend(world_to_camera_view(s,s.camera,eo.matrix_world@Vector(c)) for c in eo.bound_box)
 item=dict(f);item['gem_px']=[ndc.x*128,(1-ndc.y)*128];item['camera_clipped']=any(p.x<0 or p.x>1 or p.y<0 or p.y>1 for p in bounds)
 boots=bpy.data.objects['Boat'].evaluated_get(dg);item['boot_min_z']=min((boots.matrix_world@v.co).z for v in boots.data.vertices)
 projected.append(item)
 if i%2==0:
  s.render.filepath=str(P/'base-frames'/f'{i//2:03d}.png');bpy.ops.render.render(write_still=True)
# Inspect shoulder, sleeve, skirt and hand from the opposite side at the held pose.
s.frame_set(60);oldpos=s.camera.location.copy();oldrot=s.camera.rotation_euler.copy()
for name,loc in [('back',(2,5,2.3)),('side',(-5,-1,2.0))]:
 s.camera.location=loc;s.camera.rotation_euler=(Vector((-.1,-.18,.85))-s.camera.location).to_track_quat('-Z','Y').to_euler();s.render.filepath=str(P/f'hold-{name}.png');bpy.ops.render.render(write_still=True)
s.camera.location=oldpos;s.camera.rotation_euler=oldrot
meta['frames']=projected;meta['render_size']=[512,512];meta['body_source_fps']=30;meta['preview_fps']=15;meta['effects_integrated']=False
(P/'timing.json').write_text(json.dumps(meta,ensure_ascii=False,indent=2)+'\n')
print('VALIDATION',json.dumps({'frames':len(projected),'clipped':sum(f['camera_clipped'] for f in projected),'boot_range':[min(f['boot_min_z'] for f in projected),max(f['boot_min_z'] for f in projected)]}))
