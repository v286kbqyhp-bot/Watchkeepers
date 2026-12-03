"""New dedicated Blender instance only; read-only playback of integrated source actions.
Records actual active file and playing frames, leaves final druid reaction open.
"""
import bpy,json,hashlib
from pathlib import Path
R=Path(__file__).resolve().parents[3];O=R/'docs/art/battle/combat-integration';O.mkdir(parents=True,exist_ok=True)
jobs=[('elf-silver-armor','elf-sword-lower-armor-review.blend',0,99),('elf-silver-armor','elf-hit-review.blend',30,58),('rafa-durand-goblin','goblin-hit-review.blend',24,44),('sylveraeth','druid-reactions-review.blend',24,64)]
records=[];index=0;samples=0

def open_stage():
 global samples
 who,file,begin,end=jobs[index]
 bpy.ops.wm.open_mainfile(filepath=str(R/'art-work/3d/characters'/who/file),load_ui=False)
 s=bpy.context.scene;s.frame_start=begin;s.frame_end=end;s.frame_set(begin);s.sync_mode='FRAME_DROP'
 records.append({'file':bpy.data.filepath,'sha256':hashlib.sha256(Path(bpy.data.filepath).read_bytes()).hexdigest(),'scene':s.name,'fps':s.render.fps,'frames':[begin,end],'actions':sorted({o.animation_data.action.name for o in s.objects if o.animation_data and o.animation_data.action}),'samples':[],'source_saved':False})
 samples=0
 bpy.app.timers.register(start,first_interval=1)

def start():
 w=bpy.context.window;a=next((a for a in w.screen.areas if a.type=='VIEW_3D'),None)
 if a is None:return 1
 sp=a.spaces.active;sp.shading.type='MATERIAL';sp.shading.use_scene_lights=False;sp.shading.use_scene_world=False;sp.overlay.show_overlays=False
 sp.region_3d.view_perspective='CAMERA';sp.region_3d.view_camera_zoom=8
 with bpy.context.temp_override(window=w,area=a):
  if not w.screen.is_animation_playing:bpy.ops.screen.animation_play()
 bpy.app.timers.register(observe,first_interval=2)

def observe():
 global index,samples
 samples+=1;w=bpy.context.window
 records[-1]['samples'].append({'frame':bpy.context.scene.frame_current,'playing':w.screen.is_animation_playing})
 (O/'native-handoff.json').write_text(json.dumps(records,ensure_ascii=False,indent=2))
 if samples==5:
  bpy.ops.screen.screenshot(filepath=str(O/f'native-source-{index}.png'))
 if samples<7:return 1
 if index<len(jobs)-1:
  if w.screen.is_animation_playing:bpy.ops.screen.animation_cancel(restore_frame=False)
  index+=1
  bpy.app.timers.register(open_stage,first_interval=1)
 return None

bpy.app.timers.register(open_stage,first_interval=1)
