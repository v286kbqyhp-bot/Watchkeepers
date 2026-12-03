"""Review-only assembly, retained KayKit motion, and existing authored staff animation."""
import bpy, math, json
from pathlib import Path
from mathutils import Vector, Matrix
R=Path(__file__).resolve().parents[4];O=Path(__file__).resolve().parent
bpy.ops.wm.open_mainfile(filepath=str(O/'attack-retarget.blend'),load_ui=False)
scene=bpy.context.scene;source=bpy.data.objects['KayKit_SourceRig'];target=bpy.data.objects['Elf_Silver_Rig']
old=set(scene.objects)
p=R/'art-library/sources/3d/animations/kaykit-character-animations-1.1/original/Animations/gltf/Rig_Medium/Rig_Medium_General.glb'
bpy.ops.import_scene.gltf(filepath=str(p))
idle=bpy.data.actions['Idle_A'];idle.use_fake_user=True
for obj in set(scene.objects)-old:bpy.data.objects.remove(obj,do_unlink=True)
shoot=bpy.data.actions['Ranged_Magic_Shoot'];shoot.use_fake_user=True

def sample(action,f):
 source.animation_data.action=action;source.animation_data.action_slot=action.slots[0]
 scene.frame_set(int(f),subframe=f-int(f));bpy.context.view_layer.update()
 return {b.name:b.matrix_basis.copy() for b in source.pose.bones}
rest=sample(idle,0)
poses=[];timing=[]
for f in range(24):
 if f<4:pose=rest;sf=0;blend=0
 else:
  sf=0 if f<8 else (f-8)/7*6 if f<=15 else 6+(f-15)/8*16.4
  blend=min(1,(f-3)/5) if f<8 else 1 if f<19 else max(0,(23-f)/4)
  raw=sample(shoot,sf);pose={n:rest[n].lerp(raw[n],blend) for n in rest}
 poses.append(pose);timing.append({'frame':f,'source_frame':round(sf,3),'source_weight':blend})
source.animation_data.action=None
for f,pose in enumerate(poses):
 scene.frame_set(f)
 for pb in source.pose.bones:
  pb.rotation_mode='QUATERNION';pb.matrix_basis=pose[pb.name]
  pb.keyframe_insert(data_path='rotation_quaternion',frame=f);pb.keyframe_insert(data_path='location',frame=f);pb.keyframe_insert(data_path='scale',frame=f)
source.animation_data.action.name='Review_Idle_to_KayKit_MagicShoot'
# Keep boots grounded during this stationary cast. IK is technical retargeting, not a new body motion source.
for side,sgn in [('l',1),('r',-1)]:
 ankle=bpy.data.objects.new('Planted ankle '+side,None);scene.collection.objects.link(ankle);ankle.location=(sgn*.145,.025,.12);ankle.empty_display_size=.04
 lower=target.pose.bones['lowerleg.'+side];ik=lower.constraints.new('IK');ik.target=ankle;ik.chain_count=2;ik.use_stretch=False
 for name in ['foot.'+side,'toes.'+side]:
  pb=target.pose.bones[name]
  for c in list(pb.constraints):pb.constraints.remove(c)
  # World orientation stays at source mesh rest orientation so soles remain level.
  control=bpy.data.objects.new('Planted rotation '+name,None);scene.collection.objects.link(control)
  control.rotation_mode='QUATERNION';control.rotation_quaternion=target.data.bones[name].matrix_local.to_quaternion()
  c=pb.constraints.new('COPY_ROTATION');c.target=control;c.owner_space='WORLD';c.target_space='WORLD'
# Append exact meshes and parent animation from the existing editable staff file.
names=['StaffRig','GemRig','01 | Solid continuous wood shaft','05 | FLOATING CUT GEM','W083 A | Complete root cradle','W083 B | Complete root cradle','W088 | Natural root transition']
with bpy.data.libraries.load(str(R/'art-work/3d/weapons/root-crystal-staff/staff_anim.blend'),link=False) as (src,dst):dst.objects=names
for obj in dst.objects:
 if obj:scene.collection.objects.link(obj)
mount=bpy.data.objects.new('Floating weapon placement',None);scene.collection.objects.link(mount)
mount.location=(.59,-.12,.18);mount.rotation_euler.z=-math.pi/2;mount.scale=(.68,)*3
staff=bpy.data.objects['StaffRig'];staff.parent=mount;staff.matrix_parent_inverse=Matrix.Identity(4)
scene.frame_start=0;scene.frame_end=23;scene.render.fps=14
scene.frame_set(0)
cam=scene.camera;cam.location=(3.2,-5.5,2.8);center=Vector((.2,0,.88));cam.rotation_euler=(center-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.ortho_scale=2.25
scene.render.resolution_x=800;scene.render.resolution_y=800;scene.cycles.samples=20
scene['review_status']='First character + attack draft; no Godot integration; author visual review pending.'
scene['motion_sources']='KayKit Idle_A + Ranged_Magic_Shoot, retimed to existing root-crystal-staff 24-frame attack.'
scene['known_material_gaps']='Original armor omits Bag_Roughness.png and Cloth_Opacity.png. Imported scalar defaults used only in review.'
bpy.ops.wm.save_as_mainfile(filepath=str(O/'elf-silver-attack.blend'));bpy.ops.file.make_paths_relative();bpy.ops.wm.save_as_mainfile(filepath=str(O/'elf-silver-attack.blend'))
(O/'attack-timing.json').write_text(json.dumps({'fps':14,'frame_start':0,'frame_end':23,'body':timing,'weapon_source':'art-work/3d/weapons/root-crystal-staff/staff_anim.blend','release_frames':[14,15,16],'damage_event_integrated':False},ensure_ascii=False,indent=2)+'\n')
for f in [0,15]:
 scene.frame_set(f);scene.render.filepath=str(O/f'combined-{f:02d}.png');bpy.ops.render.render(write_still=True)
