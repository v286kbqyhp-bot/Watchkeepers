import bpy,json,hashlib
from pathlib import Path
W=Path(__file__).resolve().parent;s=bpy.data.scenes['Elf - Sword lower armor corrected'];bpy.context.window.scene=s;s.frame_set(0);s.sync_mode='FRAME_DROP'
record={'file':bpy.data.filepath,'sha256':hashlib.sha256(Path(bpy.data.filepath).read_bytes()).hexdigest(),'scene':s.name,'fps':s.render.fps,'range':[0,99],'observed':[],'author_approval':'pending'};count=0
def observe():
 global count
 count+=1;record['observed'].append({'frame':s.frame_current,'playing':any(w.screen.is_animation_playing for w in bpy.context.window_manager.windows)})
 (W/'sword-lower-armor-blender-handoff.json').write_text(json.dumps(record,indent=2))
 if count in [3,6,9,12]:
  for w in bpy.context.window_manager.windows:
   a=next((a for a in w.screen.areas if a.type=='VIEW_3D'),None)
   if a:
    with bpy.context.temp_override(window=w,area=a):bpy.ops.screen.screenshot(filepath=str(W/f'sword-lower-armor-blender-window-{count}.png'))
    break
 return .65 if count<16 else None
def start():
 for w in bpy.context.window_manager.windows:
  w.scene=s;a=next((a for a in w.screen.areas if a.type=='VIEW_3D'),None)
  if a:
   for ob in bpy.context.selected_objects:ob.select_set(False)
   rig=bpy.data.objects['Elf Quaternius fitted rig'];rig.select_set(True);bpy.context.view_layer.objects.active=rig
   sp=a.spaces.active;sp.shading.type='MATERIAL';sp.shading.use_scene_lights=False;sp.shading.use_scene_world=False;sp.overlay.show_overlays=False;sp.region_3d.view_perspective='CAMERA';sp.region_3d.view_camera_zoom=12
   with bpy.context.temp_override(window=w,area=a):
    if not w.screen.is_animation_playing:bpy.ops.screen.animation_play()
   bpy.app.timers.register(observe,first_interval=3);return None
 return .5
bpy.app.timers.register(start,first_interval=1)
