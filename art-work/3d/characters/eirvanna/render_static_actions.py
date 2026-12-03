import bpy,json,hashlib,math
from pathlib import Path
from mathutils import Vector
W=Path(__file__).resolve().parent;R=W.parents[3];out=R/'art-work/2d/characters/eirvanna/static-actions-review';out.mkdir(parents=True,exist_ok=True)
f=W/'eirvanna-static-actions-review.blend';bpy.ops.wm.open_mainfile(filepath=str(f),load_ui=False);receipt={'sha256':hashlib.sha256(f.read_bytes()).hexdigest(),'frames':[]}
views={'front':(0,-7,1.6),'front45':(3.6,-7,2.7),'right':(7,0,1.6),'back':(0,7,1.6),'left':(-7,0,1.6),'back45':(-4,7,2.6)}
for s in bpy.data.scenes:
 bpy.context.window.scene=s;folder=out/s.name[:2];folder.mkdir(exist_ok=True)
 for vn,pos in views.items():
  s.camera.location=pos;s.camera.rotation_euler=(Vector((.05,-.25,1.08))-s.camera.location).to_track_quat('-Z','Y').to_euler();s.render.resolution_x=s.render.resolution_y=600
  for fr in ([0,45] if int(s.name[:2])<4 else [0,80,96,112]):
   s.frame_set(fr);s.render.filepath=str(folder/f'{vn}-{fr:03}.png');bpy.ops.render.render(write_still=True);receipt['frames'].append({'scene':s.name,'view':vn,'frame':fr,'file':s.render.filepath})
 s.camera.location=views['front45'];s.camera.rotation_euler=(Vector((.05,-.25,1.08))-s.camera.location).to_track_quat('-Z','Y').to_euler();s.render.resolution_x=s.render.resolution_y=360
 for fr in range(0,s.frame_end+1,3):
  s.frame_set(fr);s.render.filepath=str(folder/f'continuous-{fr:03}.png');bpy.ops.render.render(write_still=True);receipt['frames'].append({'scene':s.name,'view':'continuous','frame':fr,'file':s.render.filepath})
(out/'receipt.json').write_text(json.dumps(receipt,indent=2))
