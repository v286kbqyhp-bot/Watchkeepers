"""Adapt existing bow meshes to unchanged goblin walk/reactions. No new mesh design or bone animation."""
import bpy,json,hashlib,sys
from pathlib import Path
R=Path(__file__).resolve().parents[3]; W=R/'art-work/3d/characters/rafa-durand-goblin'; A=W/'archery'; source=A/'goblin-archery-shoulder-refit-review.blend'
bpy.ops.wm.open_mainfile(filepath=str(source)); s=bpy.context.scene; s.frame_set(0)
rig=bpy.data.objects['rafa-durand-goblin fitted rig']; hand=rig.matrix_world@rig.pose.bones['hand_l'].matrix
props=[]
for name in ['Human_BowMesh','Bowstring - tips and nocking point']:
 ob=bpy.data.objects[name]; ev=ob.evaluated_get(bpy.context.evaluated_depsgraph_get())
 mesh=bpy.data.meshes.new_from_object(ev); mesh.use_fake_user=True
 # Store converted mesh/material in an intermediate library before loading original walk file.
 new=bpy.data.objects.new('Archer carry '+name,mesh); new.matrix_world=ob.matrix_world.copy(); new.use_fake_user=True
 new['hand_relative']=[v for row in hand.inverted()@ob.matrix_world for v in row]; props.append(new)
idle_only='--idle' in sys.argv
lib=Path('/tmp/16days-archer-idle-props.blend' if idle_only else '/tmp/16days-archer-carry-props.blend'); bpy.data.libraries.write(str(lib),set(props))
jobs=[('walk','goblin-walk-review.blend',0,39),('hit','goblin-hit-review.blend',24,44),('hit_head','goblin-hit-review.blend',24,44),('defeat','goblin-defeat-review.blend',0,96)]
# hit_head reuses the existing authored head-reaction source if present in formal manifest.
manifest=json.loads((R/'game/battle/art/units/combat/clips.json').read_text())
head=manifest['sources']['goblin/hit_head']; jobs[2]=('hit_head',str((R/head['file']).relative_to(W)),min(head['frames']),max(head['frames']))
if idle_only: jobs=[('idle','goblin-idle-review.blend',0,49)]
bpy.ops.wm.open_mainfile(filepath=str(W/jobs[0][1]),load_ui=False)
from mathutils import Matrix
records=[]
for i,(key,file,start,end) in enumerate(jobs):
 if i==0: sc=bpy.context.scene
 else:
  with bpy.data.libraries.load(str(W/file),link=False) as (src,dst): dst.scenes=[src.scenes[0]]
  sc=dst.scenes[0]
 bpy.context.window.scene=sc; sc.name='Archer carry - '+key
 rig=next(o for o in sc.objects if o.type=='ARMATURE' and 'fitted rig' in o.name)
 for ob in sc.objects:
  if ob.name.startswith('SWORD'): ob.hide_render=True; ob.hide_set(True)
 with bpy.data.libraries.load(str(lib),link=False) as (src,dst): dst.objects=src.objects
 copies=dst.objects
 for ob in copies:
  sc.collection.objects.link(ob); ob.rotation_mode='QUATERNION'; ob.use_fake_user=False
 for f in range(start,end+1):
  sc.frame_set(f); bpy.context.view_layer.update(); hand=rig.matrix_world@rig.pose.bones['hand_l'].matrix
  for ob in copies:
   rel=ob['hand_relative']; ob.matrix_world=hand@Matrix([rel[j:j+4] for j in range(0,16,4)])
   for prop in ['location','rotation_quaternion','scale']: ob.keyframe_insert(data_path=prop,frame=f)
 sc.frame_start=start; sc.frame_end=end; sc.frame_set(start)
 records.append({'key':key,'scene':sc.name,'source':str((W/file).relative_to(R)),'sha256':hashlib.sha256((W/file).read_bytes()).hexdigest(),'frames':[start,end]})
bpy.context.window.scene=bpy.data.scenes['Archer carry - '+jobs[0][0]]
out=A/('goblin-archer-idle-review.blend' if idle_only else 'goblin-archer-carry-review.blend'); bpy.ops.wm.save_as_mainfile(filepath=str(out),compress=idle_only)
(A/('archer-idle-receipt.json' if idle_only else 'archer-carry-receipt.json')).write_text(json.dumps({'source_bow':str(source.relative_to(R)),'source_bow_sha256':hashlib.sha256(source.read_bytes()).hexdigest(),'file':str(out.relative_to(R)),'sha256':hashlib.sha256(out.read_bytes()).hexdigest(),'adaptation':'Existing evaluated bow and string follow original hand_l; original body/cloth animations unchanged; sword hidden; no source files saved','clips':records},indent=2))
print('ARCHER_CARRY_READY',flush=True)
