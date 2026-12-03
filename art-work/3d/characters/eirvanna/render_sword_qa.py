import bpy,json,hashlib,sys
from pathlib import Path
from mathutils import Vector
O=Path(__file__).resolve().parent;kind=sys.argv[sys.argv.index('--')+1];F=O/f'eirvanna-{kind}-sword-fast-downslash-review.blend';bpy.ops.wm.open_mainfile(filepath=str(F));s=bpy.context.scene;out=O/f'{kind}-sword-qa';out.mkdir(exist_ok=True)
s.render.engine='BLENDER_WORKBENCH';s.display.shading.light='STUDIO';s.display.shading.color_type='TEXTURE';s.display.shading.show_shadows=False;s.render.resolution_x=s.render.resolution_y=700;s.render.resolution_percentage=100
center=Vector((0,-.55,1.0))
for n,loc in {'front':(0,-6,1.5),'back':(0,6,1.5),'left':(-6,0,1.5),'right':(6,0,1.5),'front-oblique':(-4,-6,2.4),'back-oblique':(4,6,2.4)}.items():
 s.camera.location=loc;s.camera.rotation_euler=(center-s.camera.location).to_track_quat('-Z','Y').to_euler();s.camera.data.ortho_scale=3.8
 for f in [0,31,82,87,115,179]:
  s.frame_set(f);s.render.filepath=str(out/f'{n}-{f:03}.png');bpy.ops.render.render(write_still=True)

s.camera.location=(-4,-6,2.4);s.camera.rotation_euler=(center-s.camera.location).to_track_quat('-Z','Y').to_euler()
for f in [75,80,81,82,83,84,85,86,87,88,93,105,125,145]:
 s.frame_set(f);s.render.filepath=str(out/f'continuous-{f:03}.png');bpy.ops.render.render(write_still=True)
(out/'version.json').write_text(json.dumps({'file':F.name,'sha256':hashlib.sha256(F.read_bytes()).hexdigest()},indent=2))
