import bpy,sys,json,hashlib
from pathlib import Path
from mathutils import Vector
W=Path(__file__).resolve().parent;R=W.parents[3]
mode=sys.argv[sys.argv.index('--')+1] if '--' in sys.argv else 'draft'
file=W/'druid-reactions-review.blend'
bpy.ops.wm.open_mainfile(filepath=str(file),load_ui=False)
views={'front':(0,-7,1.4),'back':(0,7,1.4),'left':(-7,-.4,1.4),'right':(7,-.4,1.4),'front45':(3.6,-7,2.7),'back45':(-3.6,7,2.7)}
for s in bpy.data.scenes:
 bpy.context.window.scene=s;kind=s['source_action'];out=R/'art-work/2d/characters/sylveraeth/reactions-review'/kind/mode;out.mkdir(parents=True,exist_ok=True)
 s.render.engine='BLENDER_EEVEE';s.render.resolution_percentage=100
 if hasattr(s,'eevee') and hasattr(s.eevee,'taa_render_samples'):s.eevee.taa_render_samples=16
 end=40 if kind=='Hit_Chest' else 43
 if mode=='draft':jobs=[(view,f) for view in ['front45','left','back'] for f in [0,end]];size=800
 elif mode=='angles':jobs=[(view,f) for view in views for f in [0,32,36,end,52,68]];size=640
 elif mode=='close':jobs=[(view,f) for view in ['front45','left','back45'] for f in [0,34,end,52]];size=900
 else:
  jobs=[(view,f) for view in ['front45','left'] for f in range(25,75)];size=400;s.render.engine='BLENDER_WORKBENCH';s.display.shading.light='STUDIO';s.display.shading.color_type='TEXTURE';s.display.shading.show_shadows=True;s.display.shading.show_cavity=True
 for view,f in jobs:
  s.camera.location=views[view];target=Vector((-.1,-.15,1.16));s.camera.data.ortho_scale=2.8
  if mode=='close':target=Vector((-.13,-.23,1.5));s.camera.data.ortho_scale=1.25
  s.camera.rotation_euler=(target-s.camera.location).to_track_quat('-Z','Y').to_euler();s.render.resolution_x=s.render.resolution_y=size
  s.frame_set(f);s.render.filepath=str(out/f'{view}-{f:03}.png');bpy.ops.render.render(write_still=True)
 (out/'receipt.json').write_text(json.dumps({'file':file.name,'sha256':hashlib.sha256(file.read_bytes()).hexdigest(),'scene':s.name,'frames':jobs,'size':size},indent=2))
