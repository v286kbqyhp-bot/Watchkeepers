"""Read-only native Blender handoff of the exact sources exported this round."""
import bpy,json,time,hashlib,sys,os
from pathlib import Path
R=Path(__file__).resolve().parents[3]
entries=json.loads(Path(os.environ.get('COMBAT_JOB_FILE',str(Path(__file__).parent/'action-update-20261203.json'))).read_text())['clips']
out=Path(os.environ.get('COMBAT_REVIEW_DIR',str(R/'docs/art/battle/action-coverage-20261203')));out.mkdir(parents=True,exist_ok=True)
report={'source_saved':False,'clips':[],'handoff':None};index=0;started=0;count=0
report_name='native-playback.json'
if '--' in sys.argv:
 selected=set(sys.argv[sys.argv.index('--')+1:])
 entries=[e for e in entries if '/'.join(e['job'][:2]) in selected]
 report_name='native-playback-supplement-'+str(time.time_ns())+'.json'
def write(): (out/report_name).write_text(json.dumps(report,ensure_ascii=False,indent=2))
def begin():
 global started,count
 item=entries[index];who,key,folder,file,scene,a,b,step,impact=item['job']
 path=R/'art-work/3d/characters'/folder/file
 if bpy.data.filepath!=str(path):bpy.ops.wm.open_mainfile(filepath=str(path),load_ui=False)
 w=bpy.context.window_manager.windows[0]
 if w.screen.is_animation_playing:
  with bpy.context.temp_override(window=w):bpy.ops.screen.animation_cancel(restore_frame=False)
 s=bpy.data.scenes[scene] if scene else w.scene;w.scene=s
 s.frame_start=a;s.frame_end=b;s.frame_set(a);s.sync_mode='FRAME_DROP'
 if who!='dragon':s.render.engine='CYCLES'
 for area in w.screen.areas:
  if area.type=='VIEW_3D':
   sp=area.spaces.active
   if who=='dragon':sp.shading.type='SOLID';sp.shading.color_type='TEXTURE'
   else:sp.shading.type='MATERIAL';sp.shading.use_scene_lights=True;sp.shading.use_scene_world=True
   sp.overlay.show_overlays=False;sp.region_3d.view_perspective='CAMERA'
   with bpy.context.temp_override(window=w,area=area):bpy.ops.screen.animation_play()
   break
 actions=[]
 for obj in s.objects:
  for owner in [obj,getattr(getattr(obj,'data',None),'shape_keys',None)]:
   if owner and owner.animation_data and owner.animation_data.action:actions.append(owner.animation_data.action.name)
 report['clips'].append({'id':who+'/'+key,'file':str(path),'sha256':hashlib.sha256(path.read_bytes()).hexdigest(),'scene':s.name,'range':[a,b],'fps':s.render.fps,'actions':sorted(set(actions)),'samples':[]})
 started=time.monotonic();count=0;write()
def tick():
 global index,count
 w=bpy.context.window_manager.windows[0];s=w.scene;count+=1
 rec=report['clips'][-1];rec['samples'].append({'frame':s.frame_current,'playing':w.screen.is_animation_playing})
 if count==3:
  with bpy.context.temp_override(window=w):bpy.ops.screen.screenshot(filepath=str(out/('native-'+rec['id'].replace('/','-')+'.png')))
 write()
 if count>=3 and time.monotonic()-started>=max(4,(s.frame_end-s.frame_start+1)/s.render.fps+1):
  index+=1
  if index==len(entries):
   report['handoff']={k:v for k,v in rec.items() if k!='samples'};report['handoff']['playing']=w.screen.is_animation_playing;write();return None
  begin()
 return 1
def start():
 begin();bpy.app.timers.register(tick,first_interval=1,persistent=True)
bpy.app.timers.register(start,first_interval=2)
