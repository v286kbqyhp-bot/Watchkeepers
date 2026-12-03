"""Open unchanged white-robe source packages for native playback handoff."""
import bpy,json,hashlib
from pathlib import Path
R=Path(__file__).resolve().parents[3]
W=R/'art-work/3d/characters/eirvanna'
OUT=R/'docs/art/battle/eirvanna-integration';OUT.mkdir(parents=True,exist_ok=True)
files=[W/'eirvanna-actions-volume-fixed-review.blend',W/'eirvanna-hit-review.blend']
report={'source_saved':False,'sources':[],'samples':[],'status':'existing sources; battle integration review'}
index=0;scene_index=0;count=0
def load():
 global scenes
 file=files[index];bpy.ops.wm.open_mainfile(filepath=str(file),load_ui=False)
 report['sources'].append({'file':str(file),'sha256':hashlib.sha256(file.read_bytes()).hexdigest()})
 scenes=sorted(list(bpy.data.scenes),key=lambda s:s.name)
def play(s):
 w=bpy.context.window_manager.windows[0]
 if w.screen.is_animation_playing:
  with bpy.context.temp_override(window=w):bpy.ops.screen.animation_cancel(restore_frame=False)
 w.scene=s;s.frame_set(s.frame_start);s.sync_mode='FRAME_DROP'
 # Workbench source scenes do not expose material preview; change this unsaved
 # review session only, preserving original materials and source files.
 s.render.engine='CYCLES'
 for a in w.screen.areas:
  if a.type=='VIEW_3D':
   sp=a.spaces.active;sp.shading.type='MATERIAL';sp.shading.use_scene_lights=True;sp.shading.use_scene_world=True;sp.overlay.show_overlays=False;sp.region_3d.view_perspective='CAMERA';sp.region_3d.view_camera_zoom=12
   with bpy.context.temp_override(window=w,area=a):
    if not w.screen.is_animation_playing:bpy.ops.screen.animation_play()
def tick():
 global scene_index,index,count
 w=bpy.context.window_manager.windows[0];s=w.scene;count+=1
 report['samples'].append({'file':bpy.data.filepath,'scene':s.name,'frame':s.frame_current,'range':[s.frame_start,s.frame_end],'fps':s.render.fps,'playing':w.screen.is_animation_playing})
 if count==4:
  with bpy.context.temp_override(window=w):bpy.ops.screen.screenshot(filepath=str(OUT/f'native-{index}-{scene_index:02}.png'))
 (OUT/'native-playback.json').write_text(json.dumps(report,indent=2))
 if count>=7:
  count=0;scene_index+=1
  if scene_index>=len(scenes):
   index+=1;scene_index=0
   if index>=len(files):
    bpy.ops.wm.open_mainfile(filepath=str(files[0]),load_ui=False)
    play(bpy.data.scenes['01 White robe - Ground breathing'])
    bpy.app.timers.register(handoff,first_interval=3)
    return None
   load()
  play(scenes[scene_index])
 return 1
def handoff():
 w=bpy.context.window_manager.windows[0];s=w.scene
 report['handoff']={'file':bpy.data.filepath,'scene':s.name,'range':[s.frame_start,s.frame_end],'fps':s.render.fps,'frame':s.frame_current,'playing':w.screen.is_animation_playing}
 with bpy.context.temp_override(window=w):bpy.ops.screen.screenshot(filepath=str(OUT/'native-handoff.png'))
 (OUT/'native-playback.json').write_text(json.dumps(report,indent=2))
 return None
def start():
 load();play(scenes[0]);bpy.app.timers.register(tick,first_interval=2,persistent=True)
bpy.app.timers.register(start,first_interval=2)
