import bpy,sys,json,hashlib
from pathlib import Path
from mathutils import Vector
W=Path(__file__).resolve().parent;R=W.parents[3];file=W/'druid-ground-idle-anatomy-refit-fast-review.blend';mode=sys.argv[sys.argv.index('--')+1];out=R/'art-work/2d/characters/sylveraeth/ground-idle-anatomy-refit-fast-review'/mode;out.mkdir(parents=True,exist_ok=True)
bpy.ops.wm.open_mainfile(filepath=str(file),load_ui=False);s=bpy.context.scene;s.render.engine='BLENDER_EEVEE';s.render.resolution_percentage=100
if hasattr(s,'eevee') and hasattr(s.eevee,'taa_render_samples'):s.eevee.taa_render_samples=16
views={'front':(0,-7,1.2),'back':(0,7,1.2),'left':(-7,0,1.2),'right':(7,0,1.2),'front45':(-4,-6,2.5),'back45':(4,6,2.5)}
keys=[0,45,89]
if mode=='draft':jobs=[(v,0) for v in views];size=1000
elif mode=='angles':jobs=[(v,45) for v in views];size=700
elif mode=='close':jobs=[(v,f) for v in views for f in [0,45,89]];size=900
else:
 jobs=[(v,f) for v in ['front45','right'] for f in range(90)];size=480;s.render.engine='BLENDER_WORKBENCH';s.display.shading.light='STUDIO';s.display.shading.color_type='TEXTURE';s.display.shading.show_shadows=True;s.display.shading.show_cavity=True
for view,f in jobs:
 s.camera.location=views[view];target=Vector((-.1,-.1,.9));s.camera.data.ortho_scale=2.8
 if mode in ['close','draft']:target=Vector((-.1,-.15,.42));s.camera.data.ortho_scale=1.05
 if mode=='continuous' and view=='right':target=Vector((-.1,-.2,.45));s.camera.data.ortho_scale=1.2
 s.camera.rotation_euler=(target-s.camera.location).to_track_quat('-Z','Y').to_euler();s.render.resolution_x=s.render.resolution_y=size;s.frame_set(f);s.render.filepath=str(out/f'{view}-{f:03}.png');bpy.ops.render.render(write_still=True)
(out/'receipt.json').write_text(json.dumps({'file':file.name,'sha256':hashlib.sha256(file.read_bytes()).hexdigest(),'frames':jobs,'size':size},indent=2))
