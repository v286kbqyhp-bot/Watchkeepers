"""Bake a distance field for the two river mouths in the mission 02 review.

The board region uses the same cell union, edge erosion and projection as
WaterField.build. Continue only its existing mouths outside the north/south edge.
Run with Python, NumPy and Pillow.
"""
import json
import re
from pathlib import Path
import numpy as np
from PIL import Image

OUT = Path(__file__).resolve().parent
ROOT = OUT.parents[3]
config = json.loads((OUT / "layout.json").read_text())
width, height = config["plate"]
level = (ROOT / "game/levels/first_island/02.tres").read_text()
cells = {tuple(map(int, match)) for match in re.findall(
    r'Vector2i\((\d+),\s*(\d+)\):\s*\{[^}]*"surface":\s*"water"', level)}
ghost = {(x, -1) for x, y in cells if y == 0} | {(x, 8) for x, y in cells if y == 7}
assert ghost == {(5, -1), (6, -1), (4, 8), (5, 8)}, "Review mouths no longer match the level"

py, px = np.mgrid[:height, :width]
dx = px + 0.5 - width / 2
dy = py + 0.5 - height / 2
u = 3.5 + (dy / 18 + dx / 24) * .5
v = 3.5 + (dy / 18 - dx / 24) * .5
iu, iv = np.floor(u + .5), np.floor(v + .5)
erosion = .045 + .025 * np.sin((dx + 191.5) * .43 + (dy + 143.5) * .27) + .018 * np.sin((dy + 143.5) * .91 - (dx + 191.5) * .17)
wet = np.zeros((height, width), dtype=bool)
for cx, cy in cells:
    local = (iu == cx) & (iv == cy)
    us, vs = u[local], v[local]
    nearest = np.full(us.shape, 2.)
    for oy in (-1, 0, 1):
        for ox in (-1, 0, 1):
            if (cx + ox, cy + oy) in cells | ghost:
                continue
            distance = np.hypot(np.maximum(abs(us - cx - ox) - .5, 0),
                                np.maximum(abs(vs - cy - oy) - .5, 0))
            nearest = np.minimum(nearest, distance)
    wet[local] = nearest > erosion[local]

for northern in (True, False):
    run = -.5 - v if northern else v - 7.5
    t = np.maximum(run, 0)
    if northern:
        centre = 5.5 + .75 * (1 - np.cos(t * .59)) - .06 * t
    else:
        centre = 4.5 - .57 * t + .42 * (1 - np.cos(t * .74))
    opening = np.minimum(1, t * .8)
    radius = 1.0 + opening * (.25 + .18 * np.sin(t * .8) + .10 * np.sin(t * 1.87))
    wet |= (run >= 0) & (abs(u - centre) < radius - erosion)

def shore_distance(region, limit):
    # Same eight-neighbour chamfer metric as the original water renderer.
    distance = np.where(region, np.float32(limit), np.float32(0))
    for _ in range(limit):
        padded = np.pad(distance, 1, mode="edge")
        for sy, sx in ((0, 1), (2, 1), (1, 0), (1, 2), (0, 0), (0, 2), (2, 0), (2, 2)):
            cost = 1.0 if (sx == 1 or sy == 1) else 2**.5
            np.minimum(distance, padded[sy:sy+height, sx:sx+width] + cost, out=distance)
    return distance

inside = shore_distance(wet, 24)
outside = shore_distance(~wet, 42)
# Store irradiance in the existing water sampler's fourth channel. This keeps
# the seven texture slots the real Compatibility renderer has available.
pitch_scale = np.sin(np.radians(config["pitch"])) / (36 / 48)
sun = Image.open(OUT / "sun.png").convert("L")
sun = sun.transform((width, height), Image.Transform.AFFINE,
                    (1, 0, 0, 0, pitch_scale, (height / 2) * (1 - pitch_scale)),
                    resample=Image.Resampling.BILINEAR)
channels = np.stack((wet, inside / 24, outside / 42, np.asarray(sun) / 255), axis=-1)
Image.fromarray(np.rint(channels * 255).astype(np.uint8)).save(OUT / "river-field.png")
# Test the actual ground footprint at and around each origin, including the tilted trees.
for group, rows in config["groups"].items():
    for name, dx, dy, size, angle in rows:
        x, y = round(width / 2 + dx), round(height / 2 + dy)
        radius = 3 if "Tree" in name or name.startswith("Common") else 1
        if wet[y-radius:y+radius+1,x-radius:x+radius+1].any():
            raise ValueError(f"Water intersects {group}/{name} at {dx}, {dy}")
print("River mouths meet both board edges.", len(cells), "gameplay water cells; all prop origins on land.")
