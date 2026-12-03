import bpy,sys,json,hashlib
from pathlib import Path
from mathutils import Vector
W=Path(__file__).resolve().parent;R=W.parents[3];file=W/'druid-breath-hair-review.blend';view=sys.argv[sys.argv.index('--')+1];out=R/'art-work/2d/characters/sylveraeth/breath-hair-review'/view;out.mkdir(parents=True,exist_ok=True)
bpy.ops.wm.open_mainfile(filepath=str(file),load_ui=False);s=bpy.data.scenes['01 Druid - Hover idle'];bpy.context.window.scene=s
views={'front':(0,-7,1.35),'back':(0,7,1.35),'left':(-7,0,1.35),'right':(7,0,1.35),'front45':(3,-7,2.8),'back45':(-3,7,2.8),'headfront':(0,-7,1.75),'headback':(0,7,1.75),'headright':(7,0,1.75)}
target=(0,0,1.07) if not view.startswith('head') else (.02,-.02,1.68)
s.camera.location=views[view];s.camera.rotation_euler=(Vector(target)-s.camera.location).to_track_quat('-Z','Y').to_euler();s.camera.data.ortho_scale=2.5 if not view.startswith('head') else 1.03
keys=[0,11,22,34,45,56,67,79,89,90]
frames=list(range(91)) if view in ['front45','headright'] else keys
s.render.use_persistent_data=True;s.cycles.use_denoising=True
for f in frames:
 key=f in keys;s.render.resolution_x=s.render.resolution_y=640 if key else 360;s.cycles.samples=6 if key else 3;s.render.resolution_percentage=100
 s.frame_set(f);s.render.filepath=str(out/f'{f:03}.png');bpy.ops.render.render(write_still=True)
(out/'receipt.json').write_text(json.dumps({'file':str(file),'sha256':hashlib.sha256(file.read_bytes()).hexdigest(),'scene':s.name,'view':view,'frames':frames},indent=2))
