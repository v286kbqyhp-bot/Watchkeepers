"""Run inside Blender with a mission .blend and -- <output directory> [exterior river field]."""
from array import array
import csv
import math
import sys
from pathlib import Path

import bpy
from mathutils import Vector

args = sys.argv[sys.argv.index("--") + 1:]
out = Path(args[0])
out.mkdir(parents=True, exist_ok=True)
scene = bpy.context.scene
receiver = scene.objects["Ground irradiance receiver"]
props = [obj for obj in scene.objects if "source_model" in obj]
ppm = scene["native_pixels_per_metre"]
half_width, half_height = (v / 2 for v in scene["board_tile_pixels"])
slope = half_height / half_width
river_pixels = None
if len(args) > 1:
    field = bpy.data.images.load(str(Path(args[1]).resolve()))
    field.colorspace_settings.name = "Non-Color"
    width, height = field.size
    river_pixels = array("f", [0]) * (width * height * 4)
    field.pixels.foreach_get(river_pixels)
    bpy.data.images.remove(field)

# The original materials, including leaf cutouts, come from the packed project.
if any(im.source == "FILE" and not im.packed_file for im in bpy.data.images):
    raise ValueError("The Blender project contains an unpacked texture")
with (out / "placements.csv").open("w", newline="") as handle:
    rows = csv.writer(handle)
    rows.writerow(["collection", "instance", "source_mesh", "x_px", "y_px", "base_z_m", "top_z_m", "support_samples"])
    for obj in sorted(props, key=lambda item: item.name):
        vertices = [obj.matrix_world @ v.co for v in obj.data.vertices]
        low, top = min(v.z for v in vertices), max(v.z for v in vertices)
        # Multiple samples around the trunk / the base of the rock must lie on the outer ground.
        base = [v for v in vertices if v.z <= max(.06, (top - low) * .07)]
        if low > .04 or top <= 0 or not base:
            raise ValueError(f"{obj.name} misses ground height zero ({low:.3f}, {top:.3f})")
        if any(abs(v.x * ppm) / (8 * half_width) + abs(v.y * ppm * slope) / (8 * half_height) <= 1 for v in base):
            raise ValueError(f"{obj.name} has part of its base on the playfield")
        if river_pixels is not None:
            for point in base:
                col = math.floor(width / 2 + point.x * ppm)
                row = height - 1 - math.floor(height / 2 - point.y * ppm * slope)
                if not (0 <= col < width and 0 <= row < height):
                    raise ValueError(f"{obj.name} falls outside the river field")
                if river_pixels[(row * width + col) * 4] > .5:
                    raise ValueError(f"{obj.name} touches the river at ({col}, {height - 1 - row})")
        rows.writerow([obj.users_collection[0].name, obj.name, obj["source_model"],
                       round(obj.location.x * ppm, 1), round(-obj.location.y * ppm * slope, 1),
                       round(low, 3), round(top, 3), len(base)])

scene.render.filepath = str(out / "canopy.png")
bpy.ops.render.render(write_still=True)

# Read sunlight visibility on a white diffuse plane through the same leaf cutouts.
for obj in props:
    obj.visible_camera = False
receiver.visible_camera = True
scene.world.node_tree.nodes.get("Background").inputs["Strength"].default_value = 0
sun = next(obj for obj in scene.objects if obj.type == "LIGHT" and obj.data.type == "SUN")
up = sun.matrix_world.to_quaternion() @ Vector((0, 0, 1))
sun.data.color = (1, 1, 1)
sun.data.energy = math.pi / up.z
scene.cycles.max_bounces = 1
scene.view_settings.view_transform = "Raw"
scene.view_settings.exposure = 0
scene.render.image_settings.color_mode = "BW"
scene.render.filepath = str(out / "sun.png")
bpy.ops.render.render(write_still=True)
