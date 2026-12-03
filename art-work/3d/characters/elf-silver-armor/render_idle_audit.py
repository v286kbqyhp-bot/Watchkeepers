"""Read saved idle file and render one camera in a fresh process."""
import bpy,sys,json,hashlib
from pathlib import Path
from mathutils import Vector
W=Path(__file__).resolve().parent;R=W.parents[3]
args=sys.argv[sys.argv.index('--')+1:];filename,folder,view=args[:3];full='full' in args
file=W/filename;out=R/'art-work/2d/characters/elf-silver-armor'/folder/view;out.mkdir(parents=True,exist_ok=True)
bpy.ops.wm.open_mainfile(filepath=str(file),load_ui=False);s=bpy.context.scene
views={'front':(0,-6,1.4),'back':(0,6,1.4),'left':(-6,0,1.4),'right':(6,0,1.4),'front45':(-4,-4,2.2),'back45':(4,4,2.2)}
s.camera.location=views[view];s.camera.rotation_euler=(Vector((0,0,.85))-s.camera.location).to_track_quat('-Z','Y').to_euler();s.camera.data.ortho_scale=2.05
s.render.use_persistent_data=True;s.cycles.use_denoising=True;s.render.resolution_percentage=100
frames=list(range(75)) if full else [0,15,30,45,60,74]
for arg in args[3:]:
 if arg.startswith('only='):frames=[int(x) for x in arg[5:].split(',')]
for f in frames:
 key=f in [0,15,30,45,60,74];s.render.resolution_x=s.render.resolution_y=640 if key else 256;s.cycles.samples=6 if key else 3
 s.frame_set(f);s.render.filepath=str(out/f'{f:03}.png');bpy.ops.render.render(write_still=True)
(out/'receipt.json').write_text(json.dumps({'file':str(file),'sha256':hashlib.sha256(file.read_bytes()).hexdigest(),'view':view,'frames':frames},indent=2))
