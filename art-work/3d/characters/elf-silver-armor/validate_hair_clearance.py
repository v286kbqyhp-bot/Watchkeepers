import bpy,json
from pathlib import Path
from mathutils import Vector
O=Path(__file__).resolve().parent;P=O.parents[3]/'art-work/2d/characters/elf-silver-armor/wavy-bob'
frames={'02 Staff attack':[0,31,80,158,164,184,202],'01 Walk - shorter landing':[0,10,20,30,39]}
def poses(path):
 bpy.ops.wm.open_mainfile(filepath=str(path),load_ui=False);result={}
 for name,fs in frames.items():
  s=bpy.data.scenes[name];bpy.context.window.scene=s;r=next(o for o in s.objects if o.type=='ARMATURE' and o.name.startswith('Elf Quaternius fitted rig'))
  for f in fs:
   s.frame_set(f);bpy.context.view_layer.update();result[(name,f)]={b.name:[v for row in b.matrix for v in row] for b in r.pose.bones}
 return result
old=poses(O/'elf-motion-review-front-staff.blend');new=poses(O/'elf-wavy-bob-review.blend');err=max(abs(x-y) for k in old for b in old[k] for x,y in zip(old[k][b],new[k][b]));assert err<1e-7,err
missing=[]
for s in bpy.data.scenes:
 for o in s.objects:
  if o.type=='MESH' and o.name.startswith('DarkNik Wavy'):
   for m in o.data.materials:
    for n in m.node_tree.nodes:
     if n.type=='TEX_IMAGE' and n.image:
      n.image.reload()
      if len(n.image.pixels)==0:missing.append(n.image.name)
assert not missing,missing
(P/'motion-validation.json').write_text(json.dumps({'body_pose_sample_max_error':err,'missing_hair_images':missing,'sample_frames':frames,'scope':'Existing body actions unchanged; visual hair clearance still reviewed from renders and Blender.'},indent=2)+'\n')
s=bpy.data.scenes['02 Staff attack'];bpy.context.window.scene=s;s.render.resolution_x=512;s.render.resolution_y=512;s.cycles.samples=12
s.camera.location=(2,-4,1.9);t=Vector((0,-.01,1.45));s.camera.rotation_euler=(t-s.camera.location).to_track_quat('-Z','Y').to_euler();s.camera.data.ortho_scale=.78
for f in [31,158,184]:
 s.frame_set(f);s.render.filepath=str(P/f'cast-{f:03d}.png');bpy.ops.render.render(write_still=True)
print('HAIR_MOTION_VALIDATED',err)

# Rear and elevated rear checks at walking and spell extrema.
for name, fs in [('01 Walk - shorter landing',[0,10,20,30]),('02 Staff attack',[31,158,184])]:
 s=bpy.data.scenes[name];bpy.context.window.scene=s;s.render.resolution_x=512;s.render.resolution_y=512;s.cycles.samples=12
 s.camera.location=(1.5,4,2.5);t=Vector((0,0,1.48));s.camera.rotation_euler=(t-s.camera.location).to_track_quat('-Z','Y').to_euler();s.camera.data.ortho_scale=.65
 for f in fs:
  s.frame_set(f);s.render.filepath=str(P/('rear-'+name[:2]+f'-{f:03d}.png'));bpy.ops.render.render(write_still=True)
