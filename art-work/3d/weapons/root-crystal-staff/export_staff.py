import bpy,json,struct,hashlib
from pathlib import Path
BASE=Path(__file__).parent
bpy.ops.wm.open_mainfile(filepath=str(BASE/'user-adjusted.blend'))
s=bpy.context.scene
meshes=[o for o in s.objects if o.type=='MESH']
transforms={o.name:[list(row) for row in o.matrix_world] for o in meshes}
gem=next(o for o in meshes if 'GEM' in o.name)
mat=bpy.data.materials.new('Gem | polished violet transmission and emission');mat.use_nodes=True
p=mat.node_tree.nodes.get('Principled BSDF')
p.inputs['Base Color'].default_value=(0.16,0.035,0.52,1)
p.inputs['Metallic'].default_value=0.0
p.inputs['Roughness'].default_value=0.12
p.inputs['IOR'].default_value=1.5
p.inputs['Transmission Weight'].default_value=0.65
p.inputs['Coat Weight'].default_value=0.45
p.inputs['Emission Color'].default_value=(0.12,0.035,0.48,1)
p.inputs['Emission Strength'].default_value=1.3
mat.diffuse_color=(0.3,0.12,0.7,1)
gem.data.materials.clear();gem.data.materials.append(mat)
for o in meshes:o.animation_data_clear()
bpy.ops.object.select_all(action='DESELECT')
for o in meshes:o.select_set(True)
bpy.context.view_layer.objects.active=gem
bpy.ops.file.pack_all()
bpy.ops.wm.save_as_mainfile(filepath=str(BASE/'staff.blend'))
out=BASE/'staff.glb'
bpy.ops.export_scene.gltf(filepath=str(out),export_format='GLB',use_selection=True,export_animations=False,export_cameras=False,export_lights=False)
blob=out.read_bytes();length,kind=struct.unpack_from('<II',blob,12);data=json.loads(blob[20:20+length])
assert all('uri' not in i for i in data.get('images',[]))
assert not data.get('animations') and not data.get('cameras')
assert transforms=={o.name:[list(row) for row in o.matrix_world] for o in meshes}
gemmat=next(m for m in data['materials'] if m['name']==mat.name)
assert gemmat['extensions']['KHR_materials_transmission']['transmissionFactor']>0
assert any(gemmat['emissiveFactor'])
report={'bytes':len(blob),'sha256':hashlib.sha256(blob).hexdigest(),'meshes':len(data['meshes']),'materials':len(data['materials']),'embedded_images':len(data.get('images',[])),'extensions':data.get('extensionsUsed',[]),'user_transforms_preserved':True,'gem_material':gemmat}
(BASE/'export-validation.json').write_text(json.dumps(report,indent=2))
(BASE/'user-transforms.json').write_text(json.dumps(transforms,indent=2))
s.camera=bpy.data.objects['Crown detail'];s.render.resolution_x=900;s.render.resolution_y=900;s.render.filepath=str(BASE/'staff-detail.png')
bpy.ops.render.render(write_still=True)
# Reimport the GLB to confirm that the exported standalone file opens.
bpy.ops.wm.read_factory_settings(use_empty=True);bpy.ops.import_scene.gltf(filepath=str(out))
assert len([o for o in bpy.context.scene.objects if o.type=='MESH'])==len(meshes)
print('EXPORT VERIFIED',report)
