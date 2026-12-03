import bpy,sys,json,hashlib
from pathlib import Path
from mathutils import Vector
W=Path(__file__).resolve().parent;R=W.parents[3];kind,mode=sys.argv[sys.argv.index('--')+1:];file=W/'druid-floating-attacks-review.blend';out=R/'art-work/2d/characters/sylveraeth/floating-attacks-review'/kind/mode;out.mkdir(parents=True,exist_ok=True)
bpy.ops.wm.open_mainfile(filepath=str(file),load_ui=False);s=next(s for s in bpy.data.scenes if s.name.endswith('Floating '+kind));bpy.context.window.scene=s;s.render.engine='BLENDER_EEVEE';s.render.use_persistent_data=False;s.render.resolution_percentage=100
if hasattr(s,'eevee') and hasattr(s.eevee,'taa_render_samples'):s.eevee.taa_render_samples=16
views={'front':(0,-7,1.4),'back':(0,7,1.4),'left':(-7,-.4,1.4),'right':(7,-.4,1.4),'front45':(3.6,-7,2.7),'back45':(-3.6,7,2.7)}
records=[]
if mode=='continuous':
 jobs=[('front45',f) for f in range(181)];size=400;s.render.engine='BLENDER_WORKBENCH';s.display.shading.light='STUDIO';s.display.shading.color_type='TEXTURE';s.display.shading.show_shadows=True;s.display.shading.show_cavity=True;s.display.shading.cavity_type='BOTH'
elif mode=='angles':jobs=[(v,f) for v in views for f in [0,31,65,95,103,124]];size=640
else:jobs=[('left',f) for f in [0,31,65,100,124]]+[('front45',f) for f in [31,65,100]];size=1000
for view,f in jobs:
 s.camera.location=views[view];target=Vector((-.1,-.4,1.16));s.camera.data.ortho_scale=3.05
 if mode=='close':target=Vector((-.28,-.31,1.43));s.camera.data.ortho_scale=1.0
 s.camera.rotation_euler=(target-s.camera.location).to_track_quat('-Z','Y').to_euler();s.render.resolution_x=s.render.resolution_y=size
 s.frame_set(f);s.render.filepath=str(out/f'{view}-{f:03}.png');bpy.ops.render.render(write_still=True);records.append([view,f])
(out/'receipt.json').write_text(json.dumps({'sha256':hashlib.sha256(file.read_bytes()).hexdigest(),'scene':s.name,'size':size,'frames':records},indent=2))
