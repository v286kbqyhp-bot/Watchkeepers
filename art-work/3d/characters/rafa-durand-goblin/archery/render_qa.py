import bpy,json,hashlib
from pathlib import Path
from mathutils import Vector
O=Path(__file__).resolve().parent;F=O/'goblin-archery-low-memory-review.blend';bpy.ops.wm.open_mainfile(filepath=str(F));s=bpy.context.scene;out=O/'qa';out.mkdir(exist_ok=True)
s.render.engine='BLENDER_WORKBENCH';s.display.shading.light='STUDIO';s.display.shading.color_type='TEXTURE';s.display.shading.show_shadows=False;s.render.resolution_x=s.render.resolution_y=700;s.render.resolution_percentage=100
center=Vector((0,-.1,1.0))
for n,loc in {'front':(0,-6,1.5),'back':(0,6,1.5),'left':(-6,0,1.5),'right':(6,0,1.5),'front-oblique':(-4,-6,2.4),'back-oblique':(4,6,2.4)}.items():
 s.camera.location=loc;s.camera.rotation_euler=(center-s.camera.location).to_track_quat('-Z','Y').to_euler();s.camera.data.ortho_scale=2.6
 for f in [0,25,70,105,110,144]:
  s.frame_set(f);s.render.filepath=str(out/f'{n}-{f:03}.png');bpy.ops.render.render(write_still=True)
s.camera.location=(-4,-6,2.4);s.camera.rotation_euler=(Vector((0,-.1,1.35))-s.camera.location).to_track_quat('-Z','Y').to_euler();s.camera.data.ortho_scale=1.55
for f in [0,6,12,18,24,100,103,106,109,112,125,140]:
 s.frame_set(f);s.render.filepath=str(out/f'contact-{f:03}.png');bpy.ops.render.render(write_still=True)
(out/'version.json').write_text(json.dumps({'file':F.name,'sha256':hashlib.sha256(F.read_bytes()).hexdigest()},indent=2))
