import bpy,sys,json,hashlib
from pathlib import Path
from mathutils import Vector
W=Path(__file__).resolve().parent;R=W.parents[3]
args=sys.argv[sys.argv.index('--')+1:];file=W/args[0];mode=args[1];out=R/'art-work/2d/characters/sylveraeth'/file.stem/mode;out.mkdir(parents=True,exist_ok=True)
bpy.ops.wm.open_mainfile(filepath=str(file),load_ui=False);s=bpy.context.scene;s.render.engine='BLENDER_EEVEE';s.render.resolution_percentage=100
if hasattr(s,'eevee') and hasattr(s.eevee,'taa_render_samples'):s.eevee.taa_render_samples=16
views={'front':(0,-7,1.3),'back':(0,7,1.3),'left':(-7,.35,.9),'right':(7,.35,.9),'front45':(3.6,-7,3.4),'back45':(-3.6,7,3.4)}
last=min(120,s.frame_end)
if mode=='draft':jobs=[(v,f) for v in ['front45','left','back45'] for f in [0,30,45,last]];size=800
elif mode=='angles':jobs=[(v,f) for v in views for f in [0,24,36,45,60,last]];size=800
elif mode=='close':jobs=[(v,f) for v in ['front45','left','back45'] for f in [36,50,87,last]];size=1000
else:
 jobs=[(v,f) for v in ['front45','left'] for f in range(last+1)];size=480;s.render.engine='BLENDER_WORKBENCH';s.display.shading.light='STUDIO';s.display.shading.color_type='TEXTURE';s.display.shading.show_shadows=True;s.display.shading.show_cavity=True
for view,f in jobs:
 s.camera.location=views[view];target=Vector((-.1,.35,.8));s.camera.data.ortho_scale=3.35
 if mode=='close':
  target=Vector((-.12,.45,.5));s.camera.data.ortho_scale=2.1
 s.camera.rotation_euler=(target-s.camera.location).to_track_quat('-Z','Y').to_euler();s.render.resolution_x=s.render.resolution_y=size
 s.frame_set(f);s.render.filepath=str(out/f'{view}-{f:03}.png');bpy.ops.render.render(write_still=True)
(out/'receipt.json').write_text(json.dumps({'file':file.name,'sha256':hashlib.sha256(file.read_bytes()).hexdigest(),'frames':jobs,'size':size},indent=2))
