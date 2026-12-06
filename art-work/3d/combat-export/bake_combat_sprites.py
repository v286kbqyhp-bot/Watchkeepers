"""Export existing reviewed animations; no rig, mesh, material or action edits.
Reuses the battle sprite camera, pixel conversion and scale from bake_battle_sprite.py.
Run Blender --background --python THIS.py -- --current to rebuild the published clips
with their original sources, sampling and framing. Source blends are never saved.
"""
import bpy, json, math, hashlib, importlib.util, sys, os
from pathlib import Path
import numpy as np
sys.dont_write_bytecode = True  # Keep render jobs from changing the editable source tree.
R=Path(__file__).resolve().parents[3]
spec=importlib.util.spec_from_file_location('existing_bake',R/'art-work/3d/characters/elf-silver-armor/bake_battle_sprite.py')
bake=importlib.util.module_from_spec(spec);spec.loader.exec_module(bake)
out=Path(os.environ.get('COMBAT_OUT_DIR',str(R/'game/battle/art/units/combat')));out.mkdir(parents=True,exist_ok=True)
# Source-time sampling retains authored durations. Impact references release/contact frames.
jobs=[
 ('elf','sword','elf-silver-armor','elf-sword-lower-armor-review.blend',None,0,99,3,33),
 ('elf','bow','elf-silver-armor','elf-archery-complete-review.blend',None,0,144,3,108),
 ('elf','hit','elf-silver-armor','elf-hit-review.blend',None,30,58,2,-1),
 ('elf','defeat','elf-silver-armor','elf-defeat-review.blend',None,0,96,3,-1),
 ('goblin','walk','rafa-durand-goblin','goblin-walk-review.blend',None,0,39,3,-1),
 ('goblin','idle','rafa-durand-goblin','goblin-hit-review.blend',None,0,0,1,-1),
 ('goblin','hit','rafa-durand-goblin','goblin-hit-review.blend',None,24,44,2,-1),
 ('goblin','sword','rafa-durand-goblin','goblin-sword-structure-fixed-review.blend',None,0,99,3,33),
 ('goblin','defeat','rafa-durand-goblin','goblin-defeat-review.blend',None,0,96,3,-1),
 ('druid','idle','sylveraeth','druid-floating-attacks-review.blend','01 Druid - Floating staff',0,0,1,-1),
 ('druid','staff','sylveraeth','druid-floating-attacks-review.blend','01 Druid - Floating staff',0,179,3,95),
 ('druid','sword','sylveraeth','druid-floating-attacks-review.blend','02 Druid - Floating sword',0,179,3,95),
 ('druid','bow','sylveraeth','druid-floating-attacks-review.blend','03 Druid - Floating bow',0,179,3,95),
 ('druid','hit','sylveraeth','druid-reactions-review.blend',None,24,64,2,-1),
 ('druid','defeat','sylveraeth','druid-fall-review.blend',None,0,120,3,-1),
]
manifest={'size':80,'sources':{},'characters':{}}
white_package='eirvanna-actions-volume-fixed-review.blend'
for clip,scene,start,end,impact in [
 ('idle','01 White robe - Ground breathing',0,89,-1),
 ('walk','10 White robe - Ground walk',0,39,-1),
 ('staff','07 White robe - Ground staff',0,179,95),
 ('sword','08 White robe - Ground sword',0,179,95),
 ('bow','09 White robe - Ground bow',0,179,95),
 ('defeat','11 White robe - Ground fall',0,110,-1),
 ('air_idle','02 White robe - Hover idle',0,89,-1),
 ('air_staff','04 White robe - Floating staff',0,179,95),
 ('air_sword','05 White robe - Floating sword',0,179,95),
 ('air_bow','06 White robe - Floating bow',0,179,95),
 ('air_defeat','12 White robe - Lose hover and fall',0,125,-1),
]: jobs.append(('eirvanna',clip,'eirvanna',white_package,scene,start,end,3,impact))
jobs.extend([
 ('eirvanna','hit','eirvanna','eirvanna-hit-review.blend','01 White robe - Ground hit',0,89,3,-1),
 ('eirvanna','air_hit','eirvanna','eirvanna-hit-review.blend','02 White robe - Hover hit',0,89,3,-1),
])
batch={}
if os.environ.get('COMBAT_JOB_FILE'):
 batch=json.loads(Path(os.environ['COMBAT_JOB_FILE']).read_text())
 jobs=[entry['job'] for entry in batch['clips']]
selected = sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
current = '--current' in selected
if current:
 selected.remove('--current')
 manifest = json.loads((R/'game/battle/art/units/combat/clips.json').read_text())
 # Some reviewed clips share a sheet. Render each pairing once, and keep every alias.
 presets = {}
 for config in sorted(Path(__file__).parent.glob('*.json')):
  for entry in json.loads(config.read_text()).get('clips', []):
   presets[tuple(entry['job'][:2])] = entry
 entries = []
 for actor, clips in manifest['characters'].items():
  for key, clip_config in clips.items():
   if clip_config['views']['front']['texture'] != f'{actor}_{key}_front.png': continue
   source = manifest['sources'][f'{actor}/{key}']
   path = Path(source['file']).relative_to('art-work/3d/characters')
   frames = source['frames']
   step = frames[1] - frames[0] if len(frames) > 1 else 1
   samples = list(range(frames[0],frames[-1]+1,step))
   if samples[-1] != frames[-1]: samples.append(frames[-1])
   if samples != frames: raise ValueError(f'Irregular sample times in {actor}/{key}')
   impact_frame = frames[clip_config['impact']] if clip_config['impact'] >= 0 else -1
   settings = dict(presets.get((actor,key), {}))
   shift = manifest.get('projection',{}).get('frame_shift_px',{}).get(f'{actor}/{key}', {})
   settings.update(job=[actor,key,str(path.parent),path.name,source['scene'],frames[0],frames[-1],step,impact_frame],
                   sha256=source['sha256'],loop=clip_config.get('loop',key=='walk'),frame_shift_px=shift)
   entries.append(settings)
 batch = {'clips':entries}
 jobs = [entry['job'] for entry in entries]
elif selected and (out/'clips.json').exists():
 manifest=json.loads((out/'clips.json').read_text())
if selected:
 jobs=[j for j in jobs if j[0] in selected or f"{j[0]}/{j[1]}" in selected]
for who,clip,folder,file,scene_name,start,end,step,impact in jobs:
 path=R/'art-work/3d/characters'/folder/file
 settings=next((x for x in batch.get('clips',[]) if x['job'][:2]==[who,clip]),{})
 source_hash=hashlib.sha256(path.read_bytes()).hexdigest()
 if settings.get('sha256'):assert source_hash==settings['sha256'],f'Source changed: {path}'
 bpy.ops.wm.open_mainfile(filepath=str(path),load_ui=False)
 s=bpy.data.scenes[scene_name] if scene_name else bpy.context.scene
 bpy.context.window.scene=s
 if 'carry_recovery' in settings:
  import runpy
  fit_recovery = runpy.run_path(str(Path(__file__).with_name('archer_bow_recovery.py')))['fit_recovery']
  fit_recovery(s, path.parent, settings['carry_recovery'])
 # QA ground is explicitly a reference surface, not part of the exported character.
 for obj in s.objects:
  if obj.name.startswith('QA Ground'):obj.hide_render=True
 cam=s.camera
 cam.data.type='ORTHO';cam.data.ortho_scale=settings.get('ortho_scale',2.75)
 source_engine=s.render.engine
 source_color=(s.view_settings.view_transform,s.view_settings.look,s.view_settings.exposure)
 for obj in s.objects:
  if obj.type=='LIGHT' and who=='elf':obj.data.energy*=1.32
 if hasattr(s,'eevee') and hasattr(s.eevee,'taa_render_samples'):s.eevee.taa_render_samples=16
 frames=list(range(start,end+1,step))
 if frames[-1]!=end:frames.append(end)
 cols=8;rows=math.ceil(len(frames)/cols)
 source_fps=s.render.fps/s.render.fps_base
 loop=settings.get('loop',clip=='walk')
 data={'frames':frames,'fps':source_fps/step,'cols':cols,'rows':rows,'impact':max(0,math.ceil((impact-start)/step)) if impact>=0 else -1,'views':{}}
 if loop:data['fps']=len(frames)*source_fps/(end-start+1)
 if settings:data['loop']=loop
 for view in settings.get('render_views', ['front','back']):
  foot=bake.configure_scene_camera(s,cam,view)
  camera_shift_x=settings.get('camera_shift_x',{}).get(view,0.0)
  shift = settings.get('frame_shift_px', {}).get(view, [0, 0])
  if settings.get('camera_lift') or camera_shift_x or any(shift):
   # Move only the framing, then recalculate the same world-origin anchor.
   # The rising dragon needs room for raised wings; scale and world size stay fixed.
   from mathutils import Vector
   from bpy_extras.object_utils import world_to_camera_view
   cam.location.z+=settings.get('camera_lift',0.0)
   units_per_pixel = cam.data.ortho_scale / 80
   cam.location+=cam.rotation_euler.to_quaternion()@Vector((camera_shift_x - shift[0]*units_per_pixel,shift[1]*units_per_pixel,0))
   bpy.context.view_layer.update()
   ndc=world_to_camera_view(s,cam,Vector((0,0,0)))
   foot=[round(ndc.x*80,2),round((1-ndc.y)*80,2)]
  if settings.get('preserve_engine'):s.render.engine=source_engine
  if who!='elf':
   s.view_settings.view_transform,s.view_settings.look,s.view_settings.exposure=source_color
  atlas=np.zeros((80*rows,80*cols,4),dtype=np.float32)
  for i,f in enumerate(frames):
   s.frame_set(f);s.render.filepath=f'/tmp/16days-combat-{who}-{os.getpid()}-frame.png';bpy.ops.render.render(write_still=True)
   pixels=bake.load_png_as_rgba(s.render.filepath)
   albedo,body_mask,_=bake.stylize_body_only(pixels)
   albedo[~body_mask]=0 # 不烘焙人工黑边；保留模型本身阴影。
   atlas[(i//cols)*80:(i//cols+1)*80,(i%cols)*80:(i%cols+1)*80]=albedo
  name=f'{who}_{clip}_{view}.png';bake.save_rgba_as_png(atlas,str(out/name))
  data['views'][view]={'texture':name,'foot':foot}
 data['baked_outline']=False
 if current:
  for candidate in manifest['characters'][who].values():
   for view, placement in data['views'].items():
    if candidate['views'][view]['texture'] == placement['texture']:
     candidate['views'][view]['foot'] = placement['foot']
 else:
  manifest['characters'].setdefault(who,{})[clip]=data
  manifest['sources'][f'{who}/{clip}']={'file':str(path.relative_to(R)),'sha256':hashlib.sha256(path.read_bytes()).hexdigest(),'scene':s.name,'frames':frames,'fps':data['fps'],'transform':settings.get('transform','Existing battle bake 80px, ortho 2.75, front/back + mirror; Elf existing battle lights x1.32; goblin/druid/eirvanna preserve source lights and color management; QA ground excluded')}
 if 'carry_recovery' in settings:
  manifest['sources'][f'{who}/{clip}']['carry_recovery'] = settings['carry_recovery']
 (out/'clips.json').write_text(json.dumps(manifest,ensure_ascii=False,indent=2))
 print('COMBAT_EXPORT_DONE',who,clip,flush=True)
