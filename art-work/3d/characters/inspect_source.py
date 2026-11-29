"""Read imported asset structure without modifying or saving the original file."""
import bpy
import json
import sys
from pathlib import Path

source, report = map(Path, sys.argv[sys.argv.index('--') + 1:])
bpy.ops.wm.read_factory_settings(use_empty=True)
if source.suffix.lower() == '.fbx':
    bpy.ops.import_scene.fbx(filepath=str(source))
elif source.suffix.lower() in {'.glb', '.gltf'}:
    bpy.ops.import_scene.gltf(filepath=str(source))
else:
    raise ValueError(source.suffix)
result = {'blender': bpy.app.version_string, 'source': source.name, 'objects': [],
          'actions': [a.name for a in bpy.data.actions], 'images': []}
for obj in bpy.data.objects:
    item = {'name': obj.name, 'type': obj.type,
            'parent': obj.parent.name if obj.parent else None,
            'dimensions': list(obj.dimensions),
            'modifiers': [{'name': m.name, 'type': m.type} for m in obj.modifiers]}
    if obj.type == 'ARMATURE':
        item['bones'] = len(obj.data.bones)
    if obj.type == 'MESH':
        obj.data.calc_loop_triangles()
        item.update(vertices=len(obj.data.vertices), polygons=len(obj.data.polygons),
                    triangles=len(obj.data.loop_triangles),
                    uv_layers=[u.name for u in obj.data.uv_layers],
                    vertex_groups=[v.name for v in obj.vertex_groups],
                    materials=[m.name if m else None for m in obj.data.materials],
                    shape_keys=[k.name for k in obj.data.shape_keys.key_blocks] if obj.data.shape_keys else [])
    result['objects'].append(item)
for img in bpy.data.images:
    result['images'].append({'name': img.name, 'size': list(img.size),
                             'packed': bool(img.packed_file),
                             'file': Path(img.filepath).name,
                             'external_exists': Path(bpy.path.abspath(img.filepath)).is_file() if img.filepath else False})
report.parent.mkdir(parents=True, exist_ok=True)
report.write_text(json.dumps(result, ensure_ascii=False, indent=2) + '\n')
print(json.dumps({'report': str(report), 'objects': len(result['objects']),
                  'armatures': sum(o['type'] == 'ARMATURE' for o in result['objects']),
                  'actions': len(result['actions'])}))
