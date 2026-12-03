"""Native preview of this exact file; do not save over the checked artifact."""
import bpy,json,time,hashlib
from mathutils import Vector
from pathlib import Path
W=Path(__file__).resolve().parent;samples=[];count=0
report={'file':bpy.data.filepath,'sha256':hashlib.sha256(Path(bpy.data.filepath).read_bytes()).hexdigest(),'blender_version':bpy.app.version_string,'scene':bpy.context.scene.name,'action':bpy.data.objects[bpy.context.scene['rig']].animation_data.action.name,'fps':30,'range':[0,89],'observations':[],'status':'pending author visual review'}
def changed(s,*_):samples.append((time.perf_counter(),s.frame_current))
def observe():
 global count
 count+=1;w=bpy.context.window;s=w.scene;now=time.perf_counter();recent=[x for x in samples if now-3<=x[0]<=now];fps=(len(recent)-1)/(recent[-1][0]-recent[0][0]) if len(recent)>1 else 0
 report['observations'].append({'frame':s.frame_current,'fps':fps,'playing':w.screen.is_animation_playing});(W/'ground-idle-anatomy-refit-fast-native-playback.json').write_text(json.dumps(report,indent=2))
 if count in [3,7,13,19]:
  area=next(a for a in w.screen.areas if a.type=='VIEW_3D')
  with bpy.context.temp_override(window=w,area=area):bpy.ops.screen.screenshot(filepath=str(W/f'ground-idle-anatomy-refit-fast-window-{count}.png'))
 if count>=24:bpy.app.handlers.frame_change_post.remove(changed);return None
 return 1.
def start():
 w=bpy.context.window;s=w.scene;s.frame_set(0);s.sync_mode='FRAME_DROP';s.camera.location=(4,-6,1.2);s.camera.rotation_euler=(Vector((-.1,-.20,.46))-s.camera.location).to_track_quat('-Z','Y').to_euler();s.camera.data.ortho_scale=1.35;area=next(a for a in w.screen.areas if a.type=='VIEW_3D');sp=area.spaces.active
 sp.shading.type='SOLID';sp.shading.light='STUDIO';sp.shading.color_type='TEXTURE';sp.shading.show_shadows=True;sp.shading.show_cavity=False;sp.shading.show_specular_highlight=False;sp.overlay.show_overlays=False;sp.region_3d.view_perspective='CAMERA';sp.region_3d.view_camera_zoom=18
 bpy.app.handlers.frame_change_post.append(changed)
 with bpy.context.temp_override(window=w,area=area):
  if not w.screen.is_animation_playing:bpy.ops.screen.animation_play()
 bpy.app.timers.register(observe,first_interval=3)
bpy.app.timers.register(start,first_interval=2)
