"""从原森林图最底下八行提取树根高度差，随场景发布，避免进营地时回读 GPU 贴图。"""
from itertools import groupby
from pathlib import Path

from PIL import Image


layers = Path(__file__).resolve().parents[4] / "game/camp/art/forest_layers"
rows = {"0009_2": 665, "0008_3": 729, "0006_4": 729, "0005_5": 729, "0003_6": 730}
lines = ["[gd_resource type=\"Resource\" format=3]", "", "[resource]"]
for row, baseline in rows.items():
    stem = f"Layer_{row}"
    with Image.open(layers / f"{stem}.png") as image:
        pixels = image.convert("RGBA")
        ends = []
        for x in range(pixels.width):
            for y in range(baseline - 1, baseline - 9, -1):
                r, _, _, alpha = pixels.getpixel((x, y))
                if alpha > 127 and (row != "0009_2" or r == 79):
                    ends.append(y + 1)
                    break
            else:
                ends.append(baseline)
    runs = []
    start = 0
    for height, columns in groupby(ends):
        end = start + sum(1 for _ in columns)
        if height != baseline:
            runs.extend((start, end, height))
        start = end
    if runs:
        lines.append(f"metadata/{stem} = PackedInt32Array({', '.join(map(str, runs))})")

(layers / "tree_root_heights.tres").write_text("\n".join(lines) + "\n", encoding="utf-8")
