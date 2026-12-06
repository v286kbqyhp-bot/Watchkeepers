"""Render the battle roster portraits from their reviewed battle animations.

Run Blender --background --python-exit-code 1 --python THIS.py -- [--sheet PATH].
Only the camera is reframed. The reviewed source .blend files are opened read-only.
"""

import argparse
import hashlib
import importlib.util
import json
from pathlib import Path
import sys
import tempfile

import bpy
from mathutils import Vector
import numpy as np


ROOT = Path(__file__).resolve().parents[3]
UNITS = ROOT / "game/battle/art/units"
# World-space point near the face, view direction towards the camera, and square crop width.
FRAMING = {
    "eirvanna": ((0.07, -0.04, 1.577), (0.40, -1, 0.06), 0.57),
    "elf": ((-0.01, -0.02, 1.411), (-0.28, -1, -0.12), 0.50),
    "druid": ((-0.067, -0.166, 1.38), (-0.32, -1, -0.10), 0.62),
    "goblin": ((-0.09, -0.18, 1.303), (-0.55, -1, -0.64), 0.475),
    "goblin_archer": ((-0.027574, -0.179231, 1.334219), (-0.484933, -0.871348, -0.074790), 0.45),
    "dragon": ((0.00, -0.159, 1.46), (-1.05, -1, 0.45), 0.33),
}

# The second-wave conversation frames the same idle poses down to the waist.
DIALOGUE_FRAMING = {
    "elf": ((-0.01, -0.02, 1.04), (-0.28, -1, -0.10), 1.23),
    "druid": ((-0.067, -0.166, 1.04), (0.32, -1, 0.02), 1.38),
}
# Pixel bounds at 480px. Each cut ends at the character's own belt.
DIALOGUE_CROP = {"elf": (102, 6, 376, 268), "druid": (14, 0, 480, 300)}

sys.dont_write_bytecode = True
spec = importlib.util.spec_from_file_location(
    "battle_sprite", ROOT / "art-work/3d/characters/elf-silver-armor/bake_battle_sprite.py"
)
bake = importlib.util.module_from_spec(spec)
spec.loader.exec_module(bake)


def render_portrait(actor, source, frame, scratch_path, target_path, framing, crop=None):
    blend_path = ROOT / source["file"]
    with blend_path.open("rb") as stream:
        if hashlib.file_digest(stream, "sha256").hexdigest() != source["sha256"]:
            raise ValueError(f"Source differs from the published clip: {blend_path}")
    bpy.ops.wm.open_mainfile(filepath=str(blend_path), load_ui=False)
    scene = bpy.data.scenes[source["scene"]]
    bpy.context.window.scene = scene
    if frame not in source["frames"]:
        raise ValueError(f"Frame {frame} is absent from {actor}'s published clip")
    scene.frame_set(frame)
    for obj in scene.objects:
        if obj.name.startswith("QA Ground"):
            obj.hide_render = True
        if actor == "elf" and obj.type == "LIGHT":
            obj.data.energy *= 1.32

    settings = scene.view_settings
    source_color = settings.view_transform, settings.look, settings.exposure
    source_engine = scene.render.engine
    camera = bpy.data.objects.new("Portrait Camera", bpy.data.cameras.new("Portrait Camera"))
    scene.collection.objects.link(camera)
    bake.configure_scene_camera(scene, camera, "front")
    # Use the published clip's renderer, materials and colour transform.
    if actor == "dragon":
        scene.render.engine = source_engine
    if actor != "elf":
        settings.view_transform, settings.look, settings.exposure = source_color
    if actor == "dragon":
        # Meter this close-up for the dark face between the brighter horns and wings.
        settings.exposure += 0.75
    if hasattr(scene, "eevee") and hasattr(scene.eevee, "taa_render_samples"):
        scene.eevee.taa_render_samples = 16

    focus, direction, width = framing
    direction = Vector(direction).normalized()
    camera.data.type = "ORTHO"
    camera.data.ortho_scale = width
    camera.location = Vector(focus) + direction * 5
    camera.rotation_euler = (-direction).to_track_quat("-Z", "Y").to_euler()
    bpy.context.view_layer.update()
    scene.render.filepath = str(scratch_path)
    bpy.ops.render.render(write_still=True)
    pixels, mask, _ = bake.stylize_body_only(bake.load_png_as_rgba(str(scratch_path)))
    pixels[~mask] = 0
    if not mask.any() or mask.all():
        raise ValueError(f"Check portrait framing and transparency: {actor}")
    if crop:
        left, top, right, bottom = crop
        pixels = pixels[top:bottom, left:right]
    bake.save_rgba_as_png(pixels, str(target_path))
    print(f"PORTRAIT {actor}: {scene.name}, frame {frame}, {target_path}", flush=True)
    return pixels


def save_sheet(portraits, path):
    # An enlarged, nearest-neighbour review sheet. The game uses the transparent PNGs.
    tile = bake.OUT_SIZE * 3
    gutter = 9
    columns = min(3, len(portraits))
    rows = (len(portraits) + columns - 1) // columns
    sheet = np.full((rows * tile + (rows + 1) * gutter, columns * tile + (columns + 1) * gutter, 4), 0.32, dtype=np.float32)
    sheet[:, :, 3] = 1
    for index, portrait in enumerate(portraits):
        top = gutter + (index // columns) * (tile + gutter)
        left = gutter + (index % columns) * (tile + gutter)
        scaled = np.repeat(np.repeat(portrait, 3, axis=0), 3, axis=1)
        region = sheet[top:top + scaled.shape[0], left:left + scaled.shape[1]]
        region[scaled[:, :, 3] > 0.5] = scaled[scaled[:, :, 3] > 0.5]
    path.parent.mkdir(parents=True, exist_ok=True)
    bake.save_rgba_as_png(sheet, str(path))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--output-dir", type=Path)
    parser.add_argument("--sheet", type=Path)
    parser.add_argument("--dialogue", action="store_true", help="Frame the two reinforcements for dialogue.")
    args = parser.parse_args(sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else [])
    framing = DIALOGUE_FRAMING if args.dialogue else FRAMING
    if args.dialogue:
        bake.OUT_SIZE = 480
        bake.RENDER_SIZE = bake.OUT_SIZE * bake.SS
    output_dir = (args.output_dir or UNITS / ("dialogue" if args.dialogue else "portraits")).resolve()
    output_dir.mkdir(parents=True, exist_ok=True)
    sources = json.loads((UNITS / "combat/clips.json").read_text())["sources"]
    portraits = []
    with tempfile.TemporaryDirectory(prefix="watchkeepers-portrait-") as scratch:
        for actor, camera in framing.items():
            # The approved bow recovery has level shoulders and a clear view of both eyes.
            if actor == "goblin_archer":
                source, frame = sources["goblin_archer/bow"], 135
            else:
                clip = f"{actor}/ground_idle" if f"{actor}/ground_idle" in sources else f"{actor}/idle"
                source = sources[clip]
                frame = source["frames"][0]
            portraits.append(render_portrait(
                actor, source, frame, Path(scratch) / f"{actor}.png", output_dir / f"{actor}.png", camera,
                DIALOGUE_CROP.get(actor) if args.dialogue else None
            ))
    if args.sheet:
        save_sheet(portraits, args.sheet.resolve())


if __name__ == "__main__":
    main()
