"""Bake the existing Quaternius models and their sunlight visibility for the battle review.

Run with Blender in background mode. X/Y in layout.json are native board pixels
relative to its centre at the original 48 x 36 projection. Sizes are metres.
"""
import json
import math
import tempfile
from pathlib import Path
from zipfile import ZipFile

import bpy
from mathutils import Vector

OUT = Path(__file__).resolve().parent
ROOT = OUT.parents[3]
PACK = ROOT / "art-library/sources/3d/environments/quaternius-stylized-nature-standard/stylized_nature_megakitstandard.zip"
layout = json.loads((OUT / "layout.json").read_text())
width, height = layout["plate"]
ppm = layout["pixels_per_metre"]
pitch = math.radians(layout["pitch"])
base_sine = 36 / 48

bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.render.engine = "CYCLES"
scene.cycles.samples = 20
scene.cycles.use_denoising = False
scene.cycles.max_bounces = 4
scene.cycles.transparent_max_bounces = 24
scene.render.resolution_x = width
scene.render.resolution_y = height
scene.render.resolution_percentage = 100
scene.render.film_transparent = True
scene.render.image_settings.file_format = "PNG"
scene.render.image_settings.color_mode = "RGBA"
scene.view_settings.view_transform = "Standard"
scene.view_settings.exposure = 0.35
scene.render.image_settings.color_depth = "8"
scene.render.dither_intensity = 0

world = bpy.data.worlds.new("Cool sky fill")
world.use_nodes = True
scene.world = world
sky = world.node_tree.nodes.get("Background")
sky.inputs["Color"].default_value = (0.67, 0.79, 1.0, 1.0)
sky.inputs["Strength"].default_value = 0.85

camera_data = bpy.data.cameras.new("Riverbank orthographic")
camera = bpy.data.objects.new("Riverbank camera", camera_data)
scene.collection.objects.link(camera)
camera_data.type = "ORTHO"
camera_data.ortho_scale = width / ppm
camera.location = (0, -45 * math.cos(pitch), 45 * math.sin(pitch))
camera.rotation_euler = (-camera.location).to_track_quat("-Z", "Y").to_euler()
scene.camera = camera

sun_data = bpy.data.lights.new("Canopy daylight", "SUN")
sun = bpy.data.objects.new("Late sun", sun_data)
scene.collection.objects.link(sun)
direction = Vector(layout["sun_position"]).normalized()
sun.location = direction * 16
sun.rotation_euler = (-direction).to_track_quat("-Z", "Y").to_euler()
sun_data.energy = 3.8
sun_data.color = (1.0, 0.86, 0.66)
sun_data.angle = math.radians(3.5)

templates = {}
placed = []
with tempfile.TemporaryDirectory(prefix="riverbank-quaternius-") as folder:
    with ZipFile(PACK) as packed:
        for model in sorted({row[0] for rows in layout["groups"].values() for row in rows}):
            filename = f"glTF/{model}.gltf"
            gltf = json.loads(packed.read(filename))
            # Preserve the author's textures, colour attributes, cutout alpha and geometry.
            for uri in [item["uri"] for key in ("buffers", "images") for item in gltf.get(key, [])]:
                packed.extract("glTF/" + uri, folder)
            packed.extract(filename, folder)
            bpy.ops.import_scene.gltf(filepath=str(Path(folder) / filename))
            meshes = [obj for obj in bpy.context.selected_objects if obj.type == "MESH"]
            if len(meshes) != 1:
                raise ValueError(f"{model}: expected one source mesh, found {len(meshes)}")
            source = meshes[0]
            # Leaf cards are strongly backlit. Feed their original painted
            # albedo into the ambient light response, including on the back
            # of the cards. Keep the author's alpha path and vertex colours.
            for mat in source.data.materials:
                if not mat or not mat.use_nodes:
                    continue
                for node in mat.node_tree.nodes:
                    if node.type != "BSDF_PRINCIPLED" or not node.inputs["Base Color"].is_linked:
                        continue
                    leaf = any(key in mat.name.lower() for key in ("leaf", "leaves", "pine_needles", "grass"))
                    if not node.inputs["Emission Color"].is_linked:
                        mat.node_tree.links.new(node.inputs["Base Color"].links[0].from_socket, node.inputs["Emission Color"])
                    node.inputs["Emission Strength"].default_value = 0.30 if leaf else 0.07
            corners = [source.matrix_world @ Vector(point) for point in source.bound_box]
            source_height = max(v.z for v in corners)
            templates[model] = (source.data, source_height, source.matrix_world.copy())
            for obj in list(bpy.context.selected_objects):
                bpy.data.objects.remove(obj, do_unlink=True)
    for group, rows in layout["groups"].items():
        collection = bpy.data.collections.new(group)
        scene.collection.children.link(collection)
        for model, dx, dy, metres, angle in rows:
            mesh, source_height, transform = templates[model]
            obj = bpy.data.objects.new(model, mesh)
            collection.objects.link(obj)
            obj.matrix_world = transform
            obj.scale *= metres / source_height
            obj.rotation_euler.z += math.radians(angle)
            # The authored tree bases and roots straddle Z=0. Keep that datum.
            obj.location = (dx / ppm, -dy / (ppm * base_sine), 0)
            placed.append(obj)
    bpy.ops.file.pack_all()

# This plane receives the sunlight pass only. The game supplies the visible ground.
bpy.ops.mesh.primitive_plane_add(size=160)
receiver = bpy.context.object
receiver.name = "Ground irradiance receiver"
diffuse = bpy.data.materials.new("White diffuse light measurement")
diffuse.use_nodes = True
tree = diffuse.node_tree
tree.nodes.clear()
output = tree.nodes.new("ShaderNodeOutputMaterial")
white = tree.nodes.new("ShaderNodeBsdfDiffuse")
white.inputs[0].default_value = (1, 1, 1, 1)
tree.links.new(white.outputs[0], output.inputs["Surface"])
receiver.data.materials.append(diffuse)
receiver.visible_camera = False
scene.render.filepath = str(OUT / "border.png")
# Keep the .blend useful for relighting without overwriting Blender backups.
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=str(OUT / "riverbank.blend"), compress=True)
bpy.ops.render.render(write_still=True)

# Linear visibility in [0,1]. A standing tree still casts its real cutout shadow.
for obj in placed:
    obj.visible_camera = False
receiver.visible_camera = True
sky.inputs["Strength"].default_value = 0
sun_data.color = (1, 1, 1)
sun_data.energy = math.pi / direction.z
scene.cycles.max_bounces = 1
scene.view_settings.view_transform = "Raw"
scene.view_settings.exposure = 0
scene.render.image_settings.color_mode = "BW"
scene.render.filepath = str(OUT / "sun.png")
bpy.ops.render.render(write_still=True)
print("Riverbank review:", len(placed), "source instances in", len(layout["groups"]), "groups")
