"""Reuse Quaternius Death01 as a defeat draft; keep it separate from game logic."""
import bpy,json,math,hashlib
import numpy as np
from pathlib import Path
from mathutils import Matrix,Vector
R=Path(__file__).resolve().parents[4]
for name in ['rafa-durand-goblin']:
 W=R/'art-work/3d/characters'/name;OUT=R/'art-work/2d/characters'/name/'swing-audit';OUT.mkdir(parents=True,exist_ok=True)
 file=W/('elf-hit-review.blend' if name=='elf-silver-armor' else 'body-heat-trial.blend')
 bpy.ops.wm.open_mainfile(filepath=str(file),load_ui=False);s=bpy.context.scene
 rig=bpy.data.objects['Elf Quaternius fitted rig' if name=='elf-silver-armor' else name+' fitted rig'];src=bpy.data.objects['Quaternius original motion' if name=='elf-silver-armor' else name+' source rig']
 meshes=[o for o in s.objects if o.type=='MESH' and not o.hide_render and o.get('source_asset')]
 # Missing optional FBX map is not replaced by an unrelated map. Preserve supplied scalar default.
 missing=[]
 for ob in meshes:
  for mat in ob.data.materials:
   if not mat.node_tree:continue
   for node in mat.node_tree.nodes:
    if node.type=='TEX_IMAGE' and node.image and not node.image.packed_file and node.image.filepath and not Path(bpy.path.abspath(node.image.filepath)).is_file():
     missing.append(node.image.filepath)
     for output in node.outputs:
      for link in list(output.links):mat.node_tree.links.remove(link)
 src.hide_set(False);src.animation_data_create()
 for t in list(src.animation_data.nla_tracks):src.animation_data.nla_tracks.remove(t)
 original=bpy.data.actions['Death01'];src.animation_data.action=original;src.animation_data.action_slot=original.slots[0]
 sr={b.name:b.matrix_local.copy() for b in src.data.bones};rest={b.name:b.matrix_local.copy() for b in rig.data.bones}
 samples=[]
 for f in range(73):
  s.frame_set(f);bpy.context.view_layer.update();samples.append({b.name:b.matrix.copy() for b in src.pose.bones})
 rig.animation_data_clear();rig.animation_data_create();a=bpy.data.actions.new(name+' Defeat - Quaternius Death01');a.use_fake_user=True;rig.animation_data.action=a
 scale=rig.data.bones['pelvis'].head_local.z/src.data.bones['pelvis'].head_local.z
 armnames={n for n in sr if n.startswith(('upperarm','lowerarm','hand','index','middle','ring','pinky','thumb'))}
 prev={};maxlen=0.;maxscale=0.;frames=[]
 for f,pose in enumerate(samples):
  s.frame_set(f);rig.location=(0,0,0);world={}
  for pb in rig.pose.bones:
   b=pb.bone;n=b.name
   if n not in pose:
    world[n]=world[b.parent.name]@b.parent.matrix_local.inverted()@b.matrix_local;pb.matrix_basis=Matrix.Identity(4);continue
   q=rest[n].to_3x3().col[1].rotation_difference(pose[n].to_3x3().col[1]) @ rest[n].to_quaternion() if n not in ['root','pelvis'] else pose[n].to_quaternion()
   if name=='sylveraeth' and n not in ['root','pelvis']:
    # Floating sculpt: retain source fall but reduce limb articulation to preserve cloak silhouette.
    pn=b.parent.name
    fullparent=pose[pn].to_quaternion()@samples[0][pn].to_quaternion().inverted()@rest[pn].to_quaternion()
    localrest=rest[pn].to_quaternion().inverted()@rest[n].to_quaternion()
    localdelta=localrest.inverted()@fullparent.inverted()@q
    from mathutils import Quaternion
    delta=Quaternion().slerp(localdelta,.10)
    q=world[pn].to_quaternion()@localrest@delta
   if n=='root':head=(pose[n].translation-samples[0][n].translation)*scale
   elif n=='pelvis':head=b.head_local+(pose[n].translation-samples[0][n].translation)*scale
   else:head=world[b.parent.name]@b.parent.matrix_local.inverted()@b.head_local
   M=Matrix.Translation(head)@q.to_matrix().to_4x4();world[n]=M
   kw={'parent_matrix':world[b.parent.name],'parent_matrix_local':b.parent.matrix_local} if b.parent else {}
   pb.matrix_basis=b.convert_local_to_pose(M,b.matrix_local,invert=True,**kw);pb.rotation_mode='QUATERNION';pb.scale=(1,1,1)
   if n not in ['root','pelvis']:pb.location=(0,0,0)
   if n in prev:pb.rotation_quaternion.make_compatible(prev[n])
   prev[n]=pb.rotation_quaternion.copy()
   for prop in ['location','rotation_quaternion']:pb.keyframe_insert(data_path=prop,frame=f)
  bpy.context.view_layer.update();dg=bpy.context.evaluated_depsgraph_get();dg.update()
  lows=[]
  for ob in meshes:
   ev=ob.evaluated_get(dg);vs=np.empty(len(ev.data.vertices)*3,dtype=np.float32);ev.data.vertices.foreach_get('co',vs);vs=vs.reshape(-1,3);m=ev.matrix_world
   lows.append(float(np.min(vs@np.array(m[2][:3])+m[2][3])))
  low=min(lows)
  rig.location.z=max(0,-low);rig.keyframe_insert(data_path='location',frame=f)
  for pb in rig.pose.bones:
   maxlen=max(maxlen,abs((pb.tail-pb.head).length-pb.bone.length));maxscale=max(maxscale,max(abs(v-1) for v in pb.scale))
  frames.append({'frame':f,'floor_correction_m':rig.location.z})
 for layer in a.layers:
  for strip in layer.strips:
   for bag in strip.channelbags:
    for c in bag.fcurves:
     for k in c.keyframe_points:k.interpolation='LINEAR'
 src.hide_set(True);s.frame_start=0;s.frame_end=90;s.render.fps=30;s.render.fps_base=1;s.frame_set(0)
 s.timeline_markers.clear();s.timeline_markers.new('Original defeat starts',frame=0);s.timeline_markers.new('Stay down - no automatic resurrection',frame=72)
 s.camera.location=(3,-6,3.0);s.camera.rotation_euler=(Vector((0,0,.7))-s.camera.location).to_track_quat('-Z','Y').to_euler();s.camera.data.ortho_scale=2.7
 s['status']='Defeat review draft; Quaternius Death01 retarget; not game death logic.'
 bpy.ops.wm.save_as_mainfile(filepath=str(W/'defeat-swing-trial.blend'),compress=True)
 (W/'defeat-swing-trial.json').write_text(json.dumps({'source':'Quaternius UAL1 Death01, CC0','source_frames':[0,72],'fps':30,'review_frames':[0,90],'bone_length_error_m':maxlen,'bone_scale_error':maxscale,'ground_correction':frames,'missing_original_optional_maps':missing,'cloth_state':'bound garment, no defeat cloth bake yet','retarget_basis':'source segment directions with minimal swing from fitted rest; source axial twist not transferred; body-only heat trial','druid_limb_amplitude':0.10 if name=='sylveraeth' else 1.0,'status':'pending visual inspection'},ensure_ascii=False,indent=2)+'\n')
 for f in [0,18,36,54,72]:
  s.frame_set(f);s.render.filepath=str(OUT/f'defeat-{f:03}.png');bpy.ops.render.render(write_still=True)
 print('DEFEAT',name,'bone_length_error',maxlen,flush=True)
