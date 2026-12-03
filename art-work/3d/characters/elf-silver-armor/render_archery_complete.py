import bpy,sys,json,hashlib
from pathlib import Path
from mathutils import Vector
W=Path(__file__).resolve().parent;R=W.parents[3];file=W/'elf-archery-complete-review.blend';args=sys.argv[sys.argv.index('--')+1:];view=args[0];draft='draft' in args
out=R/'art-work/2d/characters/elf-silver-armor/archery-complete'/('draft-'+view if draft else view);out.mkdir(parents=True,exist_ok=True)
bpy.ops.wm.open_mainfile(filepath=str(file),load_ui=False);s=bpy.data.scenes['Elf - Complete archery'];bpy.context.window.scene=s
views={'front':(0,-7,1.3),'back':(0,7,1.3),'left':(-7,0,1.3),'right':(7,0,1.3),'front45':(-4,-6,2.4),'back45':(4,6,2.4),'hands':(-6,-4,2.3)}
target=Vector((0,-.2,.98)) if view!='hands' else Vector((-.12,-.22,1.4));s.camera.location=views[view];s.camera.rotation_euler=(target-s.camera.location).to_track_quat('-Z','Y').to_euler();s.camera.data.ortho_scale=2.65 if view!='hands' else 1.5
keys=[0,6,12,24,65,104,105,106,107,108,110,118,128,144,145]
frames=[0,12,65,105,106,108,128] if draft else list(range(146)) if view in ['front45','hands'] else keys
s.render.use_persistent_data=True;s.render.engine='CYCLES';s.cycles.use_denoising=True
for f in frames:
 key=f in keys;s.render.resolution_x=s.render.resolution_y=640 if key else 360;s.cycles.samples=8 if key else 3;s.render.resolution_percentage=100;s.frame_set(f);s.render.filepath=str(out/f'{f:03}.png');bpy.ops.render.render(write_still=True)
(out/'receipt.json').write_text(json.dumps({'sha256':hashlib.sha256(file.read_bytes()).hexdigest(),'view':view,'frames':frames,'draft':draft},indent=2))
