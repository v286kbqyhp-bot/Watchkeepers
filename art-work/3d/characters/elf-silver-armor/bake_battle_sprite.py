"""
后台离线烘焙脚本：基于最新角色工程 elf-wavy-bob-review.blend（不覆盖任何源工程），
输出 4 朝向（前向 + 后向 2 套，结合水平镜像覆盖全部 4 个平行于等轴测棋盘边的朝向）
像素战棋精灵图集到 art-work/2d/characters/elf-silver-armor/battle-preview/
与正式战斗单位美术目录 game/battle/art/units/elf_staff/：
  - Front (右下 +X，水平镜像=左下 +Y)：
      elf_staff_front_albedo.png / elf_staff_front_data.png (24 帧, 6x4, 80x80)
      elf_walk_front_albedo.png                             (12 帧, 4x3, 80x80)
  - Back  (右上 -Y，水平镜像=左上 -X)：
      elf_staff_back_albedo.png  / elf_staff_back_data.png  (24 帧, 6x4, 80x80)
      elf_walk_back_albedo.png                              (12 帧, 4x3, 80x80)
  - elf_staff_meta.json (前后双向 foot_px 与每帧 gem_px、动作段落与帧率)
"""

import json
import math
import os
import tempfile

import bpy
import mathutils
import numpy as np
from bpy_extras.object_utils import world_to_camera_view

REPO_ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", "..", ".."))
OUT_WORK_DIR = os.environ.get("ELF_BAKE_OUT_WORK_DIR") or os.path.join(REPO_ROOT, "art-work", "2d", "characters", "elf-silver-armor", "battle-preview")
OUT_GAME_DIR = os.environ.get("ELF_BAKE_OUT_GAME_DIR") or os.path.join(REPO_ROOT, "game", "battle", "art", "units", "elf_staff")

os.makedirs(OUT_WORK_DIR, exist_ok=True)
os.makedirs(OUT_GAME_DIR, exist_ok=True)

OUT_SIZE = 80
SS = 2
RENDER_SIZE = OUT_SIZE * SS

GEM_PALETTE = np.array(
    [
        [0.18, 0.07, 0.34],
        [0.31, 0.12, 0.54],
        [0.46, 0.21, 0.76],
        [0.60, 0.34, 0.89],
        [0.73, 0.50, 0.96],
        [0.85, 0.69, 1.00],
        [0.96, 0.90, 1.00],
    ],
    dtype=np.float32,
)
OUTLINE_COLOR = np.array([0.10, 0.08, 0.14, 1.0], dtype=np.float32)

# 攻击场景 24 帧精炼采样（6x4 网格，兼顾流畅度与烘焙/显存轻量化）
# 0..5: 抬手起势 (0..40)
# 6..15: 一轮完整呼吸蓄能循环 (41..101)
# 16..23: 释放回弹与收手回位 (158..202)
ATTACK_PLAN = []
for i in range(6):
    src_f = int(round(i * 8.0))
    t = i / 5.0
    ATTACK_PLAN.append({"src_frame": src_f, "phase": "raise", "charge": round(0.08 + 0.38 * t, 3), "flash": 0.0})
for i in range(10):
    src_f = int(round(41 + i * 6.0))
    t = i / 9.0
    pulse = 0.5 - 0.5 * math.cos(t * math.tau)
    ATTACK_PLAN.append({"src_frame": src_f, "phase": "charge", "charge": round(0.55 + 0.45 * (0.4 + 0.6 * pulse), 3), "flash": 0.0})
for i in range(8):
    src_f = min(202, int(round(158 + i * 6.3)))
    if i <= 2:
        phase = "cast"
        flash_val = [0.65, 1.0, 0.48][i]
        charge_val = 1.0 if i <= 1 else 0.72
    else:
        phase = "recover"
        rt = (i - 2) / 5.0
        charge_val = max(0.06, 0.58 * (1.0 - rt))
        flash_val = 0.0
    ATTACK_PLAN.append({"src_frame": src_f, "phase": phase, "charge": round(charge_val, 3), "flash": round(flash_val, 3)})

assert len(ATTACK_PLAN) == 24


def make_holdout_mat():
    mat = bpy.data.materials.new("__BattleHoldout4Dir")
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    ho = nt.nodes.new("ShaderNodeHoldout")
    nt.links.new(ho.outputs[0], out.inputs[0])
    return mat


def make_gem_data_mat():
    mat = bpy.data.materials.new("__BattleGemData4Dir")
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    emit = nt.nodes.new("ShaderNodeEmission")
    comb = nt.nodes.new("ShaderNodeCombineColor")
    geom = nt.nodes.new("ShaderNodeNewGeometry")

    dot_main = nt.nodes.new("ShaderNodeVectorMath")
    dot_main.operation = "DOT_PRODUCT"
    dot_main.inputs[1].default_value = (-0.55, -0.52, 0.65)
    nt.links.new(geom.outputs["Normal"], dot_main.inputs[0])

    dot_bot = nt.nodes.new("ShaderNodeVectorMath")
    dot_bot.operation = "DOT_PRODUCT"
    dot_bot.inputs[1].default_value = (0.35, -0.45, -0.82)
    nt.links.new(geom.outputs["Normal"], dot_bot.inputs[0])

    map_g = nt.nodes.new("ShaderNodeMapRange")
    map_g.clamp = True
    map_g.inputs["From Min"].default_value = -0.65
    map_g.inputs["From Max"].default_value = 0.92
    map_g.inputs["To Min"].default_value = 0.05
    map_g.inputs["To Max"].default_value = 0.85
    nt.links.new(dot_main.outputs["Value"], map_g.inputs["Value"])

    map_bot = nt.nodes.new("ShaderNodeMapRange")
    map_bot.clamp = True
    map_bot.inputs["From Min"].default_value = 0.50
    map_bot.inputs["From Max"].default_value = 0.95
    map_bot.inputs["To Min"].default_value = 0.0
    map_bot.inputs["To Max"].default_value = 0.42
    nt.links.new(dot_bot.outputs["Value"], map_bot.inputs["Value"])

    add_g = nt.nodes.new("ShaderNodeMath")
    add_g.operation = "ADD"
    add_g.use_clamp = True
    nt.links.new(map_g.outputs["Result"], add_g.inputs[0])
    nt.links.new(map_bot.outputs["Result"], add_g.inputs[1])

    lw = nt.nodes.new("ShaderNodeLayerWeight")
    lw.inputs["Blend"].default_value = 0.28
    fresnel_pow = nt.nodes.new("ShaderNodeMath")
    fresnel_pow.operation = "POWER"
    fresnel_pow.inputs[1].default_value = 3.0
    nt.links.new(lw.outputs["Facing"], fresnel_pow.inputs[0])

    spec_range = nt.nodes.new("ShaderNodeMapRange")
    spec_range.clamp = True
    spec_range.inputs["From Min"].default_value = 0.76
    spec_range.inputs["From Max"].default_value = 0.98
    spec_range.inputs["To Min"].default_value = 0.0
    spec_range.inputs["To Max"].default_value = 0.88
    nt.links.new(dot_main.outputs["Value"], spec_range.inputs["Value"])

    add_b = nt.nodes.new("ShaderNodeMath")
    add_b.operation = "ADD"
    add_b.use_clamp = True
    nt.links.new(spec_range.outputs["Result"], add_b.inputs[0])
    mul_f = nt.nodes.new("ShaderNodeMath")
    mul_f.operation = "MULTIPLY"
    mul_f.inputs[1].default_value = 0.52
    nt.links.new(fresnel_pow.outputs["Value"], mul_f.inputs[0])
    nt.links.new(mul_f.outputs["Value"], add_b.inputs[1])

    comb.inputs["Red"].default_value = 1.0
    nt.links.new(add_g.outputs["Value"], comb.inputs["Green"])
    nt.links.new(add_b.outputs["Value"], comb.inputs["Blue"])
    nt.links.new(comb.outputs["Color"], emit.inputs["Color"])
    emit.inputs["Strength"].default_value = 1.0
    nt.links.new(emit.outputs["Emission"], out.inputs["Surface"])
    return mat


def make_bounce_mat():
    mat = bpy.data.materials.new("__BattleBounce4Dir")
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    emit = nt.nodes.new("ShaderNodeEmission")
    geom = nt.nodes.new("ShaderNodeNewGeometry")

    gem_pos_node = nt.nodes.new("ShaderNodeCombineXYZ")
    sub = nt.nodes.new("ShaderNodeVectorMath")
    sub.operation = "SUBTRACT"
    nt.links.new(gem_pos_node.outputs["Vector"], sub.inputs[0])
    nt.links.new(geom.outputs["Position"], sub.inputs[1])

    dist = nt.nodes.new("ShaderNodeVectorMath")
    dist.operation = "LENGTH"
    nt.links.new(sub.outputs["Vector"], dist.inputs[0])

    dist_map = nt.nodes.new("ShaderNodeMapRange")
    dist_map.clamp = True
    dist_map.inputs["From Min"].default_value = 0.06
    dist_map.inputs["From Max"].default_value = 0.42
    dist_map.inputs["To Min"].default_value = 0.0
    dist_map.inputs["To Max"].default_value = 1.0
    nt.links.new(dist.outputs["Value"], dist_map.inputs["Value"])

    dist_inv = nt.nodes.new("ShaderNodeMath")
    dist_inv.operation = "SUBTRACT"
    dist_inv.use_clamp = True
    dist_inv.inputs[0].default_value = 1.0
    nt.links.new(dist_map.outputs["Result"], dist_inv.inputs[1])

    nt.links.new(dist_inv.outputs["Value"], emit.inputs["Color"])
    emit.inputs["Strength"].default_value = 1.0
    nt.links.new(emit.outputs["Emission"], out.inputs["Surface"])
    return mat, gem_pos_node


def load_png_as_rgba(filepath: str) -> np.ndarray:
    img = bpy.data.images.load(filepath, check_existing=False)
    w, h = img.size
    arr = np.array(img.pixels[:], dtype=np.float32).reshape((h, w, 4))
    bpy.data.images.remove(img)
    return np.flipud(arr)


def save_rgba_as_png(arr_top_down: np.ndarray, filepath: str):
    h, w, _ = arr_top_down.shape
    img = bpy.data.images.new("__battle_4dir_out", width=w, height=h, alpha=True)
    flipped = np.flipud(np.clip(arr_top_down, 0.0, 1.0)).astype(np.float32)
    img.pixels.foreach_set(flipped.ravel())
    img.filepath_raw = filepath
    img.file_format = "PNG"
    img.save()
    bpy.data.images.remove(img)


def smooth_masked_rgb(rgb: np.ndarray, alpha: np.ndarray) -> np.ndarray:
    h, w, _ = rgb.shape
    acc = np.zeros_like(rgb)
    wsum = np.zeros((h, w, 1), dtype=np.float32)
    mask = (alpha > 0.35).astype(np.float32)[:, :, None]
    for dy, dx, wt in [(0, 0, 2.5), (-1, 0, 1.0), (1, 0, 1.0), (0, -1, 1.0), (0, 1, 1.0)]:
        s_rgb = np.roll(np.roll(rgb, dy, axis=0), dx, axis=1)
        s_m = np.roll(np.roll(mask, dy, axis=0), dx, axis=1)
        acc += s_rgb * s_m * wt
        wsum += s_m * wt
    return np.where(wsum > 1e-4, acc / np.maximum(wsum, 1e-4), rgb)


def stylize_body_only(body_hi: np.ndarray):
    def block_2x2(arr):
        return arr.reshape(OUT_SIZE, SS, OUT_SIZE, SS, -1).transpose(0, 2, 1, 3, 4)

    body_rgb = smooth_masked_rgb(body_hi[:, :, :3], body_hi[:, :, 3])
    body_a = body_hi[:, :, 3]
    a_blk = body_a.reshape(OUT_SIZE, SS, OUT_SIZE, SS)
    body_mask = (a_blk.mean(axis=(1, 3)) >= 0.34) | (a_blk.max(axis=(1, 3)) >= 0.86)

    rgb_blk = block_2x2(body_rgb)
    wa_blk = block_2x2(body_a[:, :, None])
    body_lo = (rgb_blk * wa_blk).sum(axis=(2, 3)) / np.maximum(wa_blk.sum(axis=(2, 3)), 1e-5)

    body_lo = np.clip((body_lo - 0.03) * 1.15, 0.0, 1.0)
    luma = (0.299 * body_lo[:, :, 0] + 0.587 * body_lo[:, :, 1] + 0.114 * body_lo[:, :, 2])[:, :, None]
    body_lo = np.clip(luma + (body_lo - luma) * 1.18, 0.0, 1.0)
    body_lo = np.round(body_lo * 14.0) / 14.0

    albedo = np.zeros((OUT_SIZE, OUT_SIZE, 4), dtype=np.float32)
    albedo[body_mask, :3] = body_lo[body_mask]
    albedo[body_mask, 3] = 1.0

    solid = albedo[:, :, 3] > 0.5
    dil = solid.copy()
    dil[1:, :] |= solid[:-1, :]
    dil[:-1, :] |= solid[1:, :]
    dil[:, 1:] |= solid[:, :-1]
    dil[:, :-1] |= solid[:, 1:]
    # 作者要求无人工黑边；原 body_mask 和模型自身阴影保持不变。
    return albedo, body_mask, body_lo


def stylize_attack_frame(body_hi: np.ndarray, gem_hi: np.ndarray, bounce_hi: np.ndarray):
    _, body_mask, body_lo = stylize_body_only(body_hi)

    bounce_lo = bounce_hi[:, :, 0].reshape(OUT_SIZE, SS, OUT_SIZE, SS).max(axis=(1, 3))
    bounce_lo = np.where(body_mask, np.clip(bounce_lo, 0.0, 1.0), 0.0)

    gem_a_blk = gem_hi[:, :, 3].reshape(OUT_SIZE, SS, OUT_SIZE, SS)
    gem_mask = (gem_a_blk.mean(axis=(1, 3)) >= 0.32) | (gem_a_blk.max(axis=(1, 3)) >= 0.85)
    ga_blk = (gem_a_blk > 0.45).astype(np.float32)
    ga_sum = np.maximum(ga_blk.sum(axis=(1, 3)), 1.0)
    gem_facet = (gem_hi[:, :, 1].reshape(OUT_SIZE, SS, OUT_SIZE, SS) * ga_blk).sum(axis=(1, 3)) / ga_sum
    gem_hot = (gem_hi[:, :, 2].reshape(OUT_SIZE, SS, OUT_SIZE, SS) * ga_blk).max(axis=(1, 3))

    facet_quant = np.clip(np.round(gem_facet * 5.0) / 5.0, 0.0, 1.0)
    gem_level = np.clip(np.round(facet_quant * 5.0).astype(np.int32), 0, 5)
    gem_level = np.where(gem_hot > 0.68, np.minimum(gem_level + 1, 6), gem_level)
    gem_col = GEM_PALETTE[gem_level]

    albedo = np.zeros((OUT_SIZE, OUT_SIZE, 4), dtype=np.float32)
    albedo[body_mask, :3] = body_lo[body_mask]
    albedo[body_mask, 3] = 1.0
    albedo[gem_mask, :3] = gem_col[gem_mask]
    albedo[gem_mask, 3] = 1.0

    solid = albedo[:, :, 3] > 0.5
    dil = solid.copy()
    dil[1:, :] |= solid[:-1, :]
    dil[:-1, :] |= solid[1:, :]
    dil[:, 1:] |= solid[:, :-1]
    dil[:, :-1] |= solid[:, 1:]
    # 不再向透明边缘补 OUTLINE_COLOR，避免重新导出时恢复黑边。

    data = np.zeros((OUT_SIZE, OUT_SIZE, 4), dtype=np.float32)
    data[:, :, 0] = gem_mask.astype(np.float32)
    data[:, :, 1] = np.where(gem_mask, facet_quant, 0.0)
    data[:, :, 2] = np.where(gem_mask, np.clip(gem_hot, 0.0, 1.0), 0.0)
    data[:, :, 3] = np.where(gem_mask, 1.0, np.where(body_mask, np.clip(bounce_lo, 0.02, 0.98), 0.0))
    return albedo, data


def configure_scene_camera(scene, cam_obj, view_mode: str):
    """
    配置 48×36 棋盘的正交相机。水平转角 45° 时，格边斜率等于俯角的正弦。
    正、背面各导出一套图集，运行时镜像为其余两个朝向。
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
    scene.view_settings.view_transform = "Standard"
    scene.view_settings.look = "None"
    scene.view_settings.exposure = 0.25

    dist = 6.0
    elevation = math.asin(18.0 / 24.0)
    horiz = dist * math.cos(elevation)
    elev = dist * math.sin(elevation)

    if view_mode == "front":
        target = mathutils.Vector((-0.06, -0.28, 0.94))
        cam_pos = target + mathutils.Vector((-horiz * 0.7071, -horiz * 0.7071, elev))
    else:
        target = mathutils.Vector((-0.06, -0.24, 0.94))
        cam_pos = target + mathutils.Vector((-horiz * 0.7071, +horiz * 0.7071, elev))

    cam_obj.location = cam_pos
    cam_obj.rotation_euler = (target - cam_pos).to_track_quat("-Z", "Y").to_euler()
    scene.camera = cam_obj
    bpy.context.window.scene = scene
    bpy.context.view_layer.update()

    foot_ndc = world_to_camera_view(scene, cam_obj, mathutils.Vector((0.0, 0.0, 0.0)))
    return [round(foot_ndc.x * OUT_SIZE, 2), round((1.0 - foot_ndc.y) * OUT_SIZE, 2)]


def run():
    holdout_mat = make_holdout_mat()
    gem_data_mat = make_gem_data_mat()
    bounce_mat, gem_pos_node = make_bounce_mat()

    atk_scene = bpy.data.scenes["02 Staff attack"]
    walk_scene = bpy.data.scenes["01 Walk - shorter landing"]

    for sc in (atk_scene, walk_scene):
        for lobj in [o for o in sc.objects if o.type == "LIGHT"]:
            lobj.data.energy *= 1.32

    def make_cam(sc, name):
        cd = bpy.data.cameras.new(name)
        cd.type = "ORTHO"
        cd.ortho_scale = 2.75
        cd.clip_start = 0.1
        cd.clip_end = 50.0
        co = bpy.data.objects.new(name, cd)
        sc.collection.objects.link(co)
        return co

    atk_cam = make_cam(atk_scene, "Iso4DirAtkCam")
    walk_cam = make_cam(walk_scene, "Iso4DirWalkCam")

    gem_obj = atk_scene.objects["05 | FLOATING CUT GEM"]
    body_objs = [o for o in atk_scene.objects if o.type == "MESH" and not o.hide_render and o != gem_obj]
    orig_mats = {o.name: [s.material for s in o.material_slots] for o in body_objs + [gem_obj]}

    def set_mat(objs, mat):
        for o in objs:
            for i in range(len(o.material_slots)):
                o.material_slots[i].material = mat

    def restore_mats(objs):
        for o in objs:
            for i, m in enumerate(orig_mats[o.name]):
                o.material_slots[i].material = m

    meta = {
        "source_blend": "art-work/3d/characters/elf-silver-armor/elf-wavy-bob-review.blend",
        "frame_size": [OUT_SIZE, OUT_SIZE],
        "attack": {"frame_count": 24, "cols": 6, "rows": 4, "fps": 10, "loop_start": 6, "loop_end": 15, "cast_start": 16},
        "walk": {"frame_count": 12, "cols": 4, "rows": 3, "fps": 12},
        "views": {},
    }

    with tempfile.TemporaryDirectory() as tmpdir:
        p_body = os.path.join(tmpdir, "body.png")
        p_gem = os.path.join(tmpdir, "gem.png")
        p_bounce = os.path.join(tmpdir, "bounce.png")

        for view_mode in ("front", "back"):
            # --- 1. Attack 24 帧 ---
            foot_px = configure_scene_camera(atk_scene, atk_cam, view_mode)
            depsgraph = bpy.context.evaluated_depsgraph_get()
            cols, rows = 6, 4
            sheet_albedo = np.zeros((rows * OUT_SIZE, cols * OUT_SIZE, 4), dtype=np.float32)
            sheet_data = np.zeros((rows * OUT_SIZE, cols * OUT_SIZE, 4), dtype=np.float32)
            frames_meta = []

            for idx, item in enumerate(ATTACK_PLAN):
                atk_scene.frame_set(item["src_frame"])
                depsgraph.update()

                gem_eval = gem_obj.evaluated_get(depsgraph)
                gbb = [gem_eval.matrix_world @ mathutils.Vector(c) for c in gem_eval.bound_box]
                gem_world = sum(gbb, mathutils.Vector()) / 8.0
                g_ndc = world_to_camera_view(atk_scene, atk_cam, gem_world)
                gem_px = [round(g_ndc.x * OUT_SIZE, 2), round((1.0 - g_ndc.y) * OUT_SIZE, 2)]

                restore_mats(body_objs)
                gem_obj.hide_render = True
                atk_scene.render.filepath = p_body
                bpy.ops.render.render(write_still=True)
                body_hi = load_png_as_rgba(p_body)

                set_mat(body_objs, holdout_mat)
                set_mat([gem_obj], gem_data_mat)
                gem_obj.hide_render = False
                atk_scene.render.filepath = p_gem
                bpy.ops.render.render(write_still=True)
                gem_hi = load_png_as_rgba(p_gem)

                gem_pos_node.inputs["X"].default_value = gem_world.x
                gem_pos_node.inputs["Y"].default_value = gem_world.y
                gem_pos_node.inputs["Z"].default_value = gem_world.z
                gem_obj.hide_render = True
                set_mat(body_objs, bounce_mat)
                atk_scene.render.filepath = p_bounce
                bpy.ops.render.render(write_still=True)
                bounce_hi = load_png_as_rgba(p_bounce)

                albedo_lo, data_lo = stylize_attack_frame(body_hi, gem_hi, bounce_hi)
                r, c = idx // cols, idx % cols
                sheet_albedo[r * OUT_SIZE:(r + 1) * OUT_SIZE, c * OUT_SIZE:(c + 1) * OUT_SIZE] = albedo_lo
                sheet_data[r * OUT_SIZE:(r + 1) * OUT_SIZE, c * OUT_SIZE:(c + 1) * OUT_SIZE] = data_lo
                frames_meta.append({
                    "frame": idx,
                    "phase": item["phase"],
                    "gem_px": gem_px,
                    "charge": item["charge"],
                    "flash": item["flash"],
                })

            restore_mats(body_objs + [gem_obj])
            gem_obj.hide_render = False
            save_rgba_as_png(sheet_albedo, os.path.join(OUT_WORK_DIR, f"elf_staff_{view_mode}_albedo.png"))
            save_rgba_as_png(sheet_data, os.path.join(OUT_WORK_DIR, f"elf_staff_{view_mode}_data.png"))
            print(f"[{view_mode}] attack 24 frames baked, foot_px={foot_px}")

            # --- 2. Walk 12 帧 (4x3) ---
            walk_foot_px = configure_scene_camera(walk_scene, walk_cam, view_mode)
            w_cols, w_rows = 4, 3
            walk_sheet = np.zeros((w_rows * OUT_SIZE, w_cols * OUT_SIZE, 4), dtype=np.float32)
            for i in range(12):
                src_f = int(round(i * 39.0 / 12.0))
                walk_scene.frame_set(src_f)
                walk_scene.render.filepath = p_body
                bpy.ops.render.render(write_still=True)
                w_hi = load_png_as_rgba(p_body)
                w_lo, _, _ = stylize_body_only(w_hi)
                r, c = i // w_cols, i % w_cols
                walk_sheet[r * OUT_SIZE:(r + 1) * OUT_SIZE, c * OUT_SIZE:(c + 1) * OUT_SIZE] = w_lo

            save_rgba_as_png(walk_sheet, os.path.join(OUT_WORK_DIR, f"elf_walk_{view_mode}_albedo.png"))
            print(f"[{view_mode}] walk 12 frames baked, foot_px={walk_foot_px}")

            meta["views"][view_mode] = {
                "foot_px": foot_px,
                "walk_foot_px": walk_foot_px,
                "frames": frames_meta,
            }

    meta_path = os.path.join(OUT_WORK_DIR, "elf_staff_meta.json")
    with open(meta_path, "w", encoding="utf-8") as fp:
        json.dump(meta, fp, indent=2, ensure_ascii=False)

    out_files = [
        "elf_staff_front_albedo.png",
        "elf_staff_front_data.png",
        "elf_walk_front_albedo.png",
        "elf_staff_back_albedo.png",
        "elf_staff_back_data.png",
        "elf_walk_back_albedo.png",
        "elf_staff_meta.json",
    ]
    for fname in out_files:
        with open(os.path.join(OUT_WORK_DIR, fname), "rb") as fs, open(os.path.join(OUT_GAME_DIR, fname), "wb") as fd:
            fd.write(fs.read())

    print("4-DIR (front+back) battle unit bake complete! Output:", OUT_GAME_DIR)


if __name__ == "__main__":
    run()
