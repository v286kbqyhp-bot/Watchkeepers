"""Open/play the actual fall file, with a three-second end hold for review."""
import bpy,time,json,hashlib
from pathlib import Path
W=Path(__file__).resolve().parent
samples=[];count=0
report={'file':bpy.data.filepath,'sha256':hashlib.sha256(Path(bpy.data.filepath).read_bytes()).hexdigest(),'observations':[],'status':'author review pending','preview_end':179,'note':'The review loops; the animation itself holds down after frame 120.'}
def frame(sc,*_):samples.append((time.perf_counter(),sc.frame_current))
def observe():
 global count
 count+=1;now=time.perf_counter();w=bpy.context.window;s=w.scene;recent=[x for x in samples if now-3<=x[0]<=now]
 fps=(len(recent)-1)/(recent[-1][0]-recent[0][0]) if len(recent)>1 else 0
 report['observations'].append({'frame':s.frame_current,'fps':fps,'playing':w.screen.is_animation_playing});(W/'fall-native-playback.json').write_text(json.dumps(report,indent=2))
 if count in [3,7,13,19]:
  area=next(a for a in w.screen.areas if a.type=='VIEW_3D')
  with bpy.context.temp_override(window=w,area=area):bpy.ops.screen.screenshot(filepath=str(W/f'fall-window-{count}.png'))
 if count>=24:bpy.app.handlers.frame_change_post.remove(frame);return None
 return 1.
def start():
 w=bpy.context.window;s=w.scene;s.frame_end=179;s.frame_set(0);s.sync_mode='FRAME_DROP';a=next(a for a in w.screen.areas if a.type=='VIEW_3D');sp=a.spaces.active
 sp.shading.type='SOLID';sp.shading.light='STUDIO';sp.shading.color_type='TEXTURE';sp.shading.show_shadows=False;sp.shading.show_cavity=False;sp.shading.show_specular_highlight=False;sp.overlay.show_overlays=False;sp.region_3d.view_perspective='CAMERA';sp.region_3d.view_camera_zoom=18
 bpy.app.handlers.frame_change_post.append(frame)
 with bpy.context.temp_override(window=w,area=a):bpy.ops.screen.animation_play()
 bpy.app.timers.register(observe,first_interval=3)
bpy.app.timers.register(start,first_interval=2)
