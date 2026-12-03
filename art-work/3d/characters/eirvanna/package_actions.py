import bpy,json,hashlib
from pathlib import Path
W=Path(__file__).resolve().parent
# Repair walk channel endpoint support before packaging.
f=W/'eirvanna-walk-review.blend';bpy.ops.wm.open_mainfile(filepath=str(f),load_ui=False);body=bpy.data.objects[bpy.context.scene['body']];a=body.data.shape_keys.animation_data.action
for l in a.layers:
 for st in l.strips:
  for bag in st.channelbags:
   for c in bag.fcurves:
    idx=int(c.data_path.split('contact ')[1][:3])
    for k in c.keyframe_points:
     if abs(k.co.x)<.001:k.co.y=1 if idx==0 else 0
    c.update()
bpy.ops.wm.save_as_mainfile(filepath=str(f),compress=True)
bpy.ops.wm.open_mainfile(filepath=str(W/'eirvanna-static-actions-review.blend'),load_ui=False)
ground=bpy.data.scenes['01 White robe - Ground breathing'];gbody=bpy.data.objects[ground['body']];parts=[gbody,gbody.parent,gbody.parent.parent]
for i,kind in enumerate(['staff','sword','bow']):
 src=bpy.data.scenes[f'{4+i:02} White robe - Floating {kind}'];s=src.copy();s.name=f'{7+i:02} White robe - Ground {kind}';s.use_fake_user=True
 old=bpy.data.objects[src['body']]
 for o in [old,old.parent,old.parent.parent]:s.collection.objects.unlink(o)
 for o in parts:s.collection.objects.link(o)
 s.camera=src.camera.copy();s.camera.data=src.camera.data.copy();s.collection.objects.link(s.camera);s['body']=gbody.name
for filename in ['eirvanna-walk-review.blend','eirvanna-fall-review.blend']:
 with bpy.data.libraries.load(str(W/filename),link=False) as (a,b):b.scenes=list(a.scenes)
 for s in b.scenes:
  s.name=s.name.replace('01 White robe - Ground walk','10 White robe - Ground walk').replace('02 White robe - Ground fall','11 White robe - Ground fall').replace('03 White robe - Lose hover and fall','12 White robe - Lose hover and fall');s.use_fake_user=True
  candidates=[o for o in s.objects if o.type=='MESH' and o.data.shape_keys]
  assert len(candidates)==1,[(o.name) for o in candidates]
  s['body']=candidates[0].name
for s in bpy.data.scenes:s.frame_set(0);s['status']='Independent review draft; pending author approval'
bpy.context.window.scene=bpy.data.scenes['01 White robe - Ground breathing']
out=W/'eirvanna-actions-review.blend';bpy.ops.wm.save_as_mainfile(filepath=str(out),compress=True)
r={'file':out.name,'sha256':hashlib.sha256(out.read_bytes()).hexdigest(),'scenes':[{ 'name':s.name,'body':s['body'],'range':[s.frame_start,s.frame_end]} for s in bpy.data.scenes],'sources':{n:hashlib.sha256((W/n).read_bytes()).hexdigest() for n in ['binding-intake.blend','eirvanna-static-actions-review.blend','eirvanna-walk-review.blend','eirvanna-fall-review.blend']},'status':'pending visual review'};(W/'actions-package.json').write_text(json.dumps(r,indent=2));print('PACKAGED',r,flush=True)
