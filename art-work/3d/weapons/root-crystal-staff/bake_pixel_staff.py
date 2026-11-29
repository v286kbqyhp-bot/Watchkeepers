"""
离线烘焙脚本：基于作者调整后的 staff.blend，构建 24 帧 3D 挥杖动画，
并用 BLENDER_EEVEE + NumPy 像素风管线输出：
  1. art-work/3d/weapons/root-crystal-staff/staff_anim.blend  (可编辑动画工程，不覆盖原件)
  2. art-work/2d/weapons/root-crystal-staff/staff_albedo.png  (6x4 序列帧, 单帧 128x128)
  3. art-work/2d/weapons/root-crystal-staff/staff_data.png    (多通道 Shader 数据图)
  4. art-work/2d/weapons/root-crystal-staff/staff_anim_meta.json (帧阶段、宝石像素坐标、蓄力/闪光曲线)
  5. art-work/2d/weapons/root-crystal-staff/contact_sheet.png (带阶段标注的放大联系表)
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
WORK_3D_DIR = os.path.join(REPO_ROOT, "art-work", "3d", "weapons", "root-crystal-staff")
WORK_2D_DIR = os.path.join(REPO_ROOT, "art-work", "2d", "weapons", "root-crystal-staff")
GAME_PREVIEW_DIR = os.path.join(REPO_ROOT, "game", "weapons", "staff_pixel_preview")

os.makedirs(WORK_2D_DIR, exist_ok=True)
os.makedirs(GAME_PREVIEW_DIR, exist_ok=True)

FRAME_COUNT = 24
COLS = 6
ROWS = 4
OUT_SIZE = 128
SS = 2  # 2x 超采样 (256x256 -> 128x128)
RENDER_SIZE = OUT_SIZE * SS

WOOD_NAMES = [
    "01 | Solid continuous wood shaft",
    "W083 A | Complete root cradle",
    "W083 B | Complete root cradle",
    "W088 | Natural root transition",
]
GEM_NAME = "05 | FLOATING CUT GEM"

# 握持支点与宝石基准中心（基于 staff.blend 实测包围盒）
PIVOT_POS = mathutils.Vector((0.0, 0.0, 0.72))
GEM_CENTER = mathutils.Vector((0.0, 0.0, 1.872))


def ease_in_out(t: float) -> float:
    return t * t * (3.0 - 2.0 * t)


def ease_out_cubic(t: float) -> float:
    return 1.0 - (1.0 - t) ** 3


def ease_in_cubic(t: float) -> float:
    return t ** 3


def lerp(a: float, b: float, t: float) -> float:
    return a + (b - a) * t


def get_frame_pose(frame: int):
    """
    返回每一帧的 3D 姿态参数与特效曲线：
    - phase: 阶段名称 (idle / raise / charge / cast / recover)
    - pitch_deg: 绕 Y 轴俯仰角（在相机正面看即左右挥动：负值=向后左抬起，正值=向前右挥出）
    - roll_deg: 绕 X 轴微倾（向镜头或远离镜头，产生真实 3D 透视变化）
    - yaw_deg: 绕法杖自身 Z 轴旋转（展示枯木托架立体感）
    - offset: (dx, dy, dz) 握持点微移
    - gem_lift: 宝石相对法杖轴向额外悬浮高度
    - gem_spin_deg: 宝石自转角度（露出不同切面）
    - charge: 蓄力强度 0..1
    - flash: 释放闪光强度 0..1
    """
    # 0..3: 待机微息 (4帧)
    if frame <= 3:
        t = frame / 3.0
        breath = math.sin(t * math.pi)
        return {
            "phase": "idle",
            "pitch_deg": -10.0 - 2.0 * breath,
            "roll_deg": 4.0,
            "yaw_deg": -14.0 + 4.0 * breath,
            "offset": (-0.04, 0.0, 0.02 * breath),
            "gem_lift": 0.008 * breath,
            "gem_spin_deg": frame * 6.0,
            "charge": 0.06 + 0.04 * breath,
            "flash": 0.0,
        }

    # 4..7: 抬杖预备 (Anticipation, 4帧)
    if frame <= 7:
        t = (frame - 3) / 4.0
        # 帧4轻微下沉蓄势，帧5-7拉高后仰
        dip = math.sin(min(t * 2.0, 1.0) * math.pi) * -0.05 if t < 0.5 else 0.0
        et = ease_in_out(t)
        return {
            "phase": "raise",
            "pitch_deg": lerp(-10.0, -28.0, et),
            "roll_deg": lerp(4.0, -9.0, et),
            "yaw_deg": lerp(-14.0, 22.0, et),
            "offset": (lerp(-0.04, -0.14, et), 0.0, lerp(0.0, 0.08, et) + dip),
            "gem_lift": lerp(0.0, 0.035, et),
            "gem_spin_deg": 18.0 + et * 42.0,
            "charge": lerp(0.10, 0.42, et),
            "flash": 0.0,
        }

    # 8..13: 蓄力充能 (Charge, 6帧)
    if frame <= 13:
        t = (frame - 7) / 6.0
        et = ease_out_cubic(t)
        tremor = math.sin(frame * 2.7) * 0.014 * (0.3 + 0.7 * t)
        return {
            "phase": "charge",
            "pitch_deg": lerp(-28.0, -33.0, et) + math.sin(frame * 3.1) * 1.4,
            "roll_deg": lerp(-9.0, -13.0, et),
            "yaw_deg": lerp(22.0, 34.0, et),
            "offset": (lerp(-0.14, -0.17, et) + tremor, 0.0, lerp(0.08, 0.12, et) + abs(tremor) * 0.5),
            "gem_lift": lerp(0.035, 0.075, et) + math.sin(frame * 2.1) * 0.008,
            "gem_spin_deg": 60.0 + t * 145.0,
            "charge": lerp(0.45, 1.0, et),
            "flash": 0.15 if frame == 13 else 0.0,
        }

    # 14..16: 挥出释放 (Cast / Swing, 3帧高爆发)
    if frame == 14:
        return {
            "phase": "cast",
            "pitch_deg": 12.0,
            "roll_deg": 10.0,
            "yaw_deg": -8.0,
            "offset": (0.08, -0.05, 0.04),
            "gem_lift": 0.050,
            "gem_spin_deg": 245.0,
            "charge": 1.0,
            "flash": 0.72,
        }
    if frame == 15:
        return {
            "phase": "cast",
            "pitch_deg": 44.0,
            "roll_deg": 18.0,
            "yaw_deg": -28.0,
            "offset": (0.20, -0.08, -0.04),
            "gem_lift": 0.028,
            "gem_spin_deg": 295.0,
            "charge": 0.95,
            "flash": 1.0,
        }
    if frame == 16:
        return {
            "phase": "cast",
            "pitch_deg": 48.0,
            "roll_deg": 15.0,
            "yaw_deg": -32.0,
            "offset": (0.22, -0.06, -0.07),
            "gem_lift": 0.012,
            "gem_spin_deg": 325.0,
            "charge": 0.65,
            "flash": 0.45,
        }

    # 17..23: 惯性收回 (Recovery, 7帧)
    t = (frame - 16) / 7.0
    et = ease_in_out(t)
    # 轻微回弹阻尼
    overshoot = math.sin(t * math.pi) * -3.5
    return {
        "phase": "recover",
        "pitch_deg": lerp(48.0, -10.0, et) + overshoot,
        "roll_deg": lerp(15.0, 4.0, et),
        "yaw_deg": lerp(-32.0, -14.0, et),
        "offset": (lerp(0.22, -0.04, et), lerp(-0.06, 0.0, et), lerp(-0.07, 0.0, et)),
        "gem_lift": lerp(0.012, 0.0, et),
        "gem_spin_deg": lerp(325.0, 360.0, et),
        "charge": lerp(0.55, 0.06, ease_out_cubic(t)),
        "flash": max(0.0, 0.22 * (1.0 - t * 2.5)),
    }


def setup_rig_and_scene():
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_EEVEE"
    scene.render.resolution_x = RENDER_SIZE
    scene.render.resolution_y = RENDER_SIZE
    scene.render.resolution_percentage = 100
    scene.render.film_transparent = True
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"
    scene.render.image_settings.color_depth = "8"
    scene.render.filter_size = 0.75  # 保持锐利边缘

    # 使用 Standard 色彩管理，防止 AgX/Filmic 压灰像素风饱和度
    scene.view_settings.view_transform = "Standard"
    scene.view_settings.look = "None"
    scene.view_settings.exposure = 0.0

    # 关闭所有已有相机/灯光以免干扰
    for obj in list(bpy.data.objects):
        if obj.type in ("CAMERA", "LIGHT"):
            bpy.data.objects.remove(obj, do_unlink=True)

    # 创建动画控制父级（绝不破坏原有物体的相对位置）
    staff_rig = bpy.data.objects.new("StaffRig", None)
    staff_rig.empty_display_type = "PLAIN_AXES"
    staff_rig.location = PIVOT_POS.copy()
    scene.collection.objects.link(staff_rig)

    gem_rig = bpy.data.objects.new("GemRig", None)
    gem_rig.empty_display_type = "SPHERE"
    gem_rig.empty_display_size = 0.12
    gem_rig.location = GEM_CENTER.copy()
    scene.collection.objects.link(gem_rig)

    # 必须先刷新 depsgraph/view_layer，确保 matrix_world 包含刚设置的 location！
    bpy.context.view_layer.update()

    # 保持世界矩阵挂父级
    def parent_keep_world(child, parent):
        world_mat = child.matrix_world.copy()
        child.parent = parent
        child.matrix_parent_inverse = parent.matrix_world.inverted()
        child.matrix_world = world_mat
        bpy.context.view_layer.update()

    parent_keep_world(gem_rig, staff_rig)
    for name in WOOD_NAMES:
        parent_keep_world(bpy.data.objects[name], staff_rig)
    parent_keep_world(bpy.data.objects[GEM_NAME], gem_rig)

    # 写入 24 帧关键帧，保存为可编辑的 staff_anim.blend
    scene.frame_start = 0
    scene.frame_end = FRAME_COUNT - 1
    scene.render.fps = 14

    gem_base_local = gem_rig.location.copy()
    for f in range(FRAME_COUNT):
        pose = get_frame_pose(f)
        dx, dy, dz = pose["offset"]
        staff_rig.location = PIVOT_POS + mathutils.Vector((dx, dy, dz))
        staff_rig.rotation_mode = "XYZ"
        staff_rig.rotation_euler = (
            math.radians(pose["roll_deg"]),
            math.radians(pose["pitch_deg"]),
            math.radians(pose["yaw_deg"]),
        )
        staff_rig.keyframe_insert(data_path="location", frame=f)
        staff_rig.keyframe_insert(data_path="rotation_euler", frame=f)

        gem_rig.location = gem_base_local + mathutils.Vector((0.0, 0.0, pose["gem_lift"]))
        gem_rig.rotation_mode = "XYZ"
        gem_rig.rotation_euler = (0.0, 0.0, math.radians(pose["gem_spin_deg"]))
        gem_rig.keyframe_insert(data_path="location", frame=f)
        gem_rig.keyframe_insert(data_path="rotation_euler", frame=f)

    # 设置正交相机（微俯视 12°，完整居中覆盖抬杖与挥出全弧线）
    cam_data = bpy.data.cameras.new("PixelCam")
    cam_data.type = "ORTHO"
    cam_data.ortho_scale = 2.85
    cam_data.clip_start = 0.1
    cam_data.clip_end = 50.0
    cam_obj = bpy.data.objects.new("PixelCam", cam_data)
    scene.collection.objects.link(cam_obj)
    target = mathutils.Vector((0.05, 0.0, 1.18))
    cam_pos = target + mathutils.Vector((0.0, -5.2, 1.05))
    cam_obj.location = cam_pos
    direction = target - cam_pos
    cam_obj.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()
    scene.camera = cam_obj

    # 清晰的高对比三点布光（强调大体积，还原枯木灰白与暖褐木皮层次）
    def add_sun(name, energy, color, rot_deg):
        ldata = bpy.data.lights.new(name, type="SUN")
        ldata.energy = energy
        ldata.color = color
        lobj = bpy.data.objects.new(name, ldata)
        lobj.rotation_euler = tuple(math.radians(a) for a in rot_deg)
        scene.collection.objects.link(lobj)
        return lobj

    add_sun("KeySun", 5.2, (1.0, 0.96, 0.90), (40.0, -18.0, -32.0))
    add_sun("FillSun", 1.75, (0.76, 0.80, 1.0), (55.0, 25.0, 135.0))
    add_sun("RimSun", 2.1, (0.96, 0.88, 1.0), (22.0, 15.0, 175.0))

    # 弱环境光，防止暗面死黑
    if scene.world is None:
        scene.world = bpy.data.worlds.new("PixelWorld")
    scene.world.use_nodes = True
    bg = scene.world.node_tree.nodes.get("Background")
    if bg:
        bg.inputs[0].default_value = (0.14, 0.12, 0.18, 1.0)
        bg.inputs[1].default_value = 0.55

    # 保存可编辑动画工程（不覆盖 staff.blend）
    anim_blend_path = os.path.join(WORK_3D_DIR, "staff_anim.blend")
    bpy.ops.wm.save_as_mainfile(filepath=anim_blend_path)
    print("Saved editable animation blend:", anim_blend_path)
    return staff_rig, gem_rig, cam_obj


def make_holdout_mat():
    mat = bpy.data.materials.new("__HoldoutMat")
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    ho = nt.nodes.new("ShaderNodeHoldout")
    nt.links.new(ho.outputs[0], out.inputs[0])
    return mat


def make_gem_data_mat():
    """
    输出宝石切面数据到 RGBA（作为 Emission 输出，确保数值精准不受曝光压制）：
    - R: 1.0 (宝石可见遮罩)
    - G: 切面明暗阶梯 (基于平直切面法线与主光/辅光点积，形成鲜明的多面亮度差异)
    - B: 棱线/菲涅尔与底部内反射高亮权重
    """
    mat = bpy.data.materials.new("__GemDataMat")
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()

    out = nt.nodes.new("ShaderNodeOutputMaterial")
    emit = nt.nodes.new("ShaderNodeEmission")
    comb = nt.nodes.new("ShaderNodeCombineColor")
    geom = nt.nodes.new("ShaderNodeNewGeometry")

    # 主切面光方向 (左上方)
    dot_main = nt.nodes.new("ShaderNodeVectorMath")
    dot_main.operation = "DOT_PRODUCT"
    dot_main.inputs[1].default_value = (-0.52, -0.58, 0.63)
    nt.links.new(geom.outputs["Normal"], dot_main.inputs[0])

    # 次切面光方向 (右下方内反射模拟)
    dot_bot = nt.nodes.new("ShaderNodeVectorMath")
    dot_bot.operation = "DOT_PRODUCT"
    dot_bot.inputs[1].default_value = (0.35, -0.45, -0.82)
    nt.links.new(geom.outputs["Normal"], dot_bot.inputs[0])

    # 切面主明暗 G: 拉开暗背光面与亮受光面的鲜明对比，不糊成白紫一片
    map_g = nt.nodes.new("ShaderNodeMapRange")
    map_g.clamp = True
    map_g.inputs["From Min"].default_value = -0.65
    map_g.inputs["From Max"].default_value = 0.92
    map_g.inputs["To Min"].default_value = 0.04
    map_g.inputs["To Max"].default_value = 0.84
    nt.links.new(dot_main.outputs["Value"], map_g.inputs["Value"])

    # 右下方内反射切面（仅底部朝下切面有明亮折射，不污染上方暗面）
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

    # 棱线与高光热点 B: 克制的 Fresnel 边缘 + 仅极亮主切面 + 底部内反射热点
    lw = nt.nodes.new("ShaderNodeLayerWeight")
    lw.inputs["Blend"].default_value = 0.28

    fresnel_pow = nt.nodes.new("ShaderNodeMath")
    fresnel_pow.operation = "POWER"
    fresnel_pow.inputs[1].default_value = 3.2
    nt.links.new(lw.outputs["Facing"], fresnel_pow.inputs[0])

    # 高光切面（仅正对主光的最亮切面）
    spec_range = nt.nodes.new("ShaderNodeMapRange")
    spec_range.clamp = True
    spec_range.inputs["From Min"].default_value = 0.78
    spec_range.inputs["From Max"].default_value = 0.98
    spec_range.inputs["To Min"].default_value = 0.0
    spec_range.inputs["To Max"].default_value = 0.88
    nt.links.new(dot_main.outputs["Value"], spec_range.inputs["Value"])

    # 底部内反射热点
    inner_range = nt.nodes.new("ShaderNodeMapRange")
    inner_range.clamp = True
    inner_range.inputs["From Min"].default_value = 0.60
    inner_range.inputs["From Max"].default_value = 0.94
    inner_range.inputs["To Min"].default_value = 0.0
    inner_range.inputs["To Max"].default_value = 0.75
    nt.links.new(dot_bot.outputs["Value"], inner_range.inputs["Value"])

    max_b1 = nt.nodes.new("ShaderNodeMath")
    max_b1.operation = "MAXIMUM"
    nt.links.new(spec_range.outputs["Result"], max_b1.inputs[0])
    nt.links.new(inner_range.outputs["Result"], max_b1.inputs[1])

    add_b = nt.nodes.new("ShaderNodeMath")
    add_b.operation = "ADD"
    add_b.use_clamp = True
    nt.links.new(max_b1.outputs["Value"], add_b.inputs[0])
    mul_f = nt.nodes.new("ShaderNodeMath")
    mul_f.operation = "MULTIPLY"
    mul_f.inputs[1].default_value = 0.48
    nt.links.new(fresnel_pow.outputs["Value"], mul_f.inputs[0])
    nt.links.new(mul_f.outputs["Value"], add_b.inputs[1])

    comb.inputs["Red"].default_value = 1.0
    nt.links.new(add_g.outputs["Value"], comb.inputs["Green"])
    nt.links.new(add_b.outputs["Value"], comb.inputs["Blue"])

    nt.links.new(comb.outputs["Color"], emit.inputs["Color"])
    emit.inputs["Strength"].default_value = 1.0
    nt.links.new(emit.outputs["Emission"], out.inputs["Surface"])
    return mat


def make_wood_bounce_mat():
    """
    计算枯木靠近宝石内侧的受紫光反射权重：
    通过动态更新 gem_center_node 的世界位置，在木质表面输出径向衰减 + 朝向宝石权重。
    """
    mat = bpy.data.materials.new("__WoodBounceMat")
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()

    out = nt.nodes.new("ShaderNodeOutputMaterial")
    emit = nt.nodes.new("ShaderNodeEmission")
    geom = nt.nodes.new("ShaderNodeNewGeometry")

    gem_pos_node = nt.nodes.new("ShaderNodeCombineXYZ")
    gem_pos_node.name = "GemWorldPos"

    # vec = gem_pos - surface_pos
    sub = nt.nodes.new("ShaderNodeVectorMath")
    sub.operation = "SUBTRACT"
    nt.links.new(gem_pos_node.outputs["Vector"], sub.inputs[0])
    nt.links.new(geom.outputs["Position"], sub.inputs[1])

    dist = nt.nodes.new("ShaderNodeVectorMath")
    dist.operation = "LENGTH"
    nt.links.new(sub.outputs["Vector"], dist.inputs[0])

    # 距离衰减: 0.08m -> 0.0, 0.48m -> 1.0，再 1.0 - x 得到绝对精准的距离反比权重
    dist_map = nt.nodes.new("ShaderNodeMapRange")
    dist_map.clamp = True
    dist_map.inputs["From Min"].default_value = 0.08
    dist_map.inputs["From Max"].default_value = 0.48
    dist_map.inputs["To Min"].default_value = 0.0
    dist_map.inputs["To Max"].default_value = 1.0
    nt.links.new(dist.outputs["Value"], dist_map.inputs["Value"])

    dist_inv = nt.nodes.new("ShaderNodeMath")
    dist_inv.operation = "SUBTRACT"
    dist_inv.use_clamp = True
    dist_inv.inputs[0].default_value = 1.0
    nt.links.new(dist_map.outputs["Result"], dist_inv.inputs[1])

    # 朝向宝石权重: dot(normal, normalize(gem_pos - pos))
    norm_dir = nt.nodes.new("ShaderNodeVectorMath")
    norm_dir.operation = "NORMALIZE"
    nt.links.new(sub.outputs["Vector"], norm_dir.inputs[0])

    dot_face = nt.nodes.new("ShaderNodeVectorMath")
    dot_face.operation = "DOT_PRODUCT"
    nt.links.new(geom.outputs["Normal"], dot_face.inputs[0])
    nt.links.new(norm_dir.outputs["Vector"], dot_face.inputs[1])

    face_map = nt.nodes.new("ShaderNodeMapRange")
    face_map.clamp = True
    face_map.inputs["From Min"].default_value = -0.2
    face_map.inputs["From Max"].default_value = 0.85
    face_map.inputs["To Min"].default_value = 0.20
    face_map.inputs["To Max"].default_value = 1.0
    nt.links.new(dot_face.outputs["Value"], face_map.inputs["Value"])

    mul = nt.nodes.new("ShaderNodeMath")
    mul.operation = "MULTIPLY"
    mul.use_clamp = True
    nt.links.new(dist_inv.outputs["Value"], mul.inputs[0])
    nt.links.new(face_map.outputs["Result"], mul.inputs[1])

    nt.links.new(mul.outputs["Value"], emit.inputs["Color"])
    emit.inputs["Strength"].default_value = 1.0
    nt.links.new(emit.outputs["Emission"], out.inputs["Surface"])
    return mat, gem_pos_node


def load_png_as_rgba(filepath: str) -> np.ndarray:
    img = bpy.data.images.load(filepath, check_existing=False)
    w, h = img.size
    arr = np.array(img.pixels[:], dtype=np.float32).reshape((h, w, 4))
    bpy.data.images.remove(img)
    # Blender image pixels are bottom-to-top; flip to top-to-bottom for processing
    return np.flipud(arr)


def save_rgba_as_png(arr_top_down: np.ndarray, filepath: str):
    h, w, _ = arr_top_down.shape
    img = bpy.data.images.new("__out", width=w, height=h, alpha=True)
    flipped = np.flipud(np.clip(arr_top_down, 0.0, 1.0)).astype(np.float32)
    img.pixels.foreach_set(flipped.ravel())
    img.filepath_raw = filepath
    img.file_format = "PNG"
    img.save()
    bpy.data.images.remove(img)


# 精选暖枯木/灰褐像素调色板 (sRGB 0..1, 还原灰白枯根与暖褐木皮的清晰体积)
WOOD_PALETTE = np.array(
    [
        [0.18, 0.14, 0.19],  # 深影紫褐
        [0.27, 0.22, 0.24],  # 暗灰褐
        [0.36, 0.29, 0.28],  # 深木褐
        [0.46, 0.37, 0.33],  # 中暗枯木
        [0.56, 0.46, 0.40],  # 中调暖木褐
        [0.65, 0.56, 0.49],  # 浅棕枯根
        [0.73, 0.67, 0.60],  # 浅灰枯根
        [0.82, 0.77, 0.70],  # 亮灰白枯木
        [0.90, 0.85, 0.78],  # 枯木高光
    ],
    dtype=np.float32,
)

# 精选紫水晶切面像素调色板 (保留清晰切面色阶与通透度)
GEM_PALETTE = np.array(
    [
        [0.18, 0.07, 0.34],  # 0: 最暗背光切面 (深靛紫)
        [0.31, 0.12, 0.54],  # 1: 阴影切面 (皇室紫)
        [0.46, 0.21, 0.76],  # 2: 中调切面 (浓郁紫罗兰)
        [0.60, 0.34, 0.89],  # 3: 次亮切面 (明亮紫晶)
        [0.73, 0.50, 0.96],  # 4: 亮受光切面 (薰衣草紫)
        [0.85, 0.69, 1.00],  # 5: 折射亮面 (通透浅丁香)
        [0.96, 0.90, 1.00],  # 6: 棱线/镜面高光 (晶亮粉白)
    ],
    dtype=np.float32,
)

OUTLINE_COLOR = np.array([0.10, 0.07, 0.14, 1.0], dtype=np.float32)


def smooth_masked_rgb(rgb: np.ndarray, alpha: np.ndarray) -> np.ndarray:
    """在前景掩码内做 3x3 加权平滑，消除 Megascans 照片扫描高频噪点。"""
    h, w, _ = rgb.shape
    acc = np.zeros_like(rgb)
    wsum = np.zeros((h, w, 1), dtype=np.float32)
    mask = (alpha > 0.35).astype(np.float32)[:, :, None]
    weights = [(0, 0, 2.0), (-1, 0, 1.0), (1, 0, 1.0), (0, -1, 1.0), (0, 1, 1.0)]
    for dy, dx, wt in weights:
        shifted_rgb = np.roll(np.roll(rgb, dy, axis=0), dx, axis=1)
        shifted_m = np.roll(np.roll(mask, dy, axis=0), dx, axis=1)
        acc += shifted_rgb * shifted_m * wt
        wsum += shifted_m * wt
    return np.where(wsum > 1e-4, acc / np.maximum(wsum, 1e-4), rgb)


def stylize_frame(wood_hi: np.ndarray, gem_data_hi: np.ndarray, bounce_hi: np.ndarray):
    """
    将 256x256 超采样多通道合成为 128x128 像素风 Albedo 与 Data 图：
    - 木质去噪 + 覆盖率硬边 + 细杆防断裂 + 9 阶暖枯木调色板
    - 宝石按切面分级映射到 7 阶紫水晶色板 + 锐利棱线提取
    - 自动添加 1px 像素风深紫褐轮廓描边
    """
    # 1. 木质平滑去噪 (256x256)
    wood_rgb_smooth = smooth_masked_rgb(wood_hi[:, :, :3], wood_hi[:, :, 3])
    wood_a_hi = wood_hi[:, :, 3]

    # 2x2 块降采样到 128x128
    def block_2x2(arr):
        return arr.reshape(OUT_SIZE, SS, OUT_SIZE, SS, -1).transpose(0, 2, 1, 3, 4)

    wood_a_blocks = wood_a_hi.reshape(OUT_SIZE, SS, OUT_SIZE, SS)
    wood_cov = wood_a_blocks.mean(axis=(1, 3))
    wood_max_cov = wood_a_blocks.max(axis=(1, 3))
    # 保护细杆：只要覆盖率 >= 0.32 或 2x2 中有强命中 (>= 0.85) 就保留实心像素
    wood_mask = (wood_cov >= 0.32) | (wood_max_cov >= 0.85)

    w_rgb_blk = block_2x2(wood_rgb_smooth)
    w_a_blk = block_2x2(wood_a_hi[:, :, None])
    w_denom = np.maximum(w_a_blk.sum(axis=(2, 3)), 1e-5)
    wood_rgb_lo = (w_rgb_blk * w_a_blk).sum(axis=(2, 3)) / w_denom

    # 提升一点明度对比并映射到枯木调色板
    luma = 0.299 * wood_rgb_lo[:, :, 0] + 0.587 * wood_rgb_lo[:, :, 1] + 0.114 * wood_rgb_lo[:, :, 2]
    luma_adj = np.clip((luma - 0.05) * 1.48, 0.0, 1.0)
    idx = np.clip(np.round(luma_adj * (len(WOOD_PALETTE) - 1)).astype(np.int32), 0, len(WOOD_PALETTE) - 1)
    wood_pal = WOOD_PALETTE[idx]
    wood_stylized = np.clip(wood_pal * 0.74 + wood_rgb_lo * 0.26, 0.0, 1.0)
    wood_stylized = np.round(wood_stylized * 24.0) / 24.0

    # 2. 枯木紫光反射权重 (256 -> 128)
    bounce_lo = bounce_hi[:, :, 0].reshape(OUT_SIZE, SS, OUT_SIZE, SS).max(axis=(1, 3))
    bounce_lo = np.where(wood_mask, np.clip(bounce_lo, 0.0, 1.0), 0.0)

    # 3. 宝石切面与遮挡处理 (256 -> 128)
    gem_a_blocks = gem_data_hi[:, :, 3].reshape(OUT_SIZE, SS, OUT_SIZE, SS)
    gem_cov = gem_a_blocks.mean(axis=(1, 3))
    gem_mask = gem_cov >= 0.35

    # 用 max/主导采样保持切面边界锐利不糊
    gem_g_hi = gem_data_hi[:, :, 1]
    gem_b_hi = gem_data_hi[:, :, 2]
    # 在 2x2 中取可见像素的中值/均值（保持切面平整）
    g_blk = gem_g_hi.reshape(OUT_SIZE, SS, OUT_SIZE, SS)
    b_blk = gem_b_hi.reshape(OUT_SIZE, SS, OUT_SIZE, SS)
    ga_blk = (gem_a_blocks > 0.5).astype(np.float32)
    ga_sum = np.maximum(ga_blk.sum(axis=(1, 3)), 1.0)
    gem_facet = (g_blk * ga_blk).sum(axis=(1, 3)) / ga_sum
    gem_hot = (b_blk * ga_blk).max(axis=(1, 3))

    # 切面棱线检测：同一宝石内相邻像素的 facet 差值较大处，就是真实的切面棱线！
    facet_pad = np.pad(gem_facet, 1, mode="edge")
    mask_pad = np.pad(gem_mask, 1, mode="constant", constant_values=False)
    diff_x = np.abs(facet_pad[1:-1, 2:] - facet_pad[1:-1, 1:-1]) * (mask_pad[1:-1, 2:] & gem_mask)
    diff_y = np.abs(facet_pad[2:, 1:-1] - facet_pad[1:-1, 1:-1]) * (mask_pad[2:, 1:-1] & gem_mask)
    ridge = np.clip((np.maximum(diff_x, diff_y) - 0.11) * 4.5, 0.0, 1.0)

    # 组合宝石棱线与内反射热点到 B 通道
    gem_b_out = np.where(gem_mask, np.clip(np.maximum(gem_hot, ridge * 0.9), 0.0, 1.0), 0.0)

    # 将宝石切面量化为 7 阶紫水晶色块（不糊成平色！）
    facet_quant = np.clip(np.round(gem_facet * 5.0) / 5.0, 0.0, 1.0)
    gem_level = np.clip(np.round(facet_quant * 5.0).astype(np.int32), 0, 5)
    # 强棱线或极亮点升一阶到最高晶亮色
    gem_level = np.where(gem_b_out > 0.72, np.minimum(gem_level + 1, 6), gem_level)
    gem_color = GEM_PALETTE[gem_level]

    # 4. 合成 Albedo（宝石已通过 Holdout 挖掉被前方枯根遮挡的区域，直接覆盖在木质之上即可）
    albedo = np.zeros((OUT_SIZE, OUT_SIZE, 4), dtype=np.float32)
    albedo[wood_mask, :3] = wood_stylized[wood_mask]
    albedo[wood_mask, 3] = 1.0

    albedo[gem_mask, :3] = gem_color[gem_mask]
    albedo[gem_mask, 3] = 1.0

    # 5. 1px 像素风深紫褐轮廓描边（4-邻域外描边，清晰干净）
    solid = albedo[:, :, 3] > 0.5
    dilated = solid.copy()
    dilated[1:, :] |= solid[:-1, :]
    dilated[:-1, :] |= solid[1:, :]
    dilated[:, 1:] |= solid[:, :-1]
    dilated[:, :-1] |= solid[:, 1:]
    outline = dilated & (~solid)
    albedo[outline] = OUTLINE_COLOR

    # 6. 组装多通道 Shader 控制图 (staff_data.png)
    # R = 宝石可见遮罩, G = 切面明暗阶梯, B = 棱线/内反射热点, A = 枯木受紫光反射权重
    # 注意：PNG 的 A=0 时部分软件/预乘会清零 RGB，所以这里我们让非空像素保持可见编码：
    # 改为 RGBA 独立存储，A 通道在非木质区给 0.004 防止 PNG 编码丢弃 RGB，Shader 里做阈值处理
    data = np.zeros((OUT_SIZE, OUT_SIZE, 4), dtype=np.float32)
    data[:, :, 0] = gem_mask.astype(np.float32)
    data[:, :, 1] = np.where(gem_mask, facet_quant, 0.0)
    data[:, :, 2] = gem_b_out
    # 只有在纯木质区（非宝石）写入木质紫光反光权重；宝石区写入 1.0 避免 A=0 丢 RGB！
    data[:, :, 3] = np.where(gem_mask, 1.0, np.where(wood_mask, np.clip(bounce_lo, 0.02, 0.98), 0.0))

    return albedo, data


def run_bake():
    staff_rig, gem_rig, cam_obj = setup_rig_and_scene()
    scene = bpy.context.scene
    depsgraph = bpy.context.evaluated_depsgraph_get()

    wood_objs = [bpy.data.objects[n] for n in WOOD_NAMES]
    gem_obj = bpy.data.objects[GEM_NAME]

    # 备份原始材质槽
    orig_mats = {}
    for obj in wood_objs + [gem_obj]:
        orig_mats[obj.name] = [slot.material for slot in obj.material_slots]

    holdout_mat = make_holdout_mat()
    gem_data_mat = make_gem_data_mat()
    wood_bounce_mat, gem_pos_node = make_wood_bounce_mat()

    def set_mat_override(objs, mat):
        for obj in objs:
            for i in range(len(obj.material_slots)):
                obj.material_slots[i].material = mat

    def restore_mats(objs):
        for obj in objs:
            for i, m in enumerate(orig_mats[obj.name]):
                obj.material_slots[i].material = m

    sheet_albedo = np.zeros((ROWS * OUT_SIZE, COLS * OUT_SIZE, 4), dtype=np.float32)
    sheet_data = np.zeros((ROWS * OUT_SIZE, COLS * OUT_SIZE, 4), dtype=np.float32)
    meta_frames = []

    with tempfile.TemporaryDirectory() as tmpdir:
        tmp_wood = os.path.join(tmpdir, "wood.png")
        tmp_gem = os.path.join(tmpdir, "gem.png")
        tmp_bounce = os.path.join(tmpdir, "bounce.png")

        for f in range(FRAME_COUNT):
            scene.frame_set(f)
            depsgraph.update()
            pose = get_frame_pose(f)

            # 计算宝石当前世界中心与 2D 像素坐标
            gem_world = gem_rig.matrix_world.translation.copy()
            ndc = world_to_camera_view(scene, cam_obj, gem_world)
            gem_px_x = ndc.x * OUT_SIZE
            gem_px_y = (1.0 - ndc.y) * OUT_SIZE

            # --- Pass A: 木质本体 ---
            restore_mats(wood_objs)
            gem_obj.hide_render = True
            for w in wood_objs:
                w.hide_render = False
            scene.render.filepath = tmp_wood
            bpy.ops.render.render(write_still=True)
            wood_hi = load_png_as_rgba(tmp_wood)

            # --- Pass B: 宝石切面数据 (木质设为 Holdout 精准遮挡) ---
            set_mat_override(wood_objs, holdout_mat)
            set_mat_override([gem_obj], gem_data_mat)
            gem_obj.hide_render = False
            scene.render.filepath = tmp_gem
            bpy.ops.render.render(write_still=True)
            gem_data_hi = load_png_as_rgba(tmp_gem)

            # --- Pass C: 枯木受宝石紫光反射权重 ---
            gem_pos_node.inputs["X"].default_value = gem_world.x
            gem_pos_node.inputs["Y"].default_value = gem_world.y
            gem_pos_node.inputs["Z"].default_value = gem_world.z
            gem_obj.hide_render = True
            set_mat_override(wood_objs, wood_bounce_mat)
            scene.render.filepath = tmp_bounce
            bpy.ops.render.render(write_still=True)
            bounce_hi = load_png_as_rgba(tmp_bounce)

            albedo_lo, data_lo = stylize_frame(wood_hi, gem_data_hi, bounce_hi)

            # 自动边界裁切检查
            ys, xs = np.where(albedo_lo[:, :, 3] > 0.5)
            clipped = (xs.min() <= 1 or xs.max() >= OUT_SIZE - 2 or ys.min() <= 1 or ys.max() >= OUT_SIZE - 2) if len(xs) else True

            row = f // COLS
            col = f % COLS
            y0, y1 = row * OUT_SIZE, (row + 1) * OUT_SIZE
            x0, x1 = col * OUT_SIZE, (col + 1) * OUT_SIZE
            sheet_albedo[y0:y1, x0:x1] = albedo_lo
            sheet_data[y0:y1, x0:x1] = data_lo

            meta_frames.append(
                {
                    "frame": f,
                    "phase": pose["phase"],
                    "gem_px": [round(gem_px_x, 2), round(gem_px_y, 2)],
                    "charge": round(pose["charge"], 3),
                    "flash": round(pose["flash"], 3),
                    "pitch_deg": round(pose["pitch_deg"], 2),
                }
            )
            print(
                f"Baked frame {f:02d}/{FRAME_COUNT - 1} [{pose['phase']:7s}] "
                f"gem_px=({gem_px_x:.1f}, {gem_px_y:.1f}) bbox=({xs.min()},{ys.min()})-({xs.max()},{ys.max()}) "
                f"{'CLIPPED!' if clipped else 'ok'}"
            )

    # 恢复原材质以免干扰任何后续操作
    restore_mats(wood_objs + [gem_obj])
    gem_obj.hide_render = False

    # 导出图集与元数据到 art-work/2d 与 game 预览目录
    albedo_path = os.path.join(WORK_2D_DIR, "staff_albedo.png")
    data_path = os.path.join(WORK_2D_DIR, "staff_data.png")
    meta_path = os.path.join(WORK_2D_DIR, "staff_anim_meta.json")
    contact_path = os.path.join(WORK_2D_DIR, "contact_sheet.png")

    save_rgba_as_png(sheet_albedo, albedo_path)
    save_rgba_as_png(sheet_data, data_path)

    # 生成 2x 放大带暗底的联系表便于直接目视逐帧审阅
    bg = np.array([0.11, 0.12, 0.16, 1.0], dtype=np.float32)
    comp = sheet_albedo[:, :, :3] * sheet_albedo[:, :, 3:4] + bg[:3] * (1.0 - sheet_albedo[:, :, 3:4])
    contact_rgba = np.concatenate([comp, np.ones((comp.shape[0], comp.shape[1], 1), dtype=np.float32)], axis=2)
    # 画 1px 分隔线
    for r in range(1, ROWS):
        contact_rgba[r * OUT_SIZE, :, :3] = [0.24, 0.26, 0.34]
    for c in range(1, COLS):
        contact_rgba[:, c * OUT_SIZE, :3] = [0.24, 0.26, 0.34]
    contact_2x = np.repeat(np.repeat(contact_rgba, 2, axis=0), 2, axis=1)
    save_rgba_as_png(contact_2x, contact_path)

    meta = {
        "frame_count": FRAME_COUNT,
        "cols": COLS,
        "rows": ROWS,
        "frame_size": [OUT_SIZE, OUT_SIZE],
        "fps": 14,
        "ortho_scale": 2.75,
        "source_blend": "art-work/3d/weapons/root-crystal-staff/staff.blend",
        "anim_blend": "art-work/3d/weapons/root-crystal-staff/staff_anim.blend",
        "frames": meta_frames,
    }
    with open(meta_path, "w", encoding="utf-8") as fp:
        json.dump(meta, fp, indent=2, ensure_ascii=False)

    # 同步一份到 Godot 独立预览目录
    for fname in ("staff_albedo.png", "staff_data.png", "staff_anim_meta.json"):
        src = os.path.join(WORK_2D_DIR, fname)
        dst = os.path.join(GAME_PREVIEW_DIR, fname)
        with open(src, "rb") as fsrc, open(dst, "wb") as fdst:
            fdst.write(fsrc.read())

    print("Bake complete! Outputs written to:", WORK_2D_DIR, "and", GAME_PREVIEW_DIR)


if __name__ == "__main__":
    run_bake()
