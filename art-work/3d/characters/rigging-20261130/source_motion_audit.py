import bpy,json
from pathlib import Path
from mathutils import Vector
from bpy_extras.object_utils import world_to_camera_view
R=Path(__file__).resolve().parents[4];O=R/'art-work/2d/characters/rig-review-20261130/source-comparison';O.mkdir(parents=True,exist_ok=True)
bpy.ops.wm.open_mainfile(filepath=str(R/'art-work/3d/characters/rafa-durand-goblin/defeat-review.blend'),load_ui=False)
s=bpy.context.scene;s.render.resolution_x=640;s.render.resolution_y=640;s.render.resolution_percentage=100;s.cycles.samples=6
rig=bpy.data.objects['rafa-durand-goblin fitted rig'];joints={}
for view,loc in {'front':(0,-6,1.1),'left':(-6,0,1.1)}.items():
 s.camera.location=loc;s.camera.rotation_euler=(Vector((0,0,1))-s.camera.location).to_track_quat('-Z','Y').to_euler();s.camera.data.ortho_scale=2.15;s.frame_set(0)
 s.render.filepath=str(O/f'goblin-rest-{view}.png');bpy.ops.render.render(write_still=True)
 joints[view]=[]
 for b in rig.pose.bones:
  if b.name.startswith(('upperarm','lowerarm','thigh','calf','spine_','neck_','Head')):
   points=[]
   for p in [b.head,b.tail]:
    v=world_to_camera_view(s,s.camera,rig.matrix_world@p);points.append([v.x*640,(1-v.y)*640])
   joints[view].append({'name':b.name,'points':points})
(O/'joint-projections.json').write_text(json.dumps(joints))
for ob in list(bpy.data.objects):
 if ob.type not in ['CAMERA','LIGHT']:bpy.data.objects.remove(ob,do_unlink=True)
bpy.ops.import_scene.gltf(filepath=str(R/'art-library/sources/3d/animations/quaternius-ual1-standard/original/Unreal-Godot/UAL1_Standard.glb'))
rig=next(o for o in s.objects if o.type=='ARMATURE');rig.animation_data_create()
for t in list(rig.animation_data.nla_tracks):rig.animation_data.nla_tracks.remove(t)
a=bpy.data.actions.get('Death01.001') or bpy.data.actions['Death01'];rig.animation_data.action=a;rig.animation_data.action_slot=a.slots[0]
for view,loc in {'front':(0,-6,1.1),'left':(-6,0,1.1),'front45':(-4,-4,2)}.items():
 s.camera.location=loc;s.camera.rotation_euler=(Vector((0,0,.8))-s.camera.location).to_track_quat('-Z','Y').to_euler();s.camera.data.ortho_scale=2.65
 for f in [0,18,36,72]:
  s.frame_set(f);s.render.filepath=str(O/f'source-{view}-{f:03}.png');bpy.ops.render.render(write_still=True)
print('SOURCE AUDIT COMPLETE',flush=True)
