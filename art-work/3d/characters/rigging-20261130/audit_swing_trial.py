"""Structural audit: same current rig file, six views, identical frames. No game outputs."""
import bpy,math,json
from mathutils import Vector
from pathlib import Path
R=Path(__file__).resolve().parents[4]
views={'front':(0,-6,1.1),'back':(0,6,1.1),'left':(-6,0,1.1),'right':(6,0,1.1),'front45':(-4,-4,2.0),'back45':(4,4,2.0)}
for name in ['rafa-durand-goblin']:
 W=R/'art-work/3d/characters'/name;out=R/'art-work/2d/characters'/name/'swing-audit';out.mkdir(parents=True,exist_ok=True)
 bpy.ops.wm.open_mainfile(filepath=str(W/'defeat-swing-trial.blend'),load_ui=False);s=bpy.context.scene;s.render.resolution_x=480;s.render.resolution_y=480;s.render.resolution_percentage=100;s.cycles.samples=6;s.cycles.use_denoising=True
 for label,loc in views.items():
  s.camera.location=loc;s.camera.rotation_euler=(Vector((0,0,.8))-s.camera.location).to_track_quat('-Z','Y').to_euler();s.camera.data.ortho_scale=2.65
  for f in (list(range(0,73,3)) if label in ['left','front45'] else [0,18,36,72]):
   s.frame_set(f);s.render.filepath=str(out/f'{label}-{f:03}.png');bpy.ops.render.render(write_still=True)
 print('AUDITED',name,flush=True)
