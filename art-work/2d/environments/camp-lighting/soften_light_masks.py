"""保留 edermunizz 原林光的位置和轮廓，给可见光束和点光导出同一张柔边遮罩。"""
from pathlib import Path

from PIL import Image, ImageFilter


layers = Path(__file__).resolve().parents[4] / "game/camp/art/forest_layers"
for name, feather_weight in (("Layer_0004_Lights", 0.28), ("Layer_0007_Lights", 0.45)):
    with Image.open(layers / f"{name}.png") as original:
        alpha = original.convert("RGBA").getchannel("A")
        # 原稿决定亮带的边界。远林混入更多散光，前层保留更清楚的斜向光芯。
        core = alpha.filter(ImageFilter.GaussianBlur((6.0, 2.0)))
        fringe = alpha.filter(ImageFilter.GaussianBlur((21.0, 4.0)))
        feather = Image.blend(core, fringe, 0.32)
        mask = Image.new("RGBA", alpha.size, "white")
        mask.putalpha(Image.blend(alpha, feather, feather_weight))
        mask.save(layers / f"{name}_soft.png", optimize=True)
