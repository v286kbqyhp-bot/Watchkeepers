import bpy,json,hashlib
from pathlib import Path
from mathutils import Vector
W=Path(__file__).resolve().parent;out=W.parents[3]/'art-work/2d/characters/eirvanna/final-actions-review';out.mkdir(parents=True,exist_ok=True)
f=W/'eirvanna-actions-review.blend';bpy.ops.wm.open_mainfile(filepath=str(f),load_ui=False);receipt={'sha256':hashlib.sha256(f.read_bytes()).hexdigest(),'frames':[]}
views={'front':(0,-7,2),'front45':(3,-7,2.6),'right':(7,0,2),'back':(0,7,2),'left':(-7,0,2),'back45':(-4,7,2.6)}
for s in sorted(bpy.data.scenes,key=lambda s:s.name):
 num=int(s.name[:2]);bpy.context.window.scene=s;folder=out/s.name[:2];folder.mkdir(exist_ok=True)
 if num<7:frames=[0,45];viewlist=['front45']
 elif num<10:frames=[0,80,96,112];viewlist=['front45','right']
 else:frames=[0,10,20,30,39] if num==10 else [0,18,36,54,72,s.frame_end];viewlist=list(views)
 s.render.resolution_x=s.render.resolution_y=650
 target=Vector((.15,.35,.70)) if num>=11 else Vector((.05,-.25,1.05));s.camera.data.ortho_scale=3.1 if num>=11 else 2.8
 for vn in viewlist:
  s.camera.location=views[vn];s.camera.rotation_euler=(target-s.camera.location).to_track_quat('-Z','Y').to_euler()
  for fr in frames:
   s.frame_set(fr);s.render.filepath=str(folder/f'{vn}-{fr:03}.png');bpy.ops.render.render(write_still=True);receipt['frames'].append({'scene':s.name,'view':vn,'frame':fr,'file':s.render.filepath})
 if num>=10:
  s.camera.location=views['front45'];s.camera.rotation_euler=(target-s.camera.location).to_track_quat('-Z','Y').to_euler();s.render.resolution_x=s.render.resolution_y=400
  for fr in range(s.frame_end+1):
   s.frame_set(fr);s.render.filepath=str(folder/f'continuous-{fr:03}.png');bpy.ops.render.render(write_still=True);receipt['frames'].append({'scene':s.name,'view':'continuous','frame':fr,'file':s.render.filepath})
(out/'receipt.json').write_text(json.dumps(receipt,indent=2))
