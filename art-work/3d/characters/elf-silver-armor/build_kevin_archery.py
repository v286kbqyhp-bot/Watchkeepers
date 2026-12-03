"""Retarget licensed Kevin female archery onto existing elf, preserving rest mesh/weights/bone lengths."""
import bpy,json,math,hashlib
from pathlib import Path
from mathutils import Matrix,Vector,Quaternion
import numpy as np
O=Path(__file__).resolve().parent
ROOT=O.parents[3]
SRC=ROOT/'art-library/sources/3d/animations/kevin-human-archer-free/original'
OUT=ROOT/'art-work/2d/characters/elf-silver-armor/kevin-archery'
OUT.mkdir(parents=True,exist_ok=True)
bpy.ops.wm.open_mainfile(filepath=str(O/'elf-wavy-bob-review.blend'),load_ui=False)
s=bpy.context.scene
for sc in list(bpy.data.scenes):
 if sc!=s:bpy.data.scenes.remove(sc)
s.name='01 Elf - Kevin female archery'
tgt=next(o for o in s.objects if o.name.startswith('Elf Quaternius'))
meshes=[o for o in s.objects if o.type=='MESH' and not o.hide_render and (o.get('source_asset') or 'Wavy Bob' in o.name)]
for o in s.objects:
 if o.type=='MESH' and o not in meshes:o.hide_set(True);o.hide_render=True
 if o.type=='ARMATURE' and o!=tgt:o.hide_set(True);o.hide_render=True
# Do not alter body geometry, weights, rest bones or inherited object transforms.
tgt.animation_data_clear();tgt.location=(0,0,0)
for pb in tgt.pose.bones:pb.matrix_basis=Matrix.Identity(4)
bpy.context.view_layer.update()
rest={b.name:b.matrix_local.copy() for b in tgt.data.bones}
rigs={};samples={};source_actions={}
for clip in ['Load','Hold','Release']:
 before=set(bpy.data.objects)
 bpy.ops.import_scene.fbx(filepath=str(SRC/f'Animations/Female/Combat/Bow/HumanF@BowShot01 - {clip}.fbx'))
 rig=next(o for o in set(bpy.data.objects)-before if o.type=='ARMATURE')
 rig.name='Kevin original female '+clip
 act=rig.animation_data.action;act.name='Kevin HumanF BowShot01 '+clip;act.use_fake_user=True
 fps=s.render.fps/s.render.fps_base
 start,end=act.frame_range
 count=round((end-start)*30/fps)
 seq=[]
 for i in range(count+1):
  f=start+(end-start)*i/count;s.frame_set(int(f),subframe=f-int(f));bpy.context.view_layer.update()
  axis=rig.matrix_world.to_quaternion()
  unit_scale=rig.pose.bones['B-root'].matrix.to_scale().x
  # FBX has an animated 100x root plus a 90-degree object axis conversion.
  # Normalize both once before taking deltas against the centimeter Z-up rest rig.
  seq.append({b.name:Matrix.Translation(axis@b.matrix.translation/unit_scale)@(axis@b.matrix.to_quaternion()).to_matrix().to_4x4() for b in rig.pose.bones})
 samples[clip]=seq;rigs[clip]=rig;source_actions[clip]={'frames':[start,end],'import_fps':fps,'resampled_30fps_frames':count}
 rig.hide_render=True;rig.hide_set(True)
source=rigs['Hold'];sr={b.name:b.matrix_local.copy() for b in source.data.bones}
mp={'pelvis':'B-hips','spine_01':'B-spine','spine_03':'B-chest','neck_01':'B-neck','Head':'B-head','root':'B-root'}
for side,S in [('l','L'),('r','R')]:
 for tn,sn in [('clavicle','shoulder'),('upperarm','upperArm'),('lowerarm','forearm'),('hand','hand'),('thigh','thigh'),('calf','shin'),('foot','foot'),('ball','toe')]:mp[f'{tn}_{side}']=f'B-{sn}.{S}'
 for f,sf in [('index','indexFinger'),('middle','middleFinger'),('ring','ringFinger'),('pinky','pinky'),('thumb','thumb')]:
  for i in range(1,4):mp[f'{f}_{i:02d}_{side}']=f'B-{sf}{i:02d}.{S}'
# Minimal swing aligns the elf A-pose limb direction to the source T-pose;
# preserve elf roll through this change of reference, rather than copying foreign bone axes.
correction={}
for n,sn in mp.items():
 b=tgt.data.bones[n]
 q=rest[n].to_quaternion()
 if n.startswith(('upperarm','lowerarm','hand','index','middle','ring','pinky','thumb')):
  td=(b.tail_local-b.head_local).normalized()
  sb=source.data.bones[sn];sd=(sb.tail_local-sb.head_local).normalized()
  q=td.rotation_difference(sd)@q
 correction[n]=sr[sn].to_quaternion().inverted()@q
# Join original segments at their matching endpoints. Repeat authored Hold cycle twice.
timeline=[];segments=[]
for clip in ['Load','Hold','Hold','Release']:
 start=len(timeline);timeline+=samples[clip][:-1];segments.append({'clip':clip,'start':start,'end':len(timeline)})
timeline.append(samples['Release'][-1])
# Release and Load are separate authored clips, not a seamless full-cycle animation.
# Add a 16-frame review recovery between their endpoint poses; preserve bone lengths.
endpose=timeline[-1];startpose=timeline[0];recovery_start=len(timeline)-1
for i in range(1,17):
 u=i/16;u=u*u*(3-2*u);ps={}
 for b in source.data.bones:
  n=b.name;q=endpose[n].to_quaternion().slerp(startpose[n].to_quaternion(),u)
  if n in ['B-root','B-hips']:head=endpose[n].translation.lerp(startpose[n].translation,u)
  else:head=ps[b.parent.name]@sr[b.parent.name].inverted()@b.head_local
  ps[n]=Matrix.Translation(head)@q.to_matrix().to_4x4()
 timeline.append(ps)
segments.append({'clip':'Recovery - adapted blend','start':recovery_start,'end':len(timeline)-1})
action=bpy.data.actions.new('Elf Kevin Female - Load Hold Release');action.use_fake_user=True
tgt.animation_data_create();tgt.animation_data.action=action
s.render.fps=30;s.render.fps_base=1
prev={};pose_cache=[]
for f,pose in enumerate(timeline):
 s.frame_set(f);desired={}
 for pb in tgt.pose.bones:
  b=pb.bone;n=b.name
  if n=='root':q=pose['B-root'].to_quaternion()@correction[n];head=Vector((0,0,0))
  elif n=='spine_02':
   qa=pose['B-spine'].to_quaternion()@sr['B-spine'].to_quaternion().inverted()
   qb=pose['B-chest'].to_quaternion()@sr['B-chest'].to_quaternion().inverted()
   q=qa.slerp(qb,.5)@rest[n].to_quaternion();head=desired[b.parent.name]@b.parent.matrix_local.inverted()@b.head_local
  elif n in mp:
   sn=mp[n];q=pose[sn].to_quaternion()@correction[n]
   if n=='pelvis':head=b.head_local+(pose[sn].translation-sr[sn].translation)*(.94/96.771)
   else:head=desired[b.parent.name]@b.parent.matrix_local.inverted()@b.head_local
  else:
   desired[n]=desired[b.parent.name]@b.parent.matrix_local.inverted()@b.matrix_local
   pb.matrix_basis=Matrix.Identity(4);continue
  M=Matrix.Translation(head)@q.to_matrix().to_4x4();desired[n]=M
  kwargs={'parent_matrix':desired[b.parent.name],'parent_matrix_local':b.parent.matrix_local} if b.parent else {}
  pb.matrix_basis=b.convert_local_to_pose(M,b.matrix_local,invert=True,**kwargs)
  pb.rotation_mode='QUATERNION';pb.scale=(1,1,1)
  if n!='pelvis':pb.location=(0,0,0)
  if n in prev:pb.rotation_quaternion.make_compatible(prev[n])
  prev[n]=pb.rotation_quaternion.copy()
  for prop in ['location','rotation_quaternion']:pb.keyframe_insert(data_path=prop,frame=f)
 bpy.context.view_layer.update()
 boots=bpy.data.objects['Boat'].evaluated_get(bpy.context.evaluated_depsgraph_get())
 tgt.location.z-=min((boots.matrix_world@v.co).z for v in boots.data.vertices)
 tgt.keyframe_insert(data_path='location',frame=f)
 bpy.context.view_layer.update()
 pose_cache.append({b.name:(tgt.matrix_world@b.matrix).copy() for b in tgt.pose.bones})
for layer in action.layers:
 for strip in layer.strips:
  for bag in strip.channelbags:
   for c in bag.fcurves:
    for k in c.keyframe_points:k.interpolation='LINEAR'
# Preserve source rig and model in a separate inspection scene for direct comparison.
elf_scene=s
source_scene=bpy.data.scenes.new('02 Kevin - original female')
bpy.context.window.scene=source_scene
bpy.ops.import_scene.fbx(filepath=str(SRC/'Models/HumanF_Model.fbx'))
orig=next(o for o in source_scene.objects if o.type=='ARMATURE')
original_meshes=[ob for ob in source_scene.objects if ob.type=='MESH']
orig.name='Kevin original female model'
orig.rotation_euler=(0,0,0);orig.scale=(.01,.01,.01)
for ob in list(source_scene.objects):
 if ob.type=='MESH':
  ob.data.transform(Matrix.Rotation(math.pi/2,4,'X'))
  ob.matrix_parent_inverse=Matrix.Identity(4);ob.matrix_basis=Matrix.Identity(4)
# Bake same 30 fps timeline without retargeting, original bone axes and model.
orig.animation_data_clear();orig.animation_data_create();a=bpy.data.actions.new('Kevin Original Female - Load Hold Release');orig.animation_data.action=a
prev={}
for f,pose in enumerate(timeline):
 source_scene.frame_set(f)
 for pb in orig.pose.bones:
  b=pb.bone
  kwargs={'parent_matrix':pose[b.parent.name],'parent_matrix_local':b.parent.matrix_local} if b.parent else {}
  pb.matrix_basis=b.convert_local_to_pose(pose[pb.name],b.matrix_local,invert=True,**kwargs)
  pb.rotation_mode='QUATERNION'
  if pb.name in prev:pb.rotation_quaternion.make_compatible(prev[pb.name])
  prev[pb.name]=pb.rotation_quaternion.copy()
  for prop in ['location','rotation_quaternion','scale']:pb.keyframe_insert(data_path=prop,frame=f)
for o in elf_scene.objects:
 if o.type in {'LIGHT','CAMERA'}:source_scene.collection.objects.link(o)
source_scene.camera=elf_scene.camera;source_scene.world=elf_scene.world

# Reuse the pack's bow mesh/rig; normalize its FBX bind transforms in this derived file only.
bpy.context.window.scene=elf_scene
before=set(bpy.data.objects)
bpy.ops.import_scene.fbx(filepath=str(SRC/'Models/Props/HumanArcher_Bow.fbx'))
added=set(bpy.data.objects)-before
bow=next(ob for ob in added if ob.type=='ARMATURE');bow.name='Kevin bow - elf grip'
for ob in added:
 if ob.type=='MESH':
  ob.data.transform(Matrix.Rotation(math.pi/2,4,'X'));ob.matrix_parent_inverse=Matrix.Identity(4);ob.matrix_basis=Matrix.Identity(4)
  ob['source_asset']='Kevin Iglesias Human Archer Animations FREE / Bow'
for pb in bow.pose.bones:pb.matrix_basis=Matrix.Identity(4)
bow.animation_data_clear();bow.rotation_mode='QUATERNION'
prevq=None
for f,pc in enumerate(pose_cache):
 elf_scene.frame_set(f)
 left=pc['hand_l']@rest['hand_l'].inverted()@Vector((.575,-.072,1.018))
 right=pc['hand_r']@rest['hand_r'].inverted()@Vector((-.575,-.072,1.018))
 aim=(pc['lowerarm_l'].to_3x3()@Vector((0,1,0))).normalized()
 z=Vector((0,0,1));y=z.cross(aim).normalized();z=aim.cross(y).normalized()
 q=Matrix((aim,y,z)).transposed().to_quaternion()
 if prevq:q.make_compatible(prevq)
 prevq=q.copy();bow.location=left;bow.rotation_quaternion=q;bow.scale=(.0065,)*3
 for prop in ['location','rotation_quaternion','scale']:bow.keyframe_insert(data_path=prop,frame=f)
# Body images remain the user's originals, source mannequin/bow use the author's palette.

# Link palette from the archive, then pack for cross-platform portability.
palette=bpy.data.images.load(str(SRC/'Textures/HumanAnimations_ColorPalette.png'),check_existing=True)
for ob in original_meshes+[ob for ob in added if ob.type=='MESH']:
 if len(ob.data.materials)==0:
  mat=bpy.data.materials.new('Kevin original palette - '+ob.name);ob.data.materials.append(mat)
 for mat in ob.data.materials:
  mat.use_nodes=True
  bsdf=next((n for n in mat.node_tree.nodes if n.type=='BSDF_PRINCIPLED'),None)
  if bsdf:
   tex=mat.node_tree.nodes.new('ShaderNodeTexImage');tex.image=palette;tex.interpolation='Closest'
   mat.node_tree.links.new(tex.outputs['Color'],bsdf.inputs['Base Color'])
for mat in bpy.data.materials:
 if not mat.use_nodes:continue
 for node in mat.node_tree.nodes:
  if node.type=='TEX_IMAGE' and node.image and 'HumanAnimations' in node.image.name:node.image=palette
for sc in [elf_scene,source_scene]:
 sc.frame_start=0;sc.frame_end=len(timeline)-2;sc.render.fps=30;sc.render.fps_base=1
 sc.sync_mode='FRAME_DROP';sc.render.engine='CYCLES';sc.cycles.samples=12;sc.cycles.use_denoising=True
 sc.render.resolution_x=640;sc.render.resolution_y=640;sc.render.resolution_percentage=100
 sc.timeline_markers.clear()
 for seg in segments:sc.timeline_markers.new(seg['clip'],frame=seg['start'])
 sc['status']='Inspection draft; not approved. Original proportions and weights preserved.'
 sc.frame_set(45)
bpy.context.window.scene=elf_scene;s=elf_scene
s.camera.location=(3,-6,2.3);s.camera.rotation_euler=(Vector((0,0,.9))-s.camera.location).to_track_quat('-Z','Y').to_euler();s.camera.data.ortho_scale=2.35
# QA body deformation and bone length invariance across every frame.
baseline={}
for o in meshes:
 v=np.array([tuple(v.co) for v in o.data.vertices]);e=np.array([tuple(e.vertices) for e in o.data.edges]);baseline[o.name]=(e,np.linalg.norm(v[e[:,0]]-v[e[:,1]],axis=1))
metrics={o.name:{'max_edge_extension':0.,'max_edge_ratio_p99':0.} for o in meshes}
max_scale=0.;max_bone_length_error=0.
for f in range(len(timeline)):
 s.frame_set(f);dg=bpy.context.evaluated_depsgraph_get();dg.update()
 for pb in tgt.pose.bones:
  max_scale=max(max_scale,max(abs(x-1) for x in pb.scale));max_bone_length_error=max(max_bone_length_error,abs((pb.tail-pb.head).length-pb.bone.length))
 for o in meshes:
  ev=o.evaluated_get(dg);v=np.array([tuple(v.co) for v in ev.data.vertices]);e,l=baseline[o.name];ll=np.linalg.norm(v[e[:,0]]-v[e[:,1]],axis=1);good=l>1e-5
  m=metrics[o.name];m['max_edge_extension']=max(m['max_edge_extension'],float(np.max(ll-l)));m['max_edge_ratio_p99']=max(m['max_edge_ratio_p99'],float(np.percentile(ll[good]/l[good],99)))
seams={}
for seg in segments[1:]:
 i=seg['start'];seams[str(i)]={n:pose_cache[i-1][n].to_quaternion().rotation_difference(pose_cache[i][n].to_quaternion()).angle for n in ['pelvis','thigh_l','thigh_r','upperarm_l','upperarm_r','hand_r']}
report={'transition_step_radians':seams,'loop_max_bone_rotation_radians':max(min((ang:=pose_cache[0][n].to_quaternion().rotation_difference(pose_cache[-1][n].to_quaternion()).angle),2*math.pi-ang) for n in pose_cache[0]),'source_actions':source_actions,'timeline':segments,'frames':len(timeline),'fps':30,'bone_scale_error':max_scale,'bone_length_error_m':max_bone_length_error,'meshes':metrics,'mapping':mp,'status':'pending visual inspection; licensed source bow included for grip review'}
(OUT/'validation.json').write_text(json.dumps(report,ensure_ascii=False,indent=2)+'\n')
s.frame_set(45)
for screen in bpy.data.screens:
 for area in screen.areas:
  if area.type=='VIEW_3D':
   sp=area.spaces.active;sp.shading.type='MATERIAL';sp.shading.use_scene_lights=False;sp.shading.use_scene_world=False;sp.overlay.show_overlays=False
   sp.region_3d.view_perspective='CAMERA';sp.region_3d.view_camera_zoom=10
missing=[]
for img in bpy.data.images:
 if img.packed_file:continue
 if img.source=='FILE' and Path(bpy.path.abspath(img.filepath)).exists():img.pack()
 elif img.source=='FILE':missing.append({'name':img.name,'path':img.filepath,'users':img.users})
report['missing_image_datablocks']=missing
(OUT/'validation.json').write_text(json.dumps(report,ensure_ascii=False,indent=2)+'\n')
bpy.ops.wm.save_as_mainfile(filepath=str(O/'elf-kevin-archery-review.blend'))
for view,loc in [('front',(3,-6,2.3)),('side',(-5,-2,2.1)),('back',(3,6,2.3))]:
 s.camera.location=loc;s.camera.rotation_euler=(Vector((0,0,.9))-s.camera.location).to_track_quat('-Z','Y').to_euler()
 for f in [0,12,35,110,125]:
  s.frame_set(f);s.render.filepath=str(OUT/f'{view}-{f:03}.png');bpy.ops.render.render(write_still=True)
bpy.context.window.scene=source_scene
source_scene.frame_set(35);source_scene.camera.location=(3,-6,2.3);source_scene.camera.rotation_euler=(Vector((0,0,.9))-source_scene.camera.location).to_track_quat('-Z','Y').to_euler();source_scene.render.filepath=str(OUT/'original-035.png');bpy.ops.render.render(write_still=True)
print('QA_REPORT',json.dumps(report))
