"""Native Blender playback of all three saved scenes; does not save UI changes."""
import bpy,json,hashlib
from pathlib import Path
W=Path(__file__).resolve().parent;scenes=[bpy.data.scenes[n] for n in ['01 Druid - Floating staff','02 Druid - Floating sword','03 Druid - Floating bow']];count=0
receipt={'file':bpy.data.filepath,'sha256':hashlib.sha256(Path(bpy.data.filepath).read_bytes()).hexdigest(),'blender_version':bpy.app.version_string,'observed':[],'status':'awaiting author visual review'}
def set_scene(s):
 for w in bpy.context.window_manager.windows:
  if w.screen.is_animation_playing:
   with bpy.context.temp_override(window=w):bpy.ops.screen.animation_cancel(restore_frame=False)
  w.scene=s;s.frame_set(0);s.sync_mode='FRAME_DROP'
  for o in bpy.context.selected_objects:o.select_set(False)
  for a in w.screen.areas:
   if a.type=='VIEW_3D':
    sp=a.spaces.active;sp.shading.type='MATERIAL';sp.shading.use_scene_world=False;sp.shading.use_scene_lights=False;sp.overlay.show_overlays=False;sp.region_3d.view_perspective='CAMERA';sp.region_3d.view_camera_zoom=5
    with bpy.context.temp_override(window=w,area=a):
     if not w.screen.is_animation_playing:bpy.ops.screen.animation_play()
def tick():
 global count
 count+=1;s=bpy.context.window.scene;receipt['observed'].append({'scene':s.name,'frame':s.frame_current,'playing':bpy.context.window.screen.is_animation_playing})
 if count in [8,28,48]:
  for w in bpy.context.window_manager.windows:
   a=next((a for a in w.screen.areas if a.type=='VIEW_3D'),None)
   if a:
    with bpy.context.temp_override(window=w,area=a):bpy.ops.screen.screenshot(filepath=str(W/f'druid-attacks-blender-window-{count}.png'))
    break
 (W/'druid-attacks-blender-handoff.json').write_text(json.dumps(receipt,ensure_ascii=False,indent=2))
 if count in [20,40]:set_scene(scenes[count//20])
 if count>=60:set_scene(scenes[0]);return None
 return .7
def start():set_scene(scenes[0]);bpy.app.timers.register(tick,first_interval=3)
bpy.app.timers.register(start,first_interval=2)
