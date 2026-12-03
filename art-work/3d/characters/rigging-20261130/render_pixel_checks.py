"""Use the existing battle sprite camera/size for review only; never writes game/."""
import bpy,json,math,ast,mathutils
from pathlib import Path
from bpy_extras.object_utils import world_to_camera_view
R=Path(__file__).resolve().parents[4];OUT_SIZE=80;RENDER_SIZE=160
p=R/'art-work/3d/characters/elf-silver-armor/bake_battle_sprite.py';tree=ast.parse(p.read_text());fn=next(n for n in tree.body if isinstance(n,ast.FunctionDef) and n.name=='configure_scene_camera');exec(compile(ast.Module(body=[fn],type_ignores=[]),str(p),'exec'))
items=[('sylveraeth','bound-review.blend','hover'),('sylveraeth','defeat-review.blend','defeat'),('rafa-durand-goblin','defeat-review.blend','defeat'),('elf-silver-armor','defeat-review.blend','defeat')]
for name,file,label in items:
 W=R/'art-work/3d/characters'/name;OUT=R/'art-work/2d/characters'/name/('pixel-'+label);OUT.mkdir(parents=True,exist_ok=True)
 bpy.ops.wm.open_mainfile(filepath=str(W/file),load_ui=False);s=bpy.context.scene;s.camera.data.ortho_scale=2.75;configure_scene_camera(s,s.camera,'front');s.render.engine='CYCLES';s.cycles.samples=4;s.cycles.use_denoising=True
 frames=list(range(0,90,3)) if label=='hover' else list(range(0,91,3))
 for f in frames:
  s.frame_set(f);s.render.filepath=str(OUT/f'{f:03}.png');bpy.ops.render.render(write_still=True)
 (OUT/'preview.json').write_text(json.dumps({'source_blend':str((W/file).relative_to(R)),'frames':frames,'fps':10,'render_size':160,'target_size':80,'camera_source':str(p.relative_to(R))+'::configure_scene_camera','status':'pixel-size review, no game integration'},indent=2))
 print('PIXEL_CHECK',name,label,flush=True)
