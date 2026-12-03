"""Unmodified library motion beside fitted target, independent of weapon/IK/time warping."""
import bpy,json,math
from pathlib import Path
from mathutils import Vector
R=Path(__file__).resolve().parents[4];O=Path(__file__).resolve().parent
P=R/'art-work/2d/characters/elf-silver-armor/motion-audit';P.mkdir(parents=True,exist_ok=True)
bpy.ops.wm.open_mainfile(filepath=str(O/'attack-retarget.blend'),load_ui=False)
scene=bpy.context.scene;target=bpy.data.objects['Elf_Silver_Rig'];source=bpy.data.objects['KayKit_SourceRig'];target.location.x=.8
old=set(scene.objects)
bpy.ops.import_scene.gltf(filepath=str(R/'art-library/sources/3d/animations/kaykit-character-animations-1.1/original/Animations/gltf/Rig_Medium/Rig_Medium_CombatRanged.glb'))
new=set(scene.objects)-old;reference=next(o for o in new if o.type=='ARMATURE');reference.name='Original_Source_Reference';reference.location.x=-.8
for obj in new:
 if obj.type=='MESH' and not obj.parent:obj.location.x-=.8
for rig in [source,reference]:
 for t in list(rig.animation_data.nla_tracks):rig.animation_data.nla_tracks.remove(t)
 rig.animation_data.action=bpy.data.actions['Ranged_Magic_Shoot'];rig.animation_data.action_slot=rig.animation_data.action.slots[0]
 rig.hide_set(False)
source.hide_render=True;source.hide_set(False)
cam=scene.camera;cam.location=(3,-7,3);cam.rotation_euler=(Vector((0,0,.8))-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.ortho_scale=3.6
scene.render.resolution_x=1200;scene.render.resolution_y=720;scene.cycles.samples=16
scene.frame_start=0;scene.frame_end=23;scene.render.fps=24
report=[]
for f in [0,3,6,12,18,22]:
 scene.frame_set(f)
 report.append({'frame':f,'source':{n:{'head':list(source.pose.bones[n].head),'tail':list(source.pose.bones[n].tail)} for n in ['upperarm.r','lowerarm.r','hand.r','hips','chest']},'target':{n:{'head':list(target.pose.bones[n].head),'tail':list(target.pose.bones[n].tail)} for n in ['upperarm.r','lowerarm.r','hand.r','hips','chest']}})
 scene.render.filepath=str(P/f'compare-{f:02d}.png');bpy.ops.render.render(write_still=True)
(O/'comparison-bone-positions.json').write_text(json.dumps(report,indent=2))
bpy.ops.wm.save_as_mainfile(filepath=str(O/'motion-comparison.blend'))
