"""Six-direction frame sequence of an exact saved review artifact."""
import bpy,sys,json,hashlib
from pathlib import Path
from mathutils import Vector
args=sys.argv[sys.argv.index('--')+1:];file=Path(args[0]);out=Path(args[1]);mode=args[2] if len(args)>2 else 'angles'
file_sha=hashlib.sha256(file.read_bytes()).hexdigest();bpy.ops.wm.open_mainfile(filepath=str(file),load_ui=False)
views={'front':(0,-7,1.2),'back':(0,7,1.2),'left':(-7,0,1.2),'right':(7,0,1.2),'front45':(-4,-6,2.5),'back45':(4,6,2.5)}
records=[]
for si,s in enumerate(sorted(bpy.data.scenes,key=lambda x:x.name)):
 bpy.context.window.scene=s;s.render.engine='BLENDER_WORKBENCH';s.render.resolution_percentage=100
 s.display.shading.light='STUDIO';s.display.shading.color_type='TEXTURE';s.display.shading.show_shadows=True;s.display.shading.show_cavity=False;s.display.shading.show_specular_highlight=False
 center=Vector(s.get('review_center',(.05,0,1.05)));scale=s.get('review_scale',2.8)
 if 'fall' in s.name.lower() and 'review_center' not in s:
  center=Vector((-.1,.35,.65));scale=3.3
  s['review_frames']=[0,15,24,36,48,60,72,96,s.frame_end];s['review_continuous_range']=[15,min(96,s.frame_end)]
 if mode=='continuous':
  span=s.get('review_continuous_range',(15,min(s.frame_end,60)));frames=list(range(int(span[0]),int(span[1])+1));size=400
 else:frames=sorted(set(s.get('review_frames',[s.frame_start,15,21,25,30,35,40,50,s.frame_end])));size=700
 if mode=='angles' and s.name.startswith(('Elf','01 Elf','02 Elf')):
  s.render.engine='BLENDER_EEVEE'
  if hasattr(s,'eevee'):s.eevee.taa_render_samples=16
 for view,loc in views.items():
  s.camera.location=loc;s.camera.rotation_euler=(center-s.camera.location).to_track_quat('-Z','Y').to_euler();s.camera.data.ortho_scale=scale
  for f in frames:
   s.frame_set(f);s.render.resolution_x=s.render.resolution_y=size;p=out/mode/f'{si+1:02}'/view/f'{f:03}.png';p.parent.mkdir(parents=True,exist_ok=True);s.render.filepath=str(p);bpy.ops.render.render(write_still=True)
  records.append({'scene':s.name,'view':view,'frames':frames})
assert hashlib.sha256(file.read_bytes()).hexdigest()==file_sha,'Source artifact changed during render; repeat review.'
(out/mode/'receipt.json').write_text(json.dumps({'file':str(file),'sha256':file_sha,'size':size,'records':records},indent=2))
