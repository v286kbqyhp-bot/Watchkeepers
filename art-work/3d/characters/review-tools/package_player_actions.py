"""One review entry; deduplicate identical packed images, never alter motions."""
import bpy,json,hashlib,re,numpy as np
from pathlib import Path
W=Path(__file__).resolve().parent.parent;OUT=W/'review-20261201';OUT.mkdir(exist_ok=True)
files=[('elf-silver-armor',f'elf-air-{k}-review.blend') for k in ['sword','bow','staff']]+[
 ('sylveraeth','druid-ground-attacks-review.blend'),('eirvanna','eirvanna-hit-review.blend'),
 ('elf-silver-armor','elf-hover-idle-move-review.blend'),('elf-silver-armor','elf-air-hit-review.blend'),('elf-silver-armor','elf-air-fall-review.blend'),
 ('sylveraeth','druid-ground-hits-review.blend'),('sylveraeth','druid-ground-walk-trial.blend'),('sylveraeth','druid-ground-fall-review.blend'),('sylveraeth','druid-ground-idle-heel-planted-review.blend')]
bpy.ops.wm.read_factory_settings(use_empty=True);empty=bpy.context.scene;scenes=[];manifest=[]
for folder,name in files:
 file=W/folder/name;sha=hashlib.sha256(file.read_bytes()).hexdigest()
 with bpy.data.libraries.load(str(file),link=False) as (lib,dst):dst.scenes=sorted(lib.scenes)
 for sc in dst.scenes:
  old_name=sc.name;sc.name=f'{len(scenes)+1:02} '+re.sub(r'^\d+\s+','',old_name);sc.use_fake_user=True
  for key in ['body','rig']:
   if key in sc:
    old=sc[key];matches=[o for o in sc.objects if o.name==old or o.name.startswith(old+'.')]
    if len(matches)==1:sc[key]=matches[0].name
  sc['review_source_file']=str(file);sc['review_source_sha256']=sha;sc['author_review']='Pending; this batch is not an approval or runtime replacement';scenes.append(sc)
  manifest.append({'scene':sc.name,'source':str(file),'source_sha256':sha,'fps':sc.render.fps,'range':[sc.frame_start,sc.frame_end]})
bpy.context.window.scene=scenes[0];bpy.data.scenes.remove(empty)
def geometry_receipt():
 receipt={}
 for s in scenes:
  bpy.context.window.scene=s;row={}
  for f in sorted({s.frame_start,(s.frame_start+s.frame_end)//2,s.frame_end}):
   s.frame_set(f);dg=bpy.context.evaluated_depsgraph_get();h=hashlib.sha256()
   for o in sorted(s.objects,key=lambda x:x.name):
    if o.type!='MESH' or o.hide_render:continue
    ev=o.evaluated_get(dg);v=np.empty(len(ev.data.vertices)*3,np.float32);ev.data.vertices.foreach_get('co',v);h.update(o.name.encode());h.update(v.tobytes());h.update(np.array(ev.matrix_world,np.float32).tobytes())
   row[f]=h.hexdigest()
  receipt[s.name]=row
 return receipt
before=geometry_receipt();seen={};dedup=[]
for im in list(bpy.data.images):
 if not im.packed_file or im.source=='TILED':continue
 key=(hashlib.sha256(im.packed_file.data).hexdigest(),im.colorspace_settings.name,im.alpha_mode)
 if key in seen:
  keep=seen[key];dedup.append({'removed':im.name,'kept':keep.name,'bytes':im.packed_file.size});im.user_remap(keep);bpy.data.images.remove(im)
 else:seen[key]=im
after=geometry_receipt();assert before==after
bpy.context.window.scene=scenes[0]
for s in scenes:s.frame_set(0)
for screen in bpy.data.screens:
 for area in screen.areas:
  if area.type=='VIEW_3D':
   sp=area.spaces.active;sp.shading.type='MATERIAL';sp.shading.use_scene_lights=False;sp.shading.use_scene_world=False;sp.overlay.show_overlays=False;sp.region_3d.view_perspective='CAMERA'
text=bpy.data.texts.new('REVIEW_README');text.write('玩家角色动作检查包 · 2026-12-01\n上方 Scene 下拉框切换动作，空格播放／暂停。\n新增 16 项＋德鲁伊地面站立复核，共 17 个场景。\n全部待作者视觉审核；未替换 Godot 运行资产。\n地精射击和飞行按作者要求暂留。战锤素材／动作尚待选定。\n德鲁伊走路披风下沿存在最多约 1.9 cm 接地交叠，留给作者按像素尺度判断。\n')
file=OUT/'player-actions-review-20261201.blend';bpy.ops.wm.save_as_mainfile(filepath=str(file),compress=True)
report={'file':str(file),'sha256':hashlib.sha256(file.read_bytes()).hexdigest(),'scenes':manifest,'duplicate_images_removed':dedup,'deduplicated_bytes':sum(x['bytes'] for x in dedup),'geometry_before_after_identical':True,'geometry_receipt':after,'status':'Pending package readback and native author review'}
(OUT/'manifest.json').write_text(json.dumps(report,indent=2));print(json.dumps({k:v for k,v in report.items() if k not in ['duplicate_images_removed','geometry_receipt']}),flush=True)
