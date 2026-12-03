"""Native playback proof for every scene, then leave the first scene playing."""
import bpy,time,json,hashlib,sys
from mathutils import Vector
from pathlib import Path
file=Path(bpy.data.filepath);out=file.parent/(file.stem+'-native-playback.json');scenes=sorted(bpy.data.scenes,key=lambda s:s.name);index=0;count=0;frames=[]
selector=sys.argv[sys.argv.index('--')+1]
scenes=[s for s in scenes if selector.lower() in s.name.lower()]
assert len(scenes)==1, [s.name for s in scenes]
label=''.join(c if c.isalnum() else '-' for c in selector)
out=file.parent/(file.stem+'-'+label+'-native-playback.json')
report={'file':str(file),'sha256':hashlib.sha256(file.read_bytes()).hexdigest(),'blender':bpy.app.version_string,'observations':[],'status':'pending author review'}
def changed(s,*args):frames.append((time.perf_counter(),s.frame_current,s.name))
def show(s):
 w=bpy.context.window
 if w.screen.is_animation_playing:
  with bpy.context.temp_override(window=w):bpy.ops.screen.animation_cancel(restore_frame=False)
 w.scene=s;s.frame_set(s.frame_start);s.sync_mode='FRAME_DROP'
 s.camera.location=(1.8,-2.8,5.0);s.camera.rotation_euler=(Vector((-.1,.35,.55))-s.camera.location).to_track_quat('-Z','Y').to_euler();s.camera.data.ortho_scale=2.9
 area=next(a for a in w.screen.areas if a.type=='VIEW_3D');sp=area.spaces.active;sp.shading.type='SOLID';sp.shading.light='STUDIO';sp.shading.color_type='TEXTURE';sp.shading.show_shadows=False;sp.shading.show_cavity=False;sp.shading.show_specular_highlight=False;sp.overlay.show_overlays=False;sp.region_3d.view_perspective='CAMERA';sp.region_3d.view_camera_zoom=15
 if 'Elf' in s.name:sp.shading.type='MATERIAL';sp.shading.use_scene_lights=False;sp.shading.use_scene_world=False
 with bpy.context.temp_override(window=w,area=area):bpy.ops.screen.animation_play()
def observe():
 global index,count
 w=bpy.context.window;s=w.scene;count+=1;now=time.perf_counter();recent=[p for p in frames if now-2.5<=p[0]<=now and p[2]==s.name];fps=(len(recent)-1)/(recent[-1][0]-recent[0][0]) if len(recent)>1 else 0
 if s!=scenes[index] or not w.screen.is_animation_playing:
  report['status']='Automatic tour stopped for manual review';out.write_text(json.dumps(report,indent=2));bpy.app.handlers.frame_change_post.remove(changed);return None
 report['observations'].append({'scene':s.name,'frame':s.frame_current,'playing':w.screen.is_animation_playing,'observed_fps':fps});out.write_text(json.dumps(report,indent=2))
 if count in [3,6]:
  with bpy.context.temp_override(window=w):bpy.ops.screen.screenshot(filepath=str(file.parent/f'{file.stem}-{label}-window-{index+1}-{count}.png'))
 if count>=max(8,(s.frame_end-s.frame_start+1)/s.render.fps+3):
  count=0;index+=1
  if index>=len(scenes):
   show(scenes[0]);report['completed_scenes']=[s.name for s in scenes];out.write_text(json.dumps(report,indent=2));bpy.app.handlers.frame_change_post.remove(changed);return None
  show(scenes[index])
 return 1.
def start():
 bpy.app.handlers.frame_change_post.append(changed);show(scenes[0]);bpy.app.timers.register(observe,first_interval=2)
bpy.app.timers.register(start,first_interval=2)
