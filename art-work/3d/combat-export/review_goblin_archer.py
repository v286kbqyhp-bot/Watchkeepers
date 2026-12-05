"""Read-only multi-angle audit of the original archer and bow carry adaptation."""
import bpy,json,hashlib
from pathlib import Path
from mathutils import Vector
R=Path(__file__).resolve().parents[3]; A=R/'art-work/3d/characters/rafa-durand-goblin/archery'; O=R/'docs/art/battle/goblin-archer-20261203';O.mkdir(parents=True,exist_ok=True)
views={'front':(0,-6,1.5),'back':(0,6,1.5),'left':(-6,0,1.5),'right':(6,0,1.5),'front-oblique':(-4,-6,2.4),'back-oblique':(4,6,2.4)}
records=[]
for file in ['goblin-archery-shoulder-refit-review.blend','goblin-archer-carry-review.blend']:
 bpy.ops.wm.open_mainfile(filepath=str(A/file),load_ui=False)
 for s in list(bpy.data.scenes):
  bpy.context.window.scene=s; key=s.name.replace(' ','_');frames=([0,25,70,105,110,144] if 'shoulder' in file else sorted({s.frame_start,(s.frame_start+s.frame_end)//2,s.frame_end}))
  s.render.engine='BLENDER_WORKBENCH';s.display.shading.light='STUDIO';s.display.shading.color_type='TEXTURE';s.display.shading.show_shadows=False;s.render.resolution_x=s.render.resolution_y=360;s.render.resolution_percentage=100
  for name,loc in views.items():
   s.camera.location=loc;s.camera.rotation_euler=(Vector((0,-.1,1))-s.camera.location).to_track_quat('-Z','Y').to_euler();s.camera.data.ortho_scale=2.85
   for f in frames:
    s.frame_set(f);s.render.filepath=str(O/f'{key}-{name}-{f:03}.png');bpy.ops.render.render(write_still=True)
  records.append({'file':file,'sha256':hashlib.sha256((A/file).read_bytes()).hexdigest(),'scene':s.name,'frames':frames,'views':list(views)})
(O/'multi-angle-sources.json').write_text(json.dumps(records,indent=2))
