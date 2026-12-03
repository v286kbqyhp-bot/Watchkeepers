import bpy,json
from pathlib import Path
from mathutils import Vector
R=Path(__file__).resolve().parents[4];W=R/'art-work/3d/characters/rafa-durand-goblin';O=R/'art-work/2d/characters/rafa-durand-goblin/heat-audit';O.mkdir(parents=True,exist_ok=True)
bpy.ops.wm.open_mainfile(filepath=str(W/'body-heat-trial.blend'),load_ui=False)
with bpy.data.libraries.load(str(W/'defeat-review.blend'),link=False) as (a,b):b.actions=[n for n in a.actions if n=='rafa-durand-goblin Defeat - Quaternius Death01']
rig=bpy.data.objects['rafa-durand-goblin fitted rig'];rig.animation_data_create();rig.animation_data.action=b.actions[0];rig.animation_data.action_slot=b.actions[0].slots[0]
for pb in rig.pose.bones:pb.rotation_mode='QUATERNION'
s=bpy.context.scene;s.frame_start=0;s.frame_end=90;s.frame_set(0);s['status']='Body-only heat binding trial; not accepted';bpy.ops.wm.save_as_mainfile(filepath=str(W/'defeat-heat-trial.blend'),compress=True)
s.render.resolution_x=480;s.render.resolution_y=480;s.render.resolution_percentage=100;s.cycles.samples=6
for view,loc in {'front':(0,-6,1.1),'back':(0,6,1.1),'left':(-6,0,1.1),'right':(6,0,1.1),'front45':(-4,-4,2),'back45':(4,4,2)}.items():
 s.camera.location=loc;s.camera.rotation_euler=(Vector((0,0,.8))-s.camera.location).to_track_quat('-Z','Y').to_euler();s.camera.data.ortho_scale=2.65
 for f in [0,18,36,72]:
  s.frame_set(f);s.render.filepath=str(O/f'{view}-{f:03}.png');bpy.ops.render.render(write_still=True)
print('HEAT AUDIT COMPLETE',flush=True)
