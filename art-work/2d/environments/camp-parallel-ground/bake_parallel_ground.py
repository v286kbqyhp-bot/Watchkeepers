"""
从仓库原始地面贴图 (game/battle/art/terrain/ground/grass.png, dirt.png, blend_breakup.png)
烘焙严格平行于相机（正交水平对齐、无 45° 旋转、无放射状拉丝畸变）并带纵向透视拉伸的营地地面背景贴图：
1. camp_parallel_ground.png (960x240):
   - X 轴严格平行于相机水平线（消除 45° 等轴测菱形倾斜与单点透视放射拉丝）
   - Y 轴采用正交平视纵向拉伸（远端适度收紧、近端舒展，像素纹理清晰不拉丝）
   - 草地沿用战场纹理，踩实的泥土集中在火盆底下
2. camp_canopy_shadows.png (960x240):
   - 有机树冠叶隙斑驳树影层（无生硬几何斜条纹），在左中景林间营地空地留出自然椭圆形受光区
"""

import os
import bpy
import numpy as np

REPO_ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", "..", ".."))
GROUND_SRC_DIR = os.path.join(REPO_ROOT, "game", "battle", "art", "terrain", "ground")
OUT_DIR = os.path.join(REPO_ROOT, "game", "camp", "art", "ground")
WORK_OUT_DIR = os.path.join(REPO_ROOT, "art-work", "2d", "environments", "camp-parallel-ground")

os.makedirs(OUT_DIR, exist_ok=True)
os.makedirs(WORK_OUT_DIR, exist_ok=True)


def load_rgba(path: str) -> np.ndarray:
    img = bpy.data.images.load(path, check_existing=False)
    w, h = img.size
    arr = np.flipud(np.array(img.pixels[:], dtype=np.float32).reshape((h, w, 4)))
    bpy.data.images.remove(img)
    return arr


def save_rgba(arr: np.ndarray, path: str) -> None:
    h, w, _ = arr.shape
    img = bpy.data.images.new("__camp_ground_out", width=w, height=h, alpha=True)
    flipped = np.flipud(np.clip(arr, 0.0, 1.0)).astype(np.float32)
    img.pixels.foreach_set(flipped.ravel())
    img.filepath_raw = path
    img.file_format = "PNG"
    img.save()
    bpy.data.images.remove(img)


def sample_nearest_repeat(tex: np.ndarray, u: np.ndarray, v: np.ndarray) -> np.ndarray:
    h, w, _ = tex.shape
    ix = np.mod(np.floor(u * w).astype(np.int32), w)
    iy = np.mod(np.floor(v * h).astype(np.int32), h)
    return tex[iy, ix]


def sample_bilinear_repeat(tex: np.ndarray, u: np.ndarray, v: np.ndarray) -> np.ndarray:
    h, w, _ = tex.shape
    fx = u * w - 0.5
    fy = v * h - 0.5
    x0 = np.floor(fx).astype(np.int32)
    y0 = np.floor(fy).astype(np.int32)
    tx = (fx - x0)[..., None]
    ty = (fy - y0)[..., None]
    x1 = np.mod(x0 + 1, w)
    y1 = np.mod(y0 + 1, h)
    x0 = np.mod(x0, w)
    y0 = np.mod(y0, h)
    c00 = tex[y0, x0]
    c10 = tex[y0, x1]
    c01 = tex[y1, x0]
    c11 = tex[y1, x1]
    return (c00 * (1.0 - tx) + c10 * tx) * (1.0 - ty) + (c01 * (1.0 - tx) + c11 * tx) * ty


def smoothstep(edge0: float, edge1: float, x: np.ndarray) -> np.ndarray:
    t = np.clip((x - edge0) / (edge1 - edge0), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def patch_dist(px: np.ndarray, pz: np.ndarray, cx: float, cz: float, rx: float, rz: float) -> np.ndarray:
    return np.sqrt(((px - cx) / rx) ** 2 + ((pz - cz) / rz) ** 2)


def main():
    grass_tex = load_rgba(os.path.join(GROUND_SRC_DIR, "grass.png"))[:, :, :3]
    dirt_tex = load_rgba(os.path.join(GROUND_SRC_DIR, "dirt.png"))[:, :, :3]
    breakup_tex = load_rgba(os.path.join(GROUND_SRC_DIR, "blend_breakup.png"))[:, :, :1]

    # 画布覆盖 CampWorld (640x360 基准) 的 x = -160..800 (宽 960), y = 136..376 (高 240)
    W, H = 960, 240
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)

    world_x = xx - 160.0
    world_y = yy + 136.0
    dy = np.maximum(world_y - 136.0, 0.0)
    t_y = dy / float(H)  # 0.0 (远端林缘) -> 1.0 (近景底边)

    # 严格平行于相机的正交地面网格 + 纵向拉伸：
    # X 方向完全平行于相机（每 28px 为一逻辑格，无 45° 斜切、无放射拉丝）；
    # Y 方向从原顶视平面做柔和纵向透视压缩/拉伸（pow(t_y, 0.76) 让远端林间层次更密、近端纵向舒展，且保持像素笔触完整不拉丝）
    gx = world_x / 28.0
    gz = (t_y ** 0.78) * 11.5

    u = gx / 4.0 + 0.25
    v = gz / 4.0 + 0.15

    breakup = sample_bilinear_repeat(breakup_tex, u * 0.69 + 0.17, v * 0.69 + 0.31)[:, :, 0]
    fine = sample_bilinear_repeat(breakup_tex, u * 1.91 + 0.47, v * 1.91 + 0.09)[:, :, 0]

    wx = gx + (breakup - 0.5) * 0.68
    wz = gz + (fine - 0.5) * 0.58

    # 火盆实际落点 (250, 232)。留下这圈踏实的土，周围让原草地连成一片。
    soil_shape = patch_dist(wx, wz, 250.0 / 28.0, 5.63, 1.02, 0.43)
    soil_weight = (1.0 - smoothstep(0.63, 1.24, soil_shape + (fine - 0.5) * 0.24)) * 0.90

    grass_sample = sample_nearest_repeat(grass_tex, u, v)
    grass_base = np.median(grass_tex, axis=(0, 1))
    grass_rgb = grass_base + (grass_sample - grass_base) * 0.49
    dirt_rgb = sample_nearest_repeat(dirt_tex, u, v)
    tone = sample_bilinear_repeat(breakup_tex, u * 0.31 + 0.53, v * 0.31 + 0.70)[:, :, 0:1]
    grass_mod = grass_rgb * (0.96 + 0.10 * tone)

    terrain_rgb = grass_mod * (1.0 - soil_weight[:, :, None]) + dirt_rgb * soil_weight[:, :, None]

    # 远端地平线暖灰晨雾衔接 + 左中景椭圆形林间营地暖阳受光
    horizon_fog = 1.0 - smoothstep(1.0, 36.0, dy)
    fog_color = np.array([0.58, 0.60, 0.50], dtype=np.float32)

    glade_d = np.sqrt(((world_x - 256.0) / 118.0) ** 2 + ((world_y - 228.0) / 36.0) ** 2)
    glade_sun = (1.0 - smoothstep(0.30, 1.15, glade_d))[:, :, None]

    lit_terrain = terrain_rgb * (1.01 + 0.065 * glade_sun)
    lit_terrain = lit_terrain * (1.0 - horizon_fog[:, :, None] * 0.68) + fog_color * (horizon_fog[:, :, None] * 0.68)

    # 近景自然沉稳压深，衬托近景树干与底部守望者信息栏
    fg_shade = smoothstep(140.0, 236.0, dy)[:, :, None] * 0.22
    lit_terrain *= (1.0 - fg_shade)

    lit_terrain = np.clip(np.round(lit_terrain * 48.0) / 48.0, 0.0, 1.0)
    top_alpha = smoothstep(0.0, 16.0, dy)
    ground_rgba = np.concatenate([lit_terrain, top_alpha[:, :, None]], axis=2)

    out_ground = os.path.join(OUT_DIR, "camp_parallel_ground.png")
    work_ground = os.path.join(WORK_OUT_DIR, "camp_parallel_ground.png")
    save_rgba(ground_rgba, out_ground)
    save_rgba(ground_rgba, work_ground)

    # =========================================================================
    # 2. 有机斑驳林间树冠投影图层 (camp_canopy_shadows.png)
    # =========================================================================
    # 完全采用多尺度有机树叶簇投影（复用 blend_breakup），无任何生硬直线条纹；
    # 四周林荫层叠，左中景椭圆形营地空地通透受光！
    su = np.floor(world_x / 2.0) / 112.0
    sv = np.floor(dy / 2.0) / 68.0
    n_coarse = sample_bilinear_repeat(breakup_tex, su * 0.52 + 0.14, sv * 0.68 + 0.27)[:, :, 0]
    n_mid = sample_bilinear_repeat(breakup_tex, su * 1.15 + 0.63, sv * 1.35 + 0.11)[:, :, 0]
    canopy_mask = n_coarse * 0.82 + n_mid * 0.18
    dapple_alpha = smoothstep(0.34, 0.76, canopy_mask) * 0.13

    # 森林两侧与近景林下阴影略浓，围合出左中景 (x≈256, y≈228) 的椭圆形林间空地
    glade_open = 1.0 - smoothstep(0.45, 1.15, glade_d)
    woods_enclosure = smoothstep(0.75, 1.55, glade_d) * 0.12

    shadow_alpha = (dapple_alpha + woods_enclosure) * (1.0 - glade_open * 0.85)
    shadow_alpha *= smoothstep(6.0, 32.0, dy)
    shadow_alpha = np.clip(np.round(shadow_alpha * 48.0) / 48.0, 0.0, 0.25)

    shadow_rgb = np.broadcast_to(np.array([0.14, 0.11, 0.15], dtype=np.float32), (H, W, 3)).copy()
    shadow_rgba = np.concatenate([shadow_rgb, shadow_alpha[:, :, None]], axis=2)

    out_shadow = os.path.join(OUT_DIR, "camp_canopy_shadows.png")
    work_shadow = os.path.join(WORK_OUT_DIR, "camp_canopy_shadows.png")
    save_rgba(shadow_rgba, out_shadow)
    save_rgba(shadow_rgba, work_shadow)

    print("Baked camp meadow and canopy:", out_ground, out_shadow)


if __name__ == "__main__":
    main()
