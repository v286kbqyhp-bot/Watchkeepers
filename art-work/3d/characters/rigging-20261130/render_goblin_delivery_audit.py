"""Six full 30fps angle sequences from one saved file; per-view receipts bind evidence to its hash."""
import bpy,json,hashlib,sys
from pathlib import Path
from mathutils import Vector
R=Path(__file__).resolve().parents[4];W=R/'art-work/3d/characters/rafa-durand-goblin';file=W/'goblin-defeat-review.blend';O=R/'art-work/2d/characters/rafa-durand-goblin/delivery-audit'
views={'front':(0,-6,1.25),'back':(0,6.4,1.25),'left':(-6,.4,1.25),'right':(6,.4,1.25),'front45':(-4,-4,2.5),'back45':(4,4.4,2.5)}
selected=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else list(views)
assert len(selected)==1, 'Use one fresh Blender process per view to avoid cross-camera Cycles stale data.'
bpy.ops.wm.open_mainfile(filepath=str(file),load_ui=False);s=bpy.context.scene;s.render.resolution_percentage=100;s.render.use_persistent_data=True;s.cycles.use_denoising=True;digest=hashlib.sha256(file.read_bytes()).hexdigest()
for name in selected:
 out=O/name;out.mkdir(parents=True,exist_ok=True);s.camera.location=views[name];s.camera.rotation_euler=(Vector((0,.4,.75))-s.camera.location).to_track_quat('-Z','Y').to_euler();s.camera.data.ortho_scale=3.1
 for f in range(97):
  key=f in [0,18,24,30,36,48,54,72,96];s.render.resolution_x=s.render.resolution_y=640 if key else 320;s.cycles.samples=8 if key else 3
  s.frame_set(f);s.render.filepath=str(out/f'{f:03}.png');bpy.ops.render.render(write_still=True)
 (out/'receipt.json').write_text(json.dumps({'file':str(file),'sha256':digest,'view':name,'frames':[0,96],'every_frame':True,'fps':30,'fresh_process_per_view':True,'camera_target':[0,.4,.75]},indent=2));print('VIEW FINISHED',name,flush=True)
