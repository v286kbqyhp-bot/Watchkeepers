"""Reproducible assembly of approved source parts; never modifies source assets."""
import bpy, math, json
from pathlib import Path
from mathutils import Vector, Matrix
ROOT=Path(__file__).resolve().parents[4]
OUT=Path(__file__).resolve().parent
bpy.ops.wm.read_factory_settings(use_empty=True)
armor_dir=ROOT/'art-library/sources/3d/clothing/kaan-female-fantasy-armor-2/original'
head_dir=ROOT/'art-library/sources/3d/characters/scol3d-female-elf-head/original'
bpy.ops.import_scene.fbx(filepath=str(armor_dir/'source/Fchest.fbx'))
armor=list(bpy.context.selected_objects)
bpy.ops.import_scene.fbx(filepath=str(head_dir/'source/Export_Head.fbx'))
head=list(bpy.context.selected_objects)
# Bake source object transforms first, preserving all existing mesh detail and UVs.
for o in armor+head:
 o.data.transform(o.matrix_world);o.matrix_world=Matrix.Identity(4)
 if o in armor:o.data.transform(Matrix.Scale(2,4))
 else:o.data.transform(Matrix.Translation((0,0,1.552))@Matrix.Scale(1.1,4))
 o['source_asset']='kaan-female-fantasy-armor-2' if o in armor else 'scol3d-female-elf-head'
fixes=[]
for img in list(bpy.data.images):
 name=Path(img.filepath.replace('\\','/')).name
 name='Eyes.jpg' if name=='Eyes.png' else name
 matches=[d/'textures'/name for d in (armor_dir,head_dir) if (d/'textures'/name).is_file()]
 if matches:
  img.filepath=str(matches[0]);img.reload()
  fixes.append({'image':img.name,'source':str(matches[0].relative_to(ROOT))})
# Original normal maps explicitly say DirectX: flip green for Blender's OpenGL tangent convention.
for mat in bpy.data.materials:
 if not mat.use_nodes:continue
 nt=mat.node_tree
 for node in list(nt.nodes):
  if node.type=='TEX_IMAGE' and node.image:
   if 'Normal_DirectX' in node.image.name:
    node.image.colorspace_settings.name='Non-Color'
    targets=[l.to_socket for l in list(node.outputs['Color'].links)]
    sep=nt.nodes.new('ShaderNodeSeparateColor');comb=nt.nodes.new('ShaderNodeCombineColor');inv=nt.nodes.new('ShaderNodeMath');inv.operation='SUBTRACT';inv.inputs[0].default_value=1
    nt.links.new(node.outputs['Color'],sep.inputs[0]);nt.links.new(sep.outputs[0],comb.inputs[0]);nt.links.new(sep.outputs[2],comb.inputs[2]);nt.links.new(sep.outputs[1],inv.inputs[1]);nt.links.new(inv.outputs[0],comb.inputs[1])
    for socket in targets:nt.links.new(comb.outputs[0],socket)
   if not node.image.has_data:
    # Source package omits Cloth_Opacity; keep geometry opaque for diagnostic preview, record this gap.
    if 'Opacity' in node.image.name:
     for l in list(node.outputs['Color'].links):nt.links.remove(l)
     fixes.append({'missing':node.image.name,'preview_only':'opaque; no geometry removed; requires review'})
# Original eyebrow texture was present but not wired by FBX importer.
mat=bpy.data.materials['EyeBrowLashses'];nt=mat.node_tree;bsdf=nt.nodes.get('Principled BSDF')
tex=nt.nodes.new('ShaderNodeTexImage');tex.image=bpy.data.images.load(str(head_dir/'textures/EyeBrow.png'))
nt.links.new(tex.outputs['Color'],bsdf.inputs['Base Color']);nt.links.new(tex.outputs['Alpha'],bsdf.inputs['Alpha'])
# Original UV layers retained. FBX's active render layer is used until visually checked.
for o in head:
 print('UV',o.name,[(u.name,u.active_render) for u in o.data.uv_layers])
scene=bpy.context.scene;scene.render.engine='CYCLES';scene.cycles.samples=24
scene.render.resolution_x=640;scene.render.resolution_y=800;scene.render.resolution_percentage=100
scene.render.image_settings.file_format='PNG';scene.render.film_transparent=False
scene.world=bpy.data.worlds.new('Review World');scene.world.use_nodes=True
bg=scene.world.node_tree.nodes.get('Background');bg.inputs[0].default_value=(.12,.12,.12,1);bg.inputs[1].default_value=.6
scene.view_settings.view_transform='AgX'
def aim(o,target):o.rotation_euler=(Vector(target)-o.location).to_track_quat('-Z','Y').to_euler()
for name,loc,power,size in [('Key',(-3,-4,5),450,4),('Fill',(3,-1,3),220,3),('Rim',(1,3,4),400,3)]:
 d=bpy.data.lights.new(name,'AREA');d.energy=power;d.shape='DISK';d.size=size;o=bpy.data.objects.new(name,d);scene.collection.objects.link(o);o.location=loc;aim(o,(0,0,.9))
d=bpy.data.cameras.new('Review Camera');d.type='ORTHO';d.ortho_scale=1.95
cam=bpy.data.objects.new('Review Camera',d);scene.collection.objects.link(cam);cam.location=(2,-5,2.2);aim(cam,(0,0,.85));scene.camera=cam
# Store relative source paths instead of duplicating hundreds of MB of textures.
bpy.ops.wm.save_as_mainfile(filepath=str(OUT/'assembly.blend'))
bpy.ops.file.make_paths_relative();bpy.ops.wm.save_as_mainfile(filepath=str(OUT/'assembly.blend'))
(OUT/'assembly-notes.json').write_text(json.dumps({'head_scale':1.1,'head_translation':[0,0,1.552],'armor_scale':2,'material_repairs':fixes,'status':'assembly_review_unrigged'},indent=2,ensure_ascii=False)+'\n')
scene.render.filepath=str(OUT/'assembly-front.png');bpy.ops.render.render(write_still=True)
