"""Open this round's real mesh in Blender; sample playback without saving UI changes."""
import bpy,time,json,hashlib
from pathlib import Path
W=Path(__file__).resolve().parent
scenes=[bpy.data.scenes[n] for n in ['01 Druid - Hit_Chest','02 Druid - Hit_Head']]
samples=[];count=0
report={'file':bpy.data.filepath,'sha256':hashlib.sha256(Path(bpy.data.filepath).read_bytes()).hexdigest(),'observations':[],'status':'author review pending'}
def frame(sc,*_):samples.append((time.perf_counter(),sc.name,sc.frame_current))
def select(s):
 w=bpy.context.window
 if w.screen.is_animation_playing:
  with bpy.context.temp_override(window=w):bpy.ops.screen.animation_cancel(restore_frame=False)
 w.scene=s;s.frame_set(0);s.sync_mode='FRAME_DROP';area=next(a for a in w.screen.areas if a.type=='VIEW_3D');sp=area.spaces.active
 sp.shading.type='SOLID';sp.shading.light='STUDIO';sp.shading.color_type='TEXTURE';sp.shading.show_shadows=False;sp.shading.show_cavity=False;sp.shading.show_specular_highlight=False;sp.overlay.show_overlays=False;sp.region_3d.view_perspective='CAMERA';sp.region_3d.view_camera_zoom=18
 with bpy.context.temp_override(window=w,area=area):bpy.ops.screen.animation_play()
def observe():
 global count
 count+=1;now=time.perf_counter();w=bpy.context.window;s=w.scene;recent=[x for x in samples if now-3<=x[0]<=now and x[1]==s.name]
 fps=(len(recent)-1)/(recent[-1][0]-recent[0][0]) if len(recent)>1 else 0
 report['observations'].append({'scene':s.name,'frame':s.frame_current,'fps':fps,'playing':w.screen.is_animation_playing});(W/'reactions-native-playback.json').write_text(json.dumps(report,indent=2))
 if count in [7,19]:
  area=next(a for a in w.screen.areas if a.type=='VIEW_3D')
  with bpy.context.temp_override(window=w,area=area):bpy.ops.screen.screenshot(filepath=str(W/f'reactions-window-{count}.png'))
 if count==12:select(scenes[1])
 if count>=24:
  bpy.app.handlers.frame_change_post.remove(frame);select(scenes[0]);return None
 return 1.
def start():
 bpy.app.handlers.frame_change_post.append(frame);select(scenes[0]);bpy.app.timers.register(observe,first_interval=3)
bpy.app.timers.register(start,first_interval=2)
