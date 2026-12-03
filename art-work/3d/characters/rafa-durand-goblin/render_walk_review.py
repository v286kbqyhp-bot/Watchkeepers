import bpy,sys,json,hashlib
from pathlib import Path
from mathutils import Vector
W=Path(__file__).resolve().parent;R=W.parents[3];file=W/'goblin-walk-review.blend';mode=sys.argv[sys.argv.index('--')+1];out=R/'art-work/2d/characters/rafa-durand-goblin/walk-review'/mode;out.mkdir(parents=True,exist_ok=True)
bpy.ops.wm.open_mainfile(filepath=str(file),load_ui=False);s=bpy.context.scene;s.render.engine='BLENDER_WORKBENCH';s.display.shading.light='STUDIO';s.display.shading.color_type='TEXTURE';s.display.shading.show_shadows=True;s.display.shading.show_cavity=True;s.render.resolution_percentage=100
if hasattr(s,'eevee') and hasattr(s.eevee,'taa_render_samples'):s.eevee.taa_render_samples=16
views={'front':(0,-7,1.2),'back':(0,7,1.2),'left':(-7,0,1.2),'right':(7,0,1.2),'front45':(-4,-6,2.5),'back45':(4,6,2.5)}
keys=[0,5,10,15,20,25,30,35,39]
if mode=='draft':jobs=[(v,f) for v in ['front45','left','back45'] for f in [0,10,20,30]];size=800
elif mode=='materials':jobs=[(v,f) for v in ['front45','back45','left'] for f in [0,10,20,30]];size=800;s.render.engine='BLENDER_EEVEE'
elif mode=='angles':jobs=[(v,f) for v in views for f in keys];size=700
elif mode=='close':jobs=[(v,f) for v in ['front45','back45'] for f in [0,5,10,15,20,25,30,35,39]];size=900
else:
 jobs=[(v,f) for v in views for f in range(40)];size=480;s.render.engine='BLENDER_WORKBENCH';s.display.shading.light='STUDIO';s.display.shading.color_type='TEXTURE';s.display.shading.show_shadows=True;s.display.shading.show_cavity=True
for view,f in jobs:
 s.camera.location=views[view];target=Vector((0,0,.95));s.camera.data.ortho_scale=2.8
 if mode=='close':target=Vector((0,-.1,1.12));s.camera.data.ortho_scale=1.9
 s.camera.rotation_euler=(target-s.camera.location).to_track_quat('-Z','Y').to_euler();s.render.resolution_x=s.render.resolution_y=size;s.frame_set(f);s.render.filepath=str(out/f'{view}-{f:03}.png');bpy.ops.render.render(write_still=True)
(out/'receipt.json').write_text(json.dumps({'file':file.name,'sha256':hashlib.sha256(file.read_bytes()).hexdigest(),'frames':jobs,'size':size},indent=2))
