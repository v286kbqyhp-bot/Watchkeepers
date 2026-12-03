"""Measure actual evaluated playback frames for all three reduced preview scenes."""
import bpy,time,json,hashlib
from pathlib import Path
W=Path(__file__).resolve().parent;scenes=[bpy.data.scenes[n] for n in ['01 Druid - Floating staff','02 Druid - Floating sword','03 Druid - Floating bow']];samples=[];count=0;start_time=0.
report={'file':bpy.data.filepath,'sha256':hashlib.sha256(Path(bpy.data.filepath).read_bytes()).hexdigest(),'observations':[],'preview_mode':'Reduced mesh, textured Solid viewport, no realtime material compilation','author_review':'pending'}
def onframe(sc,*_):samples.append((time.perf_counter(),sc.name,sc.frame_current))
def select(s):
 w=bpy.context.window
 if w.screen.is_animation_playing:
  with bpy.context.temp_override(window=w):bpy.ops.screen.animation_cancel(restore_frame=False)
 w.scene=s;s.frame_set(0);s.sync_mode='FRAME_DROP';a=next(a for a in w.screen.areas if a.type=='VIEW_3D');sp=a.spaces.active;sp.shading.type='SOLID';sp.shading.light='STUDIO';sp.shading.color_type='TEXTURE';sp.shading.show_shadows=False;sp.shading.show_cavity=False;sp.shading.show_specular_highlight=False;sp.overlay.show_overlays=False;sp.region_3d.view_perspective='CAMERA';sp.region_3d.view_camera_zoom=12
 with bpy.context.temp_override(window=w,area=a):bpy.ops.screen.animation_play()
def observe():
 global count
 count+=1;now=time.perf_counter();s=bpy.context.window.scene;recent=[x for x in samples if now-3<=x[0]<=now and x[1]==s.name];fps=(len(recent)-1)/(recent[-1][0]-recent[0][0]) if len(recent)>1 else 0
 report['observations'].append({'elapsed':now-start_time,'scene':s.name,'frame':s.frame_current,'evaluated_frames_per_second':fps,'playing':bpy.context.window.screen.is_animation_playing});(W/'reduced-preview-native-playback.json').write_text(json.dumps(report,indent=2))
 if count in [7,19,31]:
  w=bpy.context.window;a=next(a for a in w.screen.areas if a.type=='VIEW_3D')
  with bpy.context.temp_override(window=w,area=a):bpy.ops.screen.screenshot(filepath=str(W/f'reduced-preview-window-{count}.png'))
 if count in [12,24]:select(scenes[count//12])
 if count>=36:
  bpy.app.handlers.frame_change_post.remove(onframe);select(scenes[0]);return None
 return 1.
def start():
 global start_time
 bpy.app.handlers.frame_change_post.append(onframe);select(scenes[0]);start_time=time.perf_counter();bpy.app.timers.register(observe,first_interval=3)
bpy.app.timers.register(start,first_interval=2)
