"""Native playback of exact saved review package; UI only, no save."""
import bpy,json,hashlib,time
from pathlib import Path
W=Path(__file__).resolve().parent;order=[10,11,12,1,2,3,4,5,6,7,8,9];scenes=[next(s for s in bpy.data.scenes if s.name.startswith(f'{i:02} ')) for i in order];idx=0;count=0;times=[]
r={'file':bpy.data.filepath,'sha256':hashlib.sha256(Path(bpy.data.filepath).read_bytes()).hexdigest(),'blender_version':bpy.app.version_string,'observations':[],'status':'pending author review'}
def change(s,*_):times.append(time.perf_counter())
def setscene(s):
 w=bpy.context.window
 if w.screen.is_animation_playing:
  with bpy.context.temp_override(window=w):bpy.ops.screen.animation_cancel(restore_frame=False)
 w.scene=s;s.frame_set(0);s.sync_mode='FRAME_DROP'
 for a in w.screen.areas:
  if a.type=='VIEW_3D':
   sp=a.spaces.active;sp.shading.type='SOLID';sp.shading.color_type='TEXTURE';sp.shading.light='STUDIO';sp.shading.show_shadows=True;sp.shading.show_specular_highlight=False;sp.shading.show_cavity=False;sp.overlay.show_overlays=False;sp.region_3d.view_perspective='CAMERA';sp.region_3d.view_camera_zoom=9
   with bpy.context.temp_override(window=w,area=a):
    if not w.screen.is_animation_playing:bpy.ops.screen.animation_play()
def tick():
 global idx,count
 count+=1;s=bpy.context.window.scene;now=time.perf_counter();recent=[t for t in times if now-3<t<=now];fps=(len(recent)-1)/(recent[-1]-recent[0]) if len(recent)>1 else 0
 r['observations'].append({'scene':s.name,'frame':s.frame_current,'playing':bpy.context.window.screen.is_animation_playing,'fps':fps})
 if count in [4,10]:
  w=bpy.context.window;a=next(a for a in w.screen.areas if a.type=='VIEW_3D')
  with bpy.context.temp_override(window=w,area=a):bpy.ops.screen.screenshot(filepath=str(W/f'actions-window-{s.name[:2]}-{count}.png'))
 (W/'actions-native-playback.json').write_text(json.dumps(r,indent=2))
 if count>=12:
  idx+=1;count=0
  if idx>=len(scenes):setscene(scenes[0]);bpy.app.handlers.frame_change_post.remove(change);return None
  setscene(scenes[idx])
 return .7
def start():
 bpy.app.handlers.frame_change_post.append(change);setscene(scenes[0]);bpy.app.timers.register(tick,first_interval=2)
bpy.app.timers.register(start,first_interval=2)
