import bpy,json,hashlib,shutil
from pathlib import Path
from mathutils import Vector
O=Path(__file__).resolve().parent
OUT=O.parents[3]/'art-work/2d/characters/elf-silver-armor/kevin-archery'
bpy.ops.wm.open_mainfile(filepath=str(O/'elf-kevin-archery-review.blend'),load_ui=False)
palette=bpy.data.images.load(str(O.parents[3]/'art-library/sources/3d/animations/kevin-human-archer-free/original/Textures/HumanAnimations_ColorPalette.png'),check_existing=True);palette.pack()
for ob in bpy.data.objects:
 if ob.type=='MESH' and ('Human_BowMesh' in ob.name or 'HumanF_BodyMesh' in ob.name):
  if not ob.data.materials:
   mat=bpy.data.materials.new('Kevin original palette - '+ob.name);ob.data.materials.append(mat);mat.use_nodes=True
   bsdf=next(n for n in mat.node_tree.nodes if n.type=='BSDF_PRINCIPLED')
   tex=mat.node_tree.nodes.new('ShaderNodeTexImage');tex.image=palette;tex.interpolation='Closest';mat.node_tree.links.new(tex.outputs['Color'],bsdf.inputs['Base Color'])
s=bpy.data.scenes['01 Elf - Kevin female archery'];bpy.context.window.scene=s
s.camera.location=(-4,-6,2.2);s.camera.rotation_euler=(Vector((0,0,.94))-s.camera.location).to_track_quat('-Z','Y').to_euler();s.camera.data.ortho_scale=2.35
for ob in bpy.context.selected_objects:ob.select_set(False)
rig=bpy.data.objects['Elf Quaternius fitted rig'];rig.hide_set(False);rig.select_set(True);bpy.context.view_layer.objects.active=rig
for screen in bpy.data.screens:
 for area in screen.areas:
  if area.type=='VIEW_3D':
   sp=area.spaces.active;sp.shading.type='MATERIAL';sp.shading.use_scene_lights=False;sp.shading.use_scene_world=False;sp.overlay.show_overlays=False
   sp.region_3d.view_perspective='CAMERA';sp.region_3d.view_camera_zoom=10
s.frame_set(35)
t=bpy.data.texts.get('ANIMATION_REVIEW') or bpy.data.texts.new('ANIMATION_REVIEW');t.clear()
t.write('Kevin 女性射箭重定向检查稿\n01 Elf - Kevin female archery：精灵版本。\n02 Kevin - original female：原作者模型动作对照。\n30 fps，0–144 帧循环。\n0–24 拉弓，25–104 原版 Hold 呼吸循环两次，105–128 释放，129–144 端点姿势混合收势。\n身体网格、权重与原骨长未修改；FBX 坐标轴、根缩放已归一。\n本轮仅角色动作检查：弓为该包自带模型；弓弦形变、箭矢轨迹尚未制作。\n空格播放／暂停。检查稿，等待作者视觉确认。\n')
bpy.ops.wm.save_as_mainfile(filepath=str(O/'elf-kevin-archery-review.blend'))
for f in [0,12,35,105,116,136,144]:
 s.frame_set(f);s.render.filepath=str(OUT/f'final-{f:03}.png');bpy.ops.render.render(write_still=True)
sc=bpy.data.scenes['02 Kevin - original female'];bpy.context.window.scene=sc;sc.frame_set(35);sc.render.filepath=str(OUT/'original-final-035.png');bpy.ops.render.render(write_still=True)
info=json.loads(Path('/tmp/archer-integrity.json').read_text());info['blend_sha256']=hashlib.sha256((O/'elf-kevin-archery-review.blend').read_bytes()).hexdigest();info['status']='final images rendered; native playback pending';(OUT/'integrity.json').write_text(json.dumps(info,ensure_ascii=False,indent=2)+'\n')
