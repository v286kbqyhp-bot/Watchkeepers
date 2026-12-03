"""Retain approved hover hit upper-body motion on the planted ground stance."""
import bpy,json,hashlib
from pathlib import Path
from mathutils import Matrix,Vector
W=Path(__file__).resolve().parent;BASE=W/'druid-ground-idle-heel-planted-review.blend';HIT=W/'druid-reactions-review.blend'
bpy.ops.wm.open_mainfile(filepath=str(HIT),load_ui=False);clips={}
for sc in bpy.data.scenes:
 bpy.context.window.scene=sc;r=bpy.data.objects[sc['rig']];seq=[]
 for f in range(181):
  sc.frame_set(f);seq.append({p.name:p.matrix.copy() for p in r.pose.bones})
 clips[sc['source_action']]=seq
bpy.ops.wm.open_mainfile(filepath=str(BASE),load_ui=False);base=bpy.context.scene;base.frame_set(0);body=bpy.data.objects[base['body']];rig=bpy.data.objects[base['rig']];pose={p.name:p.matrix.copy() for p in rig.pose.bones};basis={p.name:p.matrix_basis.copy() for p in rig.pose.bones};rest={b.name:b.matrix_local.copy() for b in rig.data.bones}
order=[]
def visit(b):
 order.append(b.name)
 for c in b.children:visit(c)
visit(rig.data.bones['root']);scenes=[]
for i,(kind,seq) in enumerate(clips.items()):
 sc=base if i==0 else base.copy()
 if i:
  sc.collection.objects.unlink(body);sc.collection.objects.unlink(rig);sc.collection.objects.unlink(base.camera)
  rg=rig.copy();rg.data=rig.data.copy();rg.name='Druid Ground '+kind+' rig';sc.collection.objects.link(rg)
  ob=body.copy();ob.name='Druid Ground '+kind+' body';next(m for m in ob.modifiers if m.type=='ARMATURE').object=rg;sc.collection.objects.link(ob)
  cam=base.camera.copy();cam.data=cam.data.copy();sc.collection.objects.link(cam);sc.camera=cam
 else:rg=rig;ob=body
 bpy.context.window.scene=sc;sc.name=f'{i+1:02} Druid - Ground {kind}';rg.animation_data_clear();rg.animation_data_create();a=bpy.data.actions.new('Druid Ground '+kind+' - approved upper reaction');a.use_fake_user=True;rg.animation_data.action=a;previous={}
 for f in range(181):
  sc.frame_set(f);world={}
  for n in order:
   b=rg.data.bones[n];p=rg.pose.bones[n]
   if n in seq[f] and n!='root':
    q=seq[f][n].to_quaternion()@seq[0][n].to_quaternion().inverted()@pose[n].to_quaternion();pn=b.parent.name
    h=world[pn]@pose[pn].inverted()@pose[n].translation;world[n]=Matrix.Translation(h)@q.to_matrix().to_4x4()
    p.matrix_basis=b.convert_local_to_pose(world[n],b.matrix_local,invert=True,parent_matrix=world[pn],parent_matrix_local=rest[pn])
   else:
    p.matrix_basis=basis[n];world[n]=pose[n].copy()
   p.rotation_mode='QUATERNION';p.scale=(1,1,1)
   if n in previous:p.rotation_quaternion.make_compatible(previous[n])
   previous[n]=p.rotation_quaternion.copy()
   for prop in ['location','rotation_quaternion']:p.keyframe_insert(data_path=prop,frame=f)
 for l in a.layers:
  for st in l.strips:
   for bag in st.channelbags:
    for c in bag.fcurves:
     for k in c.keyframe_points:k.interpolation='LINEAR'
 sc['body']=ob.name;sc['rig']=rg.name;sc['source_action']=kind;sc['status']='Grounded derivative of approved hit; pending review';sc['review_frames']=[0,30,35,40,45,55,70,100,179];sc['review_continuous_range']=[30,90];sc['review_center']=(-.1,-.1,.85);sc['review_scale']=2.55
 sc.frame_start=0;sc.frame_end=179;sc.render.fps=30;sc.sync_mode='FRAME_DROP';sc.use_fake_user=True;sc.frame_set(0);scenes.append(sc)
bpy.context.window.scene=scenes[0];out=W/'druid-ground-hits-review.blend';bpy.ops.wm.save_as_mainfile(filepath=str(out),compress=True)
(W/'ground-hits-build.json').write_text(json.dumps({'file':out.name,'sha256':hashlib.sha256(out.read_bytes()).hexdigest(),'stance_sha256':hashlib.sha256(BASE.read_bytes()).hexdigest(),'hit_sha256':hashlib.sha256(HIT.read_bytes()).hexdigest(),'scenes':[s.name for s in scenes],'status':'pending review'},indent=2))
