"""Re-export the approved camp poses at 160px for the equipment book.

Same sources, frame, camera, lighting and pixel pipeline as the camp atlas.
Does not save or alter source blends, poses, meshes, materials or animations.
"""
import hashlib
import importlib.util
import json
from pathlib import Path

import bpy

HERE = Path(__file__).resolve().parent
spec = importlib.util.spec_from_file_location("camp_export", HERE / "bake_camp_eyelevel.py")
camp = importlib.util.module_from_spec(spec)
spec.loader.exec_module(camp)
root = camp.REPO_ROOT
out = root / "art-work/2d/characters/prep-figures"
out.mkdir(parents=True, exist_ok=True)
approved = json.loads((root / "game/camp/art/units/camp_eyelevel_manifest.json").read_text())
camp.OUT_SIZE = camp.BAKE.OUT_SIZE = 160
camp.RENDER_SIZE = camp.BAKE.RENDER_SIZE = 320
records = []
for job, name in zip(camp.JOBS[:3], ["eirvanna", "elf", "druid"]):
    source = root / job["source"]
    before = hashlib.sha256(source.read_bytes()).hexdigest()
    assert before == approved["units"][job["id"]]["source_sha256"], source
    bpy.ops.wm.open_mainfile(filepath=str(source), load_ui=False)
    scene = bpy.data.scenes[job["scene"]] if job["scene"] else bpy.context.scene
    bpy.context.window.scene = scene
    for obj in scene.objects:
        if obj.name.startswith("QA Ground"):
            obj.hide_render = True
            obj.hide_set(True)
        if obj.type == "LIGHT":
            obj.data.energy *= job["light_mult"]
    if hasattr(scene, "eevee") and hasattr(scene.eevee, "taa_render_samples"):
        scene.eevee.taa_render_samples = 16
    camera = bpy.data.objects.new("PrepSameCampCamera", bpy.data.cameras.new("PrepSameCampCamera"))
    scene.collection.objects.link(camera)
    camp.configure_eyelevel_camera(scene, camera, **{key: job[key] for key in ["yaw_deg", "pitch_deg", "ortho_scale", "target_z"]})
    if job["elf_tone"]:
        scene.view_settings.view_transform = "Standard"
        scene.view_settings.look = "None"
        scene.view_settings.exposure = 0.25
    scene.frame_set(job["frames"][0])
    scene.render.filepath = str(out / (name + "-render.png"))
    bpy.ops.render.render(write_still=True)
    rgba = camp.BAKE.load_png_as_rgba(scene.render.filepath)
    pixels, mask, _ = camp.BAKE.stylize_body_only(rgba)
    pixels[~mask] = 0.0
    target = out / (name + ".png")
    camp.BAKE.save_rgba_as_png(pixels, str(target))
    assert hashlib.sha256(source.read_bytes()).hexdigest() == before
    records.append({"id": name, "source": job["source"], "source_sha256": before,
                    "scene": scene.name, "frame": job["frames"][0], "size": [160, 160],
                    "camera": approved["units"][job["id"]]["camera"],
                    "output_sha256": hashlib.sha256(target.read_bytes()).hexdigest()})
    print("PREP_FIGURE", name, flush=True)
(out / "manifest.json").write_text(json.dumps(records, ensure_ascii=False, indent=2) + "\n")
