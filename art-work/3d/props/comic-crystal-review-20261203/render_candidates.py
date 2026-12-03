"""Read existing Fab GLBs; render unchanged materials at native pixel resolution."""
import bpy, json, math, hashlib
from pathlib import Path
from mathutils import Vector

ROOT = Path(__file__).resolve().parents[4]
OUT = ROOT / 'docs/art/comic/crystal-review-20261203'
WORK = Path(__file__).resolve().parent
catalog = json.loads((ROOT / 'docs/art/weapons/assets.json').read_text())['assets']
records = []
for asset_id in ['W005', 'quartz_02']:
    asset = next(a for a in catalog if a['id'] == asset_id)
    source = ROOT / asset['files'][0]['path']
    source_hash = hashlib.sha256(source.read_bytes()).hexdigest()
    assert source_hash == asset['files'][0]['sha256']
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(source))
    meshes = [o for o in bpy.context.scene.objects if o.type == 'MESH']
    points = [o.matrix_world @ Vector(v) for o in meshes for v in o.bound_box]
    low = Vector([min(p[k] for p in points) for k in range(3)])
    high = Vector([max(p[k] for p in points) for k in range(3)])
    center = (low + high) / 2
    span = max(high - low)
    scene = bpy.context.scene
    scene.render.engine = 'CYCLES'
    scene.cycles.samples = 32
    scene.cycles.use_denoising = True
    scene.render.resolution_x = 128
    scene.render.resolution_y = 128
    scene.render.resolution_percentage = 100
    scene.render.film_transparent = True
    scene.render.image_settings.file_format = 'PNG'
    scene.render.image_settings.color_mode = 'RGBA'
    scene.render.filter_size = 0.01
    scene.view_settings.view_transform = 'AgX'
    world = bpy.data.worlds.new('Neutral studio')
    world.use_nodes = True
    world.node_tree.nodes['Background'].inputs[0].default_value = (0.7, 0.78, 0.88, 1)
    world.node_tree.nodes['Background'].inputs[1].default_value = 0.45
    scene.world = world
    for name, pos, power, size in [
        ('Key', (2, -3, 4), 180, 2.5),
        ('Fill', (-3, -1, 1), 55, 3),
        ('Rim', (1, 3, 2), 130, 2),
    ]:
        data = bpy.data.lights.new(name, 'AREA')
        data.energy = power * span * span
        data.shape = 'DISK'
        data.size = size * span
        obj = bpy.data.objects.new(name, data)
        scene.collection.objects.link(obj)
        obj.location = center + Vector(pos) * span
        obj.rotation_euler = (center - obj.location).to_track_quat('-Z','Y').to_euler()
    cam = bpy.data.objects.new('Review Camera', bpy.data.cameras.new('Review Camera'))
    scene.collection.objects.link(cam)
    scene.camera = cam
    cam.data.type = 'ORTHO'
    cam.data.ortho_scale = span * 1.28
    cam.data.clip_start = span * 0.01
    cam.data.clip_end = span * 100
    views = []
    for i, angle in enumerate([25, 115, 205]):
        r = math.radians(angle)
        cam.location = center + Vector((math.sin(r), -math.cos(r), 0.3)) * span * 4
        cam.rotation_euler = (center - cam.location).to_track_quat('-Z','Y').to_euler()
        scene.render.filepath = str(OUT / f'{asset_id}-view-{i+1}-128.png')
        bpy.ops.render.render(write_still=True)
        views.append({'azimuth':angle,'path':scene.render.filepath})
    bpy.ops.wm.save_as_mainfile(filepath=str(WORK / f'{asset_id}-review.blend'))
    records.append({'id':asset_id,'source':str(source),'sha256':source_hash,
                    'fab':asset['source'],'author':asset['publisher'],
                    'license_record':asset['license_label'],'mesh_count':len(meshes),
                    'bounds':list(high-low),'views':views,
                    'changes':'Camera and studio lighting only. Original mesh and materials retained.',
                    'status':'Appearance candidates only; not approved or integrated.'})
(OUT / 'render-manifest.json').write_text(json.dumps({'blender':bpy.app.version_string,'native_size':[128,128],'records':records},ensure_ascii=False,indent=2))
