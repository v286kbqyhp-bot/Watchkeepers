import bpy,sys,json,hashlib
from pathlib import Path
from mathutils import Vector
W=Path(__file__).resolve().parent;R=W.parents[3];file=W/'druid-hover-review.blend';view=sys.argv[sys.argv.index('--')+1];out=R/'art-work/2d/characters/sylveraeth/hover-review'/view;out.mkdir(parents=True,exist_ok=True)
bpy.ops.wm.open_mainfile(filepath=str(file),load_ui=False);s=bpy.data.scenes['02 Druid - Hover idle and move'];bpy.context.window.scene=s
views={'front':(0,-7,1.35),'back':(0,7,1.35),'left':(-7,0,1.35),'right':(7,0,1.35),'front45':(3,-7,2.8),'back45':(-3,7,2.8)}
s.camera.location=views[view];s.camera.rotation_euler=(Vector((0,0,1.07))-s.camera.location).to_track_quat('-Z','Y').to_euler();s.camera.data.ortho_scale=3.2
keys=[0,22,45,67,90,112,135,157,180,202,225,247,270,292,315,337,359,360]
frames=sorted(set(list(range(0,361,3))+keys)) if view=='front45' else keys
s.render.use_persistent_data=True;s.cycles.use_denoising=True
for f in frames:
 key=f in [0,22,67,90,135,180,270,315,359];s.render.resolution_x=s.render.resolution_y=640 if key else 320;s.cycles.samples=6 if key else 3;s.render.resolution_percentage=100
 s.frame_set(f);s.render.filepath=str(out/f'{f:03}.png');bpy.ops.render.render(write_still=True)
(out/'receipt.json').write_text(json.dumps({'file':str(file),'sha256':hashlib.sha256(file.read_bytes()).hexdigest(),'scene':s.name,'view':view,'frames':frames,'scope':'Rigid pose unchanged; 30fps transforms verified separately; 10fps full preview plus extrema and transitions'},indent=2))
