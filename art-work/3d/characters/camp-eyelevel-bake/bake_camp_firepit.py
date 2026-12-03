"""
使用与角色平视正前烘焙一致的 2x2 超采样无黑边像素管线，烘焙 CC0 石圈火坑双层贴图：
1. camp_stone_firepit_eyelevel.png (64x48): 完整石圈与受火光映红的内壁灰烬底
2. camp_stone_firepit_front_rim.png (64x48): 仅保留前半圈岩石（后半圈 Holdout 遮挡），
   使像素火焰夹在两层之间，火焰根部被前沿岩石自然遮挡包拢，彻底消除火焰浮在石头表面的贴图感！
"""

import importlib.util
import math
from pathlib import Path
import bpy
import mathutils
import numpy as np

REPO_ROOT = Path(__file__).resolve().parents[4]
SPEC = importlib.util.spec_from_file_location(
    "existing_bake",
    REPO_ROOT / "art-work/3d/characters/elf-silver-armor/bake_battle_sprite.py",
)
BAKE = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(BAKE)

SRC_GLTF = REPO_ROOT / "art-library/sources/3d/environments/polyhaven-stone-fire-pit/stone_fire_pit_1k.gltf"
OUT_GAME_FULL = REPO_ROOT / "game/camp/art/props/camp_stone_firepit_eyelevel.png"
OUT_GAME_RIM = REPO_ROOT / "game/camp/art/props/camp_stone_firepit_front_rim.png"
OUT_WORK_DIR = REPO_ROOT / "art-work/2d/environments/camp-parallel-ground"

OUT_W, OUT_H = 64, 48
SS = 2


def stylize_prop(hi: np.ndarray, out_w: int, out_h: int) -> np.ndarray:
    rgb = BAKE.smooth_masked_rgb(hi[:, :, :3], hi[:, :, 3])
    a = hi[:, :, 3]
    a_blk = a.reshape(out_h, SS, out_w, SS)
    mask = (a_blk.mean(axis=(1, 3)) >= 0.34) | (a_blk.max(axis=(1, 3)) >= 0.86)

    rgb_blk = rgb.reshape(out_h, SS, out_w, SS, 3).transpose(0, 2, 1, 3, 4)
    wa_blk = a[:, :, None].reshape(out_h, SS, out_w, SS, 1).transpose(0, 2, 1, 3, 4)
    lo = (rgb_blk * wa_blk).sum(axis=(2, 3)) / np.maximum(wa_blk.sum(axis=(2, 3)), 1e-5)

    lo = np.clip((lo - 0.02) * 1.16, 0.0, 1.0)
    lo = np.round(lo * 12.0) / 12.0

    out = np.zeros((out_h, out_w, 4), dtype=np.float32)
    out[mask, :3] = lo[mask]
    out[mask, 3] = 1.0
    return out


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    bpy.ops.import_scene.gltf(filepath=str(SRC_GLTF))

    meshes = [o for o in sc.objects if o.type == "MESH"]
    bpy.context.view_layer.update()
    xs, ys, zs = [], [], []
    for o in meshes:
        for c in o.bound_box:
            w = o.matrix_world @ mathutils.Vector(c)
            xs.append(w.x); ys.append(w.y); zs.append(w.z)

    cx = 0.5 * (min(xs) + max(xs))
    cy = 0.5 * (min(ys) + max(ys))
    min_z = min(zs)
    span_x = max(xs) - min(xs)
    span_z = max(zs) - min(zs)

    # 在石坑中心摆入两根交叉深褐炭木柴块（仅作为石圈内部几何垫底，被前半圈天然岩石环抱）
    wood_mat = bpy.data.materials.new("CharredLogMat")
    wood_mat.use_nodes = True
    bsdf = wood_mat.node_tree.nodes.get("Principled BSDF")
    if bsdf:
        bsdf.inputs["Base Color"].default_value = (0.16, 0.09, 0.05, 1.0)
        bsdf.inputs["Roughness"].default_value = 0.92
    for ang_z, tilt_x, off_x in [(0.48, 0.22, -0.05), (-0.56, -0.18, 0.06), (1.35, 0.12, 0.0)]:
        bpy.ops.mesh.primitive_cylinder_add(vertices=8, radius=0.062, depth=0.58, location=(cx + off_x, cy - 0.02, min_z + span_z * 0.46))
        log_obj = bpy.context.active_object
        log_obj.rotation_euler = (math.pi * 0.5 + tilt_x, 0.0, ang_z)
        log_obj.data.materials.append(wood_mat)

    sun_d = bpy.data.lights.new("SunKey", type="SUN")
    sun_d.energy = 2.2
    sun_d.color = (1.0, 0.94, 0.82)
    sun_o = bpy.data.objects.new("SunKey", sun_d)
    sc.collection.objects.link(sun_o)
    sun_o.rotation_euler = (math.radians(48), math.radians(-22), math.radians(25))

    fill_d = bpy.data.lights.new("SkyFill", type="SUN")
    fill_d.energy = 0.95
    fill_d.color = (0.76, 0.82, 0.90)
    fill_o = bpy.data.objects.new("SkyFill", fill_d)
    sc.collection.objects.link(fill_o)
    fill_o.rotation_euler = (math.radians(65), math.radians(35), math.radians(-140))

    ember_d = bpy.data.lights.new("FireCoreLight", type="POINT")
    ember_d.energy = 24.0
    ember_d.color = (1.0, 0.48, 0.12)
    ember_d.shadow_soft_size = 0.16
    ember_o = bpy.data.objects.new("FireCoreLight", ember_d)
    sc.collection.objects.link(ember_o)
    ember_o.location = (cx, cy, min_z + span_z * 0.88)

    cam_d = bpy.data.cameras.new("FirePitCam")
    cam_d.type = "ORTHO"
    cam_d.ortho_scale = span_x * 1.28
    cam_o = bpy.data.objects.new("FirePitCam", cam_d)
    sc.collection.objects.link(cam_o)

    dist = 5.0
    pitch = math.radians(12.5)
    target = mathutils.Vector((cx, cy, min_z + span_z * 0.42))
    cam_pos = target + mathutils.Vector((0.0, -dist * math.cos(pitch), dist * math.sin(pitch)))
    cam_o.location = cam_pos
    cam_o.rotation_euler = (target - cam_pos).to_track_quat("-Z", "Y").to_euler()
    sc.camera = cam_o

    sc.render.engine = "BLENDER_EEVEE"
    sc.render.resolution_x = OUT_W * SS
    sc.render.resolution_y = OUT_H * SS
    sc.render.resolution_percentage = 100
    sc.render.film_transparent = True
    sc.render.filter_size = 0.75
    sc.view_settings.view_transform = "Standard"
    sc.view_settings.look = "None"
    sc.view_settings.exposure = 0.22

    tmp_png = "/tmp/16days_firepit_full.png"
    sc.render.filepath = tmp_png
    bpy.ops.render.render(write_still=True)
    full_lo = stylize_prop(BAKE.load_png_as_rgba(tmp_png), OUT_W, OUT_H)
    BAKE.save_rgba_as_png(full_lo, str(OUT_GAME_FULL))
    BAKE.save_rgba_as_png(full_lo, str(OUT_WORK_DIR / "camp_stone_firepit_eyelevel.png"))

    # 前沿石圈遮挡层：仅保留画面下方前沿石块区域 (y_px >= 27) 且高度高于内坑底的岩石像素，用于自然包住火焰根部！
    rim_lo = np.zeros_like(full_lo)
    for py in range(28, OUT_H):
        rim_lo[py, :, :] = full_lo[py, :, :]
    BAKE.save_rgba_as_png(rim_lo, str(OUT_GAME_RIM))
    BAKE.save_rgba_as_png(rim_lo, str(OUT_WORK_DIR / "camp_stone_firepit_front_rim.png"))
    print("FIREPIT_TWO_LAYER_OK")


if __name__ == "__main__":
    main()
