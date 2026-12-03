import bpy,json,sys,hashlib
from pathlib import Path
from mathutils import Vector
R=Path(__file__).resolve().parents[4];file=R/'art-work/3d/characters/rafa-durand-goblin/goblin-defeat-review.blend';out=R/'art-work/2d/characters/rafa-durand-goblin/delivery-audit/front'
bpy.ops.wm.open_mainfile(filepath=str(file),load_ui=False);s=bpy.context.scene;s.render.use_persistent_data=False;s.camera.location=(0,-6,1.25);s.camera.rotation_euler=(Vector((0,.4,.75))-s.camera.location).to_track_quat('-Z','Y').to_euler();s.camera.data.ortho_scale=3.1;s.cycles.samples=8;s.render.resolution_x=s.render.resolution_y=640
for f in [93,94,95,96]:s.frame_set(f);s.render.filepath=str(out/f'{f:03}.png');bpy.ops.render.render(write_still=True)
r=json.loads((out/'receipt.json').read_text());r['uncached_fresh_process_rerendered_frames']=[93,94,95,96];(out/'receipt.json').write_text(json.dumps(r,indent=2))
