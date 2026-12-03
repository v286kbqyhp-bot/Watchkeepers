import bpy,json
from pathlib import Path
from mathutils import Vector
O=Path(__file__).resolve().parent
bpy.ops.wm.open_mainfile(filepath=str(O/'source-import.blend'))
s=bpy.context.scene;r=bpy.data.objects['Root'];r.animation_data.action=bpy.data.actions['Root|Fly'];r.animation_data.action_slot=r.animation_data.action.slots[0]
for t in r.animation_data.nla_tracks:t.mute=True
s.frame_set(1);bpy.context.view_layer.update()
print('FPS',s.render.fps,'root',list(r.location),list(r.rotation_euler))
for n in ['DEF-Spine','DEF-neck','DEF-neck.003','DEF-neck.004','DEF-Bone','DEF-Bone.002','DEF-Teeth_Top','DEF-Teeth_Bottom']:
 b=r.pose.bones[n];print(n,'head',list(b.head),'tail',list(b.tail),'basis',list(b.rotation_quaternion),'scale',list(b.scale),'localaxes', [list(b.matrix.to_3x3().col[i]) for i in range(3)])
pts=[o.matrix_world@Vector(c) for o in s.objects if o.type=='MESH' for c in o.bound_box];lo=Vector([min(v[k] for v in pts) for k in range(3)]);hi=Vector([max(v[k] for v in pts) for k in range(3)]);center=(lo+hi)/2
print('bounds',list(lo),list(hi),'center',list(center))
cam=bpy.data.objects.new('QA Camera',bpy.data.cameras.new('QA'));s.collection.objects.link(cam);s.camera=cam;cam.data.type='ORTHO';cam.data.ortho_scale=28
s.render.engine='BLENDER_WORKBENCH';s.display.shading.light='STUDIO';s.display.shading.color_type='TEXTURE';s.display.shading.show_shadows=False;s.display.shading.show_cavity=False;s.display.shading.background_type='WORLD';s.world=bpy.data.worlds.new('QA World');s.world.color=(.12,.12,.12);s.render.resolution_x=1000;s.render.resolution_y=850;s.render.resolution_percentage=100
for name,pos in [('side',(40,0,10)),('front',(0,-40,10)),('oblique',(30,-35,18))]:
 cam.location=center+Vector(pos);cam.rotation_euler=(center-cam.location).to_track_quat('-Z','Y').to_euler();s.render.filepath=str(O/f'source-{name}.png');bpy.ops.render.render(write_still=True)
