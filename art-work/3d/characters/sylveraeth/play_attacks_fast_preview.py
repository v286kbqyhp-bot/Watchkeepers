"""Lightweight textured viewport, same full-resolution geometry and animation. No save."""
import bpy,time,json,hashlib
from pathlib import Path
W=Path(__file__).resolve().parent;s=bpy.data.scenes['01 Druid - Floating staff'];samples=[];start_time=0.;count=0
report={'file':bpy.data.filepath,'sha256':hashlib.sha256(Path(bpy.data.filepath).read_bytes()).hexdigest(),'preview_mode':'Solid texture, studio light, shadows/cavity disabled; full original mesh','geometry_and_animation_changed':False,'observations':[]}
def frame_sample(scene,*_):
 if scene==s:samples.append((time.perf_counter(),scene.frame_current))
def observe():
 global count
 count+=1;now=time.perf_counter();recent=[x for x in samples if now-3<=x[0]<=now];fps=(len(recent)-1)/(recent[-1][0]-recent[0][0]) if len(recent)>1 else 0
 report['observations'].append({'elapsed':now-start_time,'frame':s.frame_current,'frame_evaluations_per_second':fps,'playing':bpy.context.window.screen.is_animation_playing});(W/'fast-preview-performance.json').write_text(json.dumps(report,indent=2))
 if count in [3,7]:
  w=bpy.context.window;a=next(a for a in w.screen.areas if a.type=='VIEW_3D')
  with bpy.context.temp_override(window=w,area=a):bpy.ops.screen.screenshot(filepath=str(W/f'fast-preview-window-{count}.png'))
 if count>=10:
  bpy.app.handlers.frame_change_post.remove(frame_sample);return None
 return 1.
def start():
 global start_time
 w=bpy.context.window;w.scene=s;s.frame_set(0);s.sync_mode='FRAME_DROP';a=next(a for a in w.screen.areas if a.type=='VIEW_3D');sp=a.spaces.active
 sp.shading.type='SOLID';sp.shading.light='STUDIO';sp.shading.color_type='TEXTURE';sp.shading.show_shadows=False;sp.shading.show_cavity=False;sp.shading.show_specular_highlight=False;sp.overlay.show_overlays=False;sp.region_3d.view_perspective='CAMERA';sp.region_3d.view_camera_zoom=12
 bpy.app.handlers.frame_change_post.append(frame_sample);start_time=time.perf_counter()
 with bpy.context.temp_override(window=w,area=a):
  if not w.screen.is_animation_playing:bpy.ops.screen.animation_play()
 bpy.app.timers.register(observe,first_interval=4)
bpy.app.timers.register(start,first_interval=2)
