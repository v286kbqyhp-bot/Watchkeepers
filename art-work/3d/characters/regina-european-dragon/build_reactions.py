"""Adapt original Fly and IdleSit on original dragon skeleton; meshes/weights untouched."""
import bpy,math,json,hashlib,sys,numpy as np
from pathlib import Path
from mathutils import Matrix,Vector,Quaternion
O=Path(__file__).resolve().parent;kind=sys.argv[sys.argv.index('--')+1]
source=O/'dragon-rising-roar-low-memory-review.blend';bpy.ops.wm.open_mainfile(filepath=str(source));s=bpy.data.scenes['01 Dragon - Fly'];bpy.context.window.scene=s
for sc in list(bpy.data.scenes):
 if sc!=s:bpy.data.scenes.remove(sc)
r=next(o for o in s.objects if o.type=='ARMATURE');meshes=[o for o in s.objects if o.type=='MESH'];fly=r.animation_data.action
poses={};axes={}
for f in range(1,81):
 s.frame_set(f);bpy.context.view_layer.update();poses[f]={b.name:(b.location.copy(),b.rotation_quaternion.copy(),b.scale.copy()) for b in r.pose.bones};axes[f]={b.name:(b.matrix.to_quaternion().inverted()@Vector((1,0,0))).normalized() for b in r.pose.bones}
with bpy.data.libraries.load(str(O/'source-import.blend'),link=False) as (a,b):b.actions=['Root|Idle Sit']
sit=b.actions[0];r.animation_data.action=sit;r.animation_data.action_slot=sit.slots[0];s.frame_set(1);bpy.context.view_layer.update();restpose={b.name:(b.location.copy(),b.rotation_quaternion.copy(),b.scale.copy()) for b in r.pose.bones}
sitaxes={b.name:(b.matrix.to_quaternion().inverted()@Vector((1,0,0))).normalized() for b in r.pose.bones}
sit_tail_y=(r.pose.bones['DEF-tail'].matrix.to_quaternion().inverted()@Vector((0,1,0))).normalized()
r.animation_data_clear();r.animation_data_create();act=bpy.data.actions.new('Dragon '+kind+' - original skeleton adaptation');r.animation_data.action=act;r.rotation_mode='QUATERNION'
def sm(a,b,x):x=max(0,min(1,(x-a)/(b-a)));return x*x*(3-2*x)
def curve(f,keys):
 for (a,v),(b,w) in zip(keys,keys[1:]):
  if f<=b:return v+(w-v)*sm(a,b,f)
 return keys[-1][1]
prev={};records=[];end=80 if kind=='hit' else 100
for f in range(1,end+1):
 s.frame_set(f);ff=(f-1)%80+1;blend=sm(10,40,f) if kind=='death' else 0
 for b in r.pose.bones:
  loc,q,sca=poses[ff][b.name];sl,sq,ss=restpose[b.name];b.rotation_mode='QUATERNION';b.location=loc.lerp(sl,blend);b.rotation_quaternion=q.slerp(sq,blend);b.scale=sca.lerp(ss,blend)
  if kind=='hit':
   deg=curve(f,[(1,0),(5,0),(9,-8),(15,-6),(34,0),(80,0)]) if b.name=='DEF-Spine' else curve(f,[(1,0),(6,0),(11,-5),(18,-3),(36,0),(80,0)]) if b.name in ['DEF-neck','DEF-neck.001','DEF-neck.002','DEF-neck.003'] else 0
   axis=axes[ff][b.name]
  else:deg=10*sm(30,60,f) if b.name in ['DEF-neck','DEF-neck.001','DEF-neck.002','DEF-neck.003'] else 0;axis=sitaxes[b.name]
  if deg:b.rotation_quaternion=b.rotation_quaternion@Quaternion(axis,math.radians(deg))
  if kind=='death' and b.name=='DEF-tail':b.rotation_quaternion=b.rotation_quaternion@Quaternion(sit_tail_y,math.radians(82)*sm(12,45,f))
  if b.name in prev:b.rotation_quaternion.make_compatible(prev[b.name])
  prev[b.name]=b.rotation_quaternion.copy()
  for path in ['location','rotation_quaternion','scale']:b.keyframe_insert(path,frame=f,group=b.name)
 r.matrix_basis=Matrix.Identity(4);bpy.context.view_layer.update()
 if kind=='hit':
  r.location.y=curve(f,[(1,0),(5,0),(11,1.2),(18,.9),(40,0),(80,0)]);r.location.z=curve(f,[(1,0),(7,0),(15,-.7),(40,0),(80,0)])
 else:
  pivot=r.pose.bones['DEF-Spine'].head.copy();roll=math.radians(-82)*sm(12,45,f);r.matrix_basis=Matrix.Translation(pivot)@Matrix.Rotation(roll,4,'Y')@Matrix.Translation(-pivot);bpy.context.view_layer.update()
  dg=bpy.context.evaluated_depsgraph_get();minz=min((o.evaluated_get(dg).matrix_world@v.co).z for o in meshes for v in o.evaluated_get(dg).data.vertices)
  if f==1:initial_floor=minz
  altitude=initial_floor*(1-sm(8,38,f));r.location.z+=(altitude-minz)/.1
 for path in ['location','rotation_quaternion','scale']:r.keyframe_insert(path,frame=f,group='Root reaction')
 if f in [1,9,15,25,38,45,60,80,100]:records.append({'frame':f,'root_location':list(r.location),'fold_blend':blend})
for layer in act.layers:
 for strip in layer.strips:
  for bag in strip.channelbags:
   for fc in bag.fcurves:
    for k in fc.keyframe_points:k.interpolation='LINEAR'
s.name='Dragon - '+('Hit recoil' if kind=='hit' else 'Lose flight and death');s.frame_start=1;s.frame_end=end;s.render.fps=24;s.sync_mode='FRAME_DROP';s.timeline_markers.clear()
for name,f in ([('Hit',5),('Recoil',11),('Recover',40)] if kind=='hit' else [('Loss of flight',8),('Ground contact',38),('Settle',60),('Hold corpse',80)]):s.timeline_markers.new(name,frame=f)
s['status']='Draft pending six-angle/continuous review and native author review';s['original_geometry_weights']='unchanged';s['review_center']=(0,-.1,.85);s['review_scale']=3.4;s.camera.data.ortho_scale=3.4;s.camera.location=(3,-5,2.5);s.camera.rotation_euler=(Vector((0,-.1,.85))-s.camera.location).to_track_quat('-Z','Y').to_euler();s.frame_set(1)
bpy.ops.outliner.orphans_purge(do_recursive=True);file=O/f'dragon-{kind}-low-memory-review.blend';bpy.ops.wm.save_as_mainfile(filepath=str(file),compress=True)
(O/f'{kind}-build.json').write_text(json.dumps({'file':file.name,'sha256':hashlib.sha256(file.read_bytes()).hexdigest(),'source_sha256':hashlib.sha256(source.read_bytes()).hexdigest(),'fps':24,'range':[1,end],'sources':['Original Fly','Original IdleSit'] if kind=='death' else ['Original Fly'],'mesh_weights':'untouched','records':records,'status':'draft pending QA'},indent=2))
