"""Native Blender playback handoff. Does not modify or save the checked blend file."""
import bpy,json,hashlib
from pathlib import Path
O=Path(__file__).resolve().parent;s=bpy.data.scenes['02 Druid - Hover idle and move'];bpy.context.window.scene=s
rig=bpy.data.objects['Druid movement controller'];s.frame_set(0);s.sync_mode='FRAME_DROP'
receipt={'file':bpy.data.filepath,'sha256':hashlib.sha256(Path(bpy.data.filepath).read_bytes()).hexdigest(),'blender_version':bpy.app.version_string,'scene':s.name,'action':rig.animation_data.action.name,'shared_hover_action':bpy.data.objects['Druid hover - moving instance'].animation_data.action.name,'fps':s.render.fps,'frames':[s.frame_start,s.frame_end],'cloth':'Original sculpt pose, whole-object hover only','observed':[],'status':'internal multi-angle check complete; awaiting author visual review'}
count=0

def observe():
 global count
 count+=1;receipt['observed'].append({'frame':s.frame_current,'playing':any(w.screen.is_animation_playing for w in bpy.context.window_manager.windows)})
 (O/'druid-hover-blender-handoff.json').write_text(json.dumps(receipt,ensure_ascii=False,indent=2))
 if count in [3,6,9]:
  for w in bpy.context.window_manager.windows:
   a=next((a for a in w.screen.areas if a.type=='VIEW_3D'),None)
   if a:
    with bpy.context.temp_override(window=w,area=a):bpy.ops.screen.screenshot(filepath=str(O/f'druid-hover-blender-window-{count}.png'))
    break
 return .8 if count<12 else None

def start():
 for w in bpy.context.window_manager.windows:
  w.scene=s
  for ob in bpy.context.selected_objects:ob.select_set(False)
  rig.hide_set(False);rig.select_set(True);bpy.context.view_layer.objects.active=rig
  a=next((a for a in w.screen.areas if a.type=='VIEW_3D'),None)
  if a:
   sp=a.spaces.active;sp.shading.type='MATERIAL';sp.shading.use_scene_lights=False;sp.shading.use_scene_world=False;sp.overlay.show_overlays=False;sp.region_3d.view_perspective='CAMERA';sp.region_3d.view_camera_zoom=12
   with bpy.context.temp_override(window=w,area=a):
    if not w.screen.is_animation_playing:bpy.ops.screen.animation_play()
   bpy.app.timers.register(observe,first_interval=3);return None
 return .5
bpy.app.timers.register(start,first_interval=1)
