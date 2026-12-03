import bpy,json,hashlib,sys
from pathlib import Path
from mathutils import Vector
O=Path(__file__).resolve().parent;kind=sys.argv[sys.argv.index('--')+1];F=O/f'{kind}-hammer-low-memory-review.blend';bpy.ops.wm.open_mainfile(filepath=str(F));s=bpy.context.scene;out=O/(kind+'-qa');out.mkdir(exist_ok=True)
s.render.engine='BLENDER_WORKBENCH';s.display.shading.color_type='TEXTURE';s.display.shading.show_shadows=False;s.render.resolution_x=s.render.resolution_y=700;s.render.resolution_percentage=100
if kind.startswith('elf'):
 s.render.engine='BLENDER_EEVEE';s.render.use_persistent_data=True;s.eevee.taa_render_samples=8
center=Vector((0,-.45,1.65 if kind=='elf-air' else 1.2));frames=[0,20,26,32,67,99] if kind.startswith('elf') else [0,31,82,87,115,179]
for n,loc in {'front':(0,-6,1.5),'back':(0,6,1.5),'left':(-6,0,1.5),'right':(6,0,1.5),'front-oblique':(-4,-6,2.4),'back-oblique':(4,6,2.4)}.items():
 s.camera.location=loc;s.camera.rotation_euler=(center-s.camera.location).to_track_quat('-Z','Y').to_euler();s.camera.data.ortho_scale=3.8
 for f in frames:
  s.frame_set(f);s.render.filepath=str(out/f'{n}-{f:03}.png');bpy.ops.render.render(write_still=True)
s.camera.location=(-4,-6,2.4);s.camera.rotation_euler=(center-s.camera.location).to_track_quat('-Z','Y').to_euler()
for f in (list(range(20,41,2))+[60,80,95] if kind.startswith('elf') else list(range(80,90))+[108,128,145]):
 s.frame_set(f);s.render.filepath=str(out/f'continuous-{f:03}.png');bpy.ops.render.render(write_still=True)
(out/'version.json').write_text(json.dumps({'file':F.name,'sha256':hashlib.sha256(F.read_bytes()).hexdigest()},indent=2))
