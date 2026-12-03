"""
独立非破坏性平视正前相机烘焙脚本 (art-work/3d/characters/camp-eyelevel-bake/bake_camp_eyelevel.py)
- 绝不修改或保存任何源 .blend 工程；校验源工程 SHA-256。
- 将相机从战斗俯视等轴测 (仰角 26.565°, 斜向 45°) 改为平视正前相机 ("直着往前看，正视往前看"，俯仰角约 1.5° 近乎完全水平，面向角色正前方并带微幅林间篝火围合朝向)。
- 复用 bake_battle_sprite.py 的 2x2 超采样无黑边像素化管线 (80x80/帧)。
- 额外另存独立检查工程 camp-eyelevel-characters-review.blend 供 Blender 实机打开交接审阅。
"""

import hashlib
import importlib.util
import json
import math
import os
from pathlib import Path

import bpy
import mathutils
import numpy as np
from bpy_extras.object_utils import world_to_camera_view

REPO_ROOT = Path(__file__).resolve().parents[4]
SPEC = importlib.util.spec_from_file_location(
    "existing_bake",
    REPO_ROOT / "art-work/3d/characters/elf-silver-armor/bake_battle_sprite.py",
)
BAKE = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(BAKE)

WORK_OUT_DIR = REPO_ROOT / "art-work/2d/characters/camp-eyelevel-bake"
GAME_OUT_DIR = REPO_ROOT / "game/camp/art/units"
BLEND_OUT_DIR = REPO_ROOT / "art-work/3d/characters/camp-eyelevel-bake"

WORK_OUT_DIR.mkdir(parents=True, exist_ok=True)
GAME_OUT_DIR.mkdir(parents=True, exist_ok=True)
BLEND_OUT_DIR.mkdir(parents=True, exist_ok=True)

OUT_SIZE = 80
SS = 2
RENDER_SIZE = OUT_SIZE * SS


def configure_eyelevel_camera(scene, cam_obj, yaw_deg: float, pitch_deg: float = 2.0, ortho_scale: float = 2.35, target_z: float = 0.90):
    """
    配置平视正前正交相机：
    所有已验收角色在世界坐标中均面向 -Y 方向（双手在 ±X，头顶在 +Z）。
    yaw_deg = 0° 表示相机在 (0, -dist, z) 正对角色正脸直视；
    yaw_deg > 0° 表示相机略偏右侧 (+X, -Y)，角色在画面中朝左前方微侧（适合站在篝火右侧朝篝火与玩家看）；
    yaw_deg < 0° 表示相机略偏左侧 (-X, -Y)，角色在画面中朝右前方微侧（适合站在篝火左侧朝篝火与玩家看）。
    """
    scene.render.engine = "BLENDER_EEVEE"
    scene.render.resolution_x = RENDER_SIZE
    scene.render.resolution_y = RENDER_SIZE
    scene.render.resolution_percentage = 100
    scene.render.film_transparent = True
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"
    scene.render.image_settings.color_depth = "8"
    scene.render.filter_size = 0.75

    cam_obj.data.type = "ORTHO"
    cam_obj.data.ortho_scale = ortho_scale
    cam_obj.data.clip_start = 0.1
    cam_obj.data.clip_end = 50.0

    dist = 6.5
    yaw_rad = math.radians(yaw_deg)
    pitch_rad = math.radians(pitch_deg)

    horiz = dist * math.cos(pitch_rad)
    elev = dist * math.sin(pitch_rad)

    target = mathutils.Vector((0.0, 0.0, target_z))
    cam_pos = target + mathutils.Vector((
        horiz * math.sin(yaw_rad),
        -horiz * math.cos(yaw_rad),
        elev,
    ))

    cam_obj.location = cam_pos
    cam_obj.rotation_euler = (target - cam_pos).to_track_quat("-Z", "Y").to_euler()
    scene.camera = cam_obj
    bpy.context.window.scene = scene
    bpy.context.view_layer.update()

    foot_ndc = world_to_camera_view(scene, cam_obj, mathutils.Vector((0.0, 0.0, 0.0)))
    return [round(foot_ndc.x * OUT_SIZE, 2), round((1.0 - foot_ndc.y) * OUT_SIZE, 2)]


JOBS = [
    {
        "id": "camp_eirvanna_eyelevel",
        "source": "art-work/3d/characters/eirvanna/eirvanna-actions-volume-fixed-review.blend",
        "scene": "01 White robe - Ground breathing",
        "frames": list(range(0, 90, 9)),  # 10 帧呼吸循环
        "cols": 5,
        "rows": 2,
        "fps": 30.0 / 9.0,
        "yaw_deg": -16.0,   # 站在营地左侧，正对玩家并微朝篝火内侧 (+16°)
        "pitch_deg": 2.0,
        "ortho_scale": 2.40,
        "target_z": 0.94,
        "light_mult": 1.08,
        "elf_tone": False,
    },
    {
        "id": "camp_elf_idle_eyelevel",
        "source": "art-work/3d/characters/elf-silver-armor/elf-idle-review.blend",
        "scene": None,
        "frames": list(range(0, 75, 8)),  # 10 帧呼吸循环 (0,8,16,24,32,40,48,56,64,72)
        "cols": 5,
        "rows": 2,
        "fps": 30.0 / 8.0,
        "yaw_deg": 6.0,     # 站在林间篝火中后方，近乎完全正面直视玩家
        "pitch_deg": 2.0,
        "ortho_scale": 2.30,
        "target_z": 0.86,
        "light_mult": 1.32,
        "elf_tone": True,
    },
    {
        "id": "camp_druid_idle_eyelevel",
        "source": "art-work/3d/characters/sylveraeth/druid-ground-idle-heel-planted-review.blend",
        "scene": "Druid - Ground standing idle",
        "frames": list(range(0, 90, 9)),  # 10 帧呼吸与发丝微动循环
        "cols": 5,
        "rows": 2,
        "fps": 30.0 / 9.0,
        "yaw_deg": 18.0,    # 站在营地右侧树干旁，正对玩家并微朝篝火内侧
        "pitch_deg": 2.0,
        "ortho_scale": 2.38,
        "target_z": 0.90,
        "light_mult": 1.08,
        "elf_tone": False,
    },
    {
        "id": "camp_elf_sword_eyelevel",
        "source": "art-work/3d/characters/elf-silver-armor/elf-sword-lower-armor-review.blend",
        "scene": None,
        "frames": list(range(0, 15, 2)),  # 8 帧持剑待机呼吸 (Sword_Idle 0..14)
        "cols": 4,
        "rows": 2,
        "fps": 7.5,
        "yaw_deg": 18.0,
        "pitch_deg": 2.0,
        "ortho_scale": 2.38,
        "target_z": 0.88,
        "light_mult": 1.32,
        "elf_tone": True,
    },
]


def main():
    manifest = {"frame_size": [OUT_SIZE, OUT_SIZE], "camera_mode": "eye_level_straight_ahead", "units": {}}
    preview_strip = []

    for job in JOBS:
        src_path = REPO_ROOT / job["source"]
        sha_before = hashlib.sha256(src_path.read_bytes()).hexdigest()

        bpy.ops.wm.open_mainfile(filepath=str(src_path), load_ui=False)
        sc = bpy.data.scenes[job["scene"]] if job["scene"] else bpy.context.scene
        bpy.context.window.scene = sc

        for obj in sc.objects:
            if obj.name.startswith("QA Ground"):
                obj.hide_render = True
                obj.hide_set(True)

        source_color = (sc.view_settings.view_transform, sc.view_settings.look, sc.view_settings.exposure)
        for obj in sc.objects:
            if obj.type == "LIGHT":
                obj.data.energy *= job["light_mult"]

        if hasattr(sc, "eevee") and hasattr(sc.eevee, "taa_render_samples"):
            sc.eevee.taa_render_samples = 16

        cam_data = bpy.data.cameras.new("CampEyeLevelCam")
        cam_obj = bpy.data.objects.new("CampEyeLevelCam", cam_data)
        sc.collection.objects.link(cam_obj)

        foot_px = configure_eyelevel_camera(
            sc,
            cam_obj,
            yaw_deg=job["yaw_deg"],
            pitch_deg=job["pitch_deg"],
            ortho_scale=job["ortho_scale"],
            target_z=job["target_z"],
        )

        if job["elf_tone"]:
            sc.view_settings.view_transform = "Standard"
            sc.view_settings.look = "None"
            sc.view_settings.exposure = 0.25
        else:
            sc.view_settings.view_transform, sc.view_settings.look, sc.view_settings.exposure = source_color

        cols, rows = job["cols"], job["rows"]
        atlas = np.zeros((rows * OUT_SIZE, cols * OUT_SIZE, 4), dtype=np.float32)
        tmp_png = f"/tmp/16days_{job['id']}_frame.png"

        for idx, frame_no in enumerate(job["frames"]):
            sc.frame_set(frame_no)
            sc.render.filepath = tmp_png
            bpy.ops.render.render(write_still=True)
            hi = BAKE.load_png_as_rgba(tmp_png)
            albedo, body_mask, _ = BAKE.stylize_body_only(hi)
            albedo[~body_mask] = 0.0
            r, c = idx // cols, idx % cols
            atlas[r * OUT_SIZE:(r + 1) * OUT_SIZE, c * OUT_SIZE:(c + 1) * OUT_SIZE] = albedo
            if idx == 0:
                preview_strip.append(albedo)

        out_name = f"{job['id']}.png"
        BAKE.save_rgba_as_png(atlas, str(WORK_OUT_DIR / out_name))
        BAKE.save_rgba_as_png(atlas, str(GAME_OUT_DIR / out_name))

        sha_after = hashlib.sha256(src_path.read_bytes()).hexdigest()
        assert sha_before == sha_after, f"Source blend modified! {src_path}"

        manifest["units"][job["id"]] = {
            "texture": out_name,
            "source_blend": job["source"],
            "source_sha256": sha_after,
            "scene": sc.name,
            "frames": job["frames"],
            "frame_count": len(job["frames"]),
            "cols": cols,
            "rows": rows,
            "fps": round(job["fps"], 3),
            "foot_px": foot_px,
            "camera": {
                "yaw_deg": job["yaw_deg"],
                "pitch_deg": job["pitch_deg"],
                "ortho_scale": job["ortho_scale"],
                "target_z": job["target_z"],
            },
        }
        print("EYELEVEL_BAKED:", job["id"], "foot_px=", foot_px, flush=True)

        # 保存一份独立平视审阅工程 (以精灵呼吸工程为基础，带 CampEyeLevelCam 正面平视相机，供实机打开交接)
        if job["id"] == "camp_elf_idle_eyelevel":
            review_blend = BLEND_OUT_DIR / "camp-eyelevel-characters-review.blend"
            sc.frame_start = 0
            sc.frame_end = 74
            sc.frame_set(0)
            bpy.ops.wm.save_as_mainfile(filepath=str(review_blend), copy=True)
            manifest["review_blend"] = str(review_blend.relative_to(REPO_ROOT))

    # 输出 4 角色第 0 帧放大 3x 对照联系表，便于逐像素核对正面平视结构与轮廓
    strip = np.concatenate(preview_strip, axis=1)
    strip_3x = np.repeat(np.repeat(strip, 3, axis=0), 3, axis=1)
    bg = np.broadcast_to(np.array([0.22, 0.36, 0.22, 1.0], dtype=np.float32), strip_3x.shape).copy()
    a = strip_3x[:, :, 3:4]
    comp = strip_3x[:, :, :3] * a + bg[:, :, :3] * (1.0 - a)
    comp_rgba = np.concatenate([comp, np.ones_like(a)], axis=2)
    BAKE.save_rgba_as_png(comp_rgba, str(WORK_OUT_DIR / "eyelevel_contact_sheet_3x.png"))

    (WORK_OUT_DIR / "camp_eyelevel_manifest.json").write_text(json.dumps(manifest, ensure_ascii=False, indent=2))
    (GAME_OUT_DIR / "camp_eyelevel_manifest.json").write_text(json.dumps(manifest, ensure_ascii=False, indent=2))
    print("ALL_EYELEVEL_BAKES_COMPLETE")


if __name__ == "__main__":
    main()
