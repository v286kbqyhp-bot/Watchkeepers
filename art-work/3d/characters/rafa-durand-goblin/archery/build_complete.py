"""Complete the selected Kevin archery clip with contact adaptation and source props.
Original character geometry/weights and all non-arm pose tracks are retained.
"""
import bpy,math,json,hashlib,numpy as np
from pathlib import Path
from mathutils import Matrix,Vector
W=Path(__file__).resolve().parent;R=W.parents[4]
BASE=W/'goblin-archery-body-trial.blend'
bpy.ops.wm.open_mainfile(filepath=str(BASE),load_ui=False)
s=bpy.data.scenes['Goblin - Archery body trial'];bpy.context.window.scene=s;s.name='Goblin - Complete archery'
rig=bpy.data.objects['rafa-durand-goblin fitted rig'];before=set(bpy.data.objects)
bpy.ops.import_scene.fbx(filepath=str(R/'art-library/sources/3d/animations/kevin-human-archer-free/original/Models/Props/HumanArcher_Bow.fbx'))
added=set(bpy.data.objects)-before;bow=next(o for o in added if o.type=='ARMATURE');bow.name='Kevin bow - goblin grip';bm=next(o for o in added if o.type=='MESH')
for ob in added:
 if ob.type=='MESH':ob.data.transform(Matrix.Rotation(math.pi/2,4,'X'));ob.matrix_parent_inverse=Matrix.Identity(4);ob.matrix_basis=Matrix.Identity(4)
for pb in bow.pose.bones:pb.matrix_basis=Matrix.Identity(4)
bow.animation_data_clear();bow.animation_data_create();bow.animation_data.action=bpy.data.actions.new('Goblin bow contacts');bow.rotation_mode='QUATERNION'
palette=bpy.data.images.load(str(R/'art-library/sources/3d/animations/kevin-human-archer-free/original/Textures/HumanAnimations_ColorPalette.png'),check_existing=True)
mat=bpy.data.materials.new('Kevin source bow palette');mat.use_nodes=True;tex=mat.node_tree.nodes.new('ShaderNodeTexImage');tex.image=palette;mat.node_tree.links.new(tex.outputs['Color'],mat.node_tree.nodes.get('Principled BSDF').inputs['Base Color']);mat.node_tree.nodes.active=tex;bm.data.materials.clear();bm.data.materials.append(mat)

rig.animation_data.action=rig.animation_data.action.copy();rig.animation_data.action.name='Goblin - Kevin male archery with bow contacts'
bow.animation_data.action=bow.animation_data.action.copy();bow.animation_data.action.name='Kevin bow - grip flex and release'
rest={b.name:b.matrix_local.copy() for b in rig.data.bones}
def smooth(a,b,t):
 t=max(0,min(1,(t-a)/(b-a)));return t*t*(3-2*t)
def nock():return rig.matrix_world@rig.pose.bones['hand_r'].matrix@rest['hand_r'].inverted()@Vector((-.275,-.055,1.065))
def grip():return rig.matrix_world@rig.pose.bones['hand_l'].matrix@rest['hand_l'].inverted()@Vector((.275,-.055,1.065))
cache=[]
for f in range(146):
 s.frame_set(f);bpy.context.view_layer.update();cache.append({'mat':{b.name:b.matrix.copy() for b in rig.pose.bones},'basis':{b.name:b.matrix_basis.copy() for b in rig.pose.bones},'nock':nock(),'grip':grip(),'root':rig.matrix_world.copy(),'bow_q':bow.rotation_quaternion.copy()})
anchor=cache[35]['root']@cache[35]['mat']['Head'];anchor_local=rig.data.bones['Head'].matrix_local.inverted()@Vector((-.105,-.125,1.66))
def solve_arm(side,goal):
 a=rig.pose.bones['upperarm_'+side];b=rig.pose.bones['lowerarm_'+side];h=rig.pose.bones['hand_'+side]
 shoulder=a.head.copy();elbow=b.head.copy();wrist=h.head.copy();ha=h.matrix.copy();aa=a.matrix.copy();bb=b.matrix.copy()
 delta=goal-shoulder;length=delta.length;L1=a.bone.length;L2=b.bone.length;axis=delta.normalized()
 length=min(max(length,abs(L1-L2)+.002),L1+L2-.001);goal=shoulder+axis*length
 pole=elbow-shoulder-axis*(elbow-shoulder).dot(axis)
 if pole.length<1e-5:pole=axis.cross(Vector((0,0,1)))
 pole.normalize();along=(L1*L1-L2*L2+length*length)/(2*length);height=math.sqrt(max(0,L1*L1-along*along));newelbow=shoulder+axis*along+pole*height
 for pb,old,start,end in [(a,aa,shoulder,newelbow),(b,bb,newelbow,goal)]:
  swing=(old.to_3x3()@Vector((0,1,0))).rotation_difference((end-start).normalized())
  pb.matrix=Matrix.Translation(start)@(swing@old.to_quaternion()).to_matrix().to_4x4();bpy.context.view_layer.update()
 h.matrix=Matrix.Translation(goal)@ha.to_quaternion().to_matrix().to_4x4();bpy.context.view_layer.update()
 return (goal-shoulder).length
poses=[];max_len=0.;max_nonarm=0.;lastq=None;prev_arm={}
for f,c in enumerate(cache):
 s.frame_set(f)
 for b in rig.pose.bones:b.matrix_basis=c['basis'][b.name]
 bpy.context.view_layer.update()
 support=1-smooth(106,128,f) if f<=128 else smooth(128,145,f)
 left=rig.pose.bones['hand_l'].head.copy()+Vector((0,0,.035))*support
 solve_arm('l',left)
 g=grip();headworld=rig.matrix_world@rig.pose.bones['Head'].matrix;full=headworld@anchor_local
 draw=smooth(0,12,f)
 start=g+Vector((.015,.24,.03))
 desired=start.lerp(full,draw)
 if f>105:
  # Preserve authored release/recovery displacement relative to the held anchor.
  recoil_scale=.6+.4*smooth(106,118,f)
  desired=(cache[f]['nock']-cache[105]['nock'])*recoil_scale+(cache[105]['root']@cache[105]['mat']['Head']@anchor_local)
  desired=desired.lerp(c['nock'],smooth(106,128,f))
  if f>=128:desired=c['nock'].lerp(start,smooth(128,145,f))
 offset=nock()-(rig.matrix_world@rig.pose.bones['hand_r'].head)
 solve_arm('r',rig.matrix_world.inverted()@(desired-offset))
 for side in ['l','r']:
  for part in ['upperarm','lowerarm','hand']:
   b=rig.pose.bones[part+'_'+side];b.rotation_mode='QUATERNION';b.scale=(1,1,1)
   if b.name in prev_arm:b.rotation_quaternion.make_compatible(prev_arm[b.name])
   prev_arm[b.name]=b.rotation_quaternion.copy()
   for prop in ['rotation_quaternion','location']:b.keyframe_insert(data_path=prop,frame=f)
 bpy.context.view_layer.update();g=grip();n=nock()
 for b in rig.pose.bones:
  max_len=max(max_len,abs((b.tail-b.head).length-b.bone.length))
  if not any(b.name.startswith(k) for k in ['upperarm','lowerarm','hand','index','middle','ring','pinky','thumb']):max_nonarm=max(max_nonarm,float(np.max(np.abs(np.array(b.matrix)-np.array(c['mat'][b.name])))))
 poses.append({'grip':g.copy(),'nock':n.copy()})
# Reuse the selected animation pack's original arrow and UV/palette.
before=set(bpy.data.objects);bpy.ops.import_scene.fbx(filepath=str(R/'art-library/sources/3d/animations/kevin-human-archer-free/original/Models/Props/HumanArcher_Arrow.fbx'))
arrow=next(o for o in set(bpy.data.objects)-before if o.type=='MESH');arrow.name='Kevin arrow - nocked then released';arrow.rotation_mode='QUATERNION';arrow.scale=(.0075,)*3
arrow.data.materials.clear()
for mat in bm.data.materials:arrow.data.materials.append(mat)
arrow['source_asset']='Kevin Iglesias Human Archer Animations FREE / original arrow'
curve=bpy.data.curves.new('Bowstring - authorized connecting curve','CURVE');curve.dimensions='3D';curve.resolution_u=1;curve.bevel_depth=.00125;curve.bevel_resolution=2
sp=curve.splines.new('POLY');sp.points.add(2)
string=bpy.data.objects.new('Bowstring - tips and nocking point',curve);s.collection.objects.link(string)
mat=bpy.data.materials.new('Bowstring - plain dark flax');mat.diffuse_color=(.17,.105,.047,1);mat.use_nodes=True;bs=mat.node_tree.nodes.get('Principled BSDF');bs.inputs['Base Color'].default_value=mat.diffuse_color;bs.inputs['Roughness'].default_value=.8;curve.materials.append(mat)
string['authorization']='2026-11-30 author: 可以，用曲线补弓弦'
tip0=Vector((-31.818956,0,97.904594));tip1=Vector((-31.818956,0,-97.904594));string_length=(tip0-tip1).length
shot_origin=None;shot_aim=None;lastaim=None;records=[];release_pose=None
for f,p in enumerate(poses):
 s.frame_set(f);g=p['grip'];n=p['nock']
 newaim=(g+Vector((0,0,.03))-n).normalized()
 if f<=105:aim=newaim
 else:
  carry=Vector((0,-1,0));aim=lastaim.lerp(carry,smooth(108,126,f)).normalized();aim=aim.lerp(newaim,smooth(128,145,f)).normalized()
 if f<=105:lastaim=aim.copy()
 up=Vector((0,0,1));y=up.cross(aim).normalized();z=aim.cross(y).normalized();q=Matrix((aim,y,z)).transposed().to_quaternion()
 if lastq:q.make_compatible(lastq)
 lastq=q.copy();bow.location=g;bow.rotation_quaternion=q;bow.scale=(.0065,)*3;bpy.context.view_layer.update()
 local=bow.matrix_world.inverted()@n;restn=Vector((tip0.x,0,local.z if f<=105 else release_pose.z))
 if f==105:release_pose=local.copy();shot_origin=n.copy();shot_aim=aim.copy()
 if 105<f<145:
  ratio={106:.20,107:-.055,108:.025,109:-.009}.get(f,0)
  local=restn+(release_pose-restn)*ratio
 def tips(theta):return Matrix.Rotation(-theta,3,'Y')@tip0,Matrix.Rotation(theta,3,'Y')@tip1
 lo=0.;hi=math.radians(38)
 if (tip0-local).length+(tip1-local).length>string_length:
  for _ in range(36):
   mid=(lo+hi)/2;a,b=tips(mid)
   if (a-local).length+(b-local).length>string_length:lo=mid
   else:hi=mid
  bend=(lo+hi)/2
 else:bend=0
 for name,ang in [('B-bowLimb01',-bend),('B-bowLimb02',bend)]:
  pb=bow.pose.bones[name];pb.matrix=Matrix.Rotation(ang,4,'Y')@pb.bone.matrix_local;pb.rotation_mode='QUATERNION';pb.keyframe_insert(data_path='rotation_quaternion',frame=f)
 pb=bow.pose.bones['B-nockPoint'];M=pb.bone.matrix_local.copy();M.translation=local;pb.matrix=M;pb.keyframe_insert(data_path='location',frame=f)
 for prop in ['location','rotation_quaternion','scale']:bow.keyframe_insert(data_path=prop,frame=f)
 bpy.context.view_layer.update();a,b=tips(bend);aw=bow.matrix_world@a;bw=bow.matrix_world@b;nw=bow.matrix_world@local
 for pt,pos in zip(sp.points,[aw,nw,bw]):pt.co=(*pos,1);pt.keyframe_insert(data_path='co',frame=f)
 if f<=105:
  shaftaim=(g+Vector((0,0,.035))+y*.023-nw).normalized();arrow.location=nw;aq=shaftaim.to_track_quat('Y','Z')
  if f==105:shot_aim=shaftaim.copy()
 else:
  if f==106:
   shot_origin=nw.copy();shot_aim=(g+Vector((0,0,.035))+y*.023-nw).normalized()
  distance=18*(f-106)/30
  arrow.location=shot_origin+shot_aim*distance;aq=shot_aim.to_track_quat('Y','Z')
 arrow.rotation_quaternion=aq;arrow.hide_render=f>=111;arrow.hide_viewport=f>=111
 if f==145:arrow.location=nw;arrow.rotation_quaternion=(g+Vector((0,0,.035))+y*.023-nw).normalized().to_track_quat('Y','Z');arrow.hide_render=False;arrow.hide_viewport=False
 for prop in ['location','rotation_quaternion','hide_render','hide_viewport']:arrow.keyframe_insert(data_path=prop,frame=f)
 records.append({'frame':f,'grip':list(g),'hand_nock':list(n),'string_nock':list(nw),'tip_upper':list(aw),'tip_lower':list(bw),'bend_degrees':math.degrees(bend),'string_length_m':(aw-nw).length+(bw-nw).length,'arrow_origin':list(arrow.location),'arrow_visible':not arrow.hide_render})
for a in [rig.animation_data.action,bow.animation_data.action,arrow.animation_data.action,curve.animation_data.action]:
 for layer in a.layers:
  for strip in layer.strips:
   for bag in strip.channelbags:
    for fc in bag.fcurves:
     for k in fc.keyframe_points:k.interpolation='CONSTANT' if 'hide_' in fc.data_path else 'LINEAR'
s.frame_start=0;s.frame_end=144;s.render.fps=30;s.sync_mode='FRAME_DROP';s.use_fake_user=True;s.timeline_markers.clear()
for label,f in [('Nocked - start draw',0),('Aim / authored hold',24),('Release',106),('Arrow clear',108),('Recovery',128)]:s.timeline_markers.new(label,frame=f)
s.camera.location=(-4,-6,2.4);s.camera.rotation_euler=(Vector((0,-.2,1.0))-s.camera.location).to_track_quat('-Z','Y').to_euler();s.camera.data.ortho_scale=2.65
s['status']='Complete archery review: draw, hold, string release, arrow flight and recovery; pending author approval'
t=bpy.data.texts.get('ANIMATION_REVIEW') or bpy.data.texts.new('ANIMATION_REVIEW');t.clear();t.write('Goblin archery review: Kevin Iglesias male Load/Hold/Release, original bow/arrow, authorized curve bowstring. Fixed approved lower-body stance; arm contacts adapted. 30fps 0-144, release106. Pending author review.')
s.render.engine='BLENDER_WORKBENCH';s.display.shading.color_type='TEXTURE';s.display.shading.light='STUDIO';s.display.shading.show_shadows=False
for im in bpy.data.images:
 if im.size[0]>1024:im.scale(1024,1024)
 if im.size[0]>0:im.pack()
for sc in list(bpy.data.scenes):
 if sc!=s:bpy.data.scenes.remove(sc)
# Only show the relevant body, original cloth, bow, string and arrow.
for ob in s.objects:
 if ob.type=='ARMATURE':ob.hide_render=True
s.frame_set(35)
bpy.ops.wm.save_as_mainfile(filepath=str(W/'goblin-archery-low-memory-review.blend'),compress=True)
(W/'archery-complete-motion.json').write_text(json.dumps({'file':'goblin-archery-low-memory-review.blend','sha256':hashlib.sha256((W/'goblin-archery-low-memory-review.blend').read_bytes()).hexdigest(),'source':BASE.name,'max_bone_length_error':max_len,'non_arm_pose_error':max_nonarm,'release_frame':106,'string_rest_length_m':string_length*.0065,'bowstring_status':'curve authorized by author 2026-11-30','records':records},indent=2));print('COMPLETE DRAFT SAVED',max_len,max_nonarm,flush=True)
