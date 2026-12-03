"""Read-only native source playback for the basic goblin integration review."""
import bpy,json,hashlib
from pathlib import Path
ROOT=Path(__file__).resolve().parents[3]
OUT=ROOT/'docs/art/battle/basic-goblin'
source=ROOT/'art-work/3d/characters/rafa-durand-goblin/goblin-walk-review.blend'
bpy.ops.wm.open_mainfile(filepath=str(source),load_ui=False)
s=bpy.context.scene
report={'file':str(source),'sha256':hashlib.sha256(source.read_bytes()).hexdigest(),'action':bpy.data.objects[s['rig']].animation_data.action.name,'fps':s.render.fps,'range':[0,39],'source_saved':False,'status':'integration review; source unchanged','samples':[]}
def observe():
 report['samples'].append({'frame':bpy.context.scene.frame_current,'playing':bpy.context.window.screen.is_animation_playing})
 (OUT/'native-walk.json').write_text(json.dumps(report,indent=2))
 if len(report['samples'])==5:bpy.ops.screen.screenshot(filepath=str(OUT/'native-walk.png'))
 return 1 if len(report['samples'])<8 else None
def start():
 w=bpy.context.window;s=w.scene;s.frame_start=0;s.frame_end=39;s.frame_set(0);s.sync_mode='FRAME_DROP'
 a=next(a for a in w.screen.areas if a.type=='VIEW_3D');sp=a.spaces.active
 sp.shading.type='MATERIAL';sp.shading.use_scene_lights=False;sp.shading.use_scene_world=False;sp.overlay.show_overlays=False
 sp.region_3d.view_perspective='CAMERA';sp.region_3d.view_camera_zoom=18
 with bpy.context.temp_override(window=w,area=a):
  if not w.screen.is_animation_playing:bpy.ops.screen.animation_play()
 bpy.app.timers.register(observe,first_interval=2)
bpy.app.timers.register(start,first_interval=2)
