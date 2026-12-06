"""Composite the Blender passes into one transparent sprite over the live terrain."""
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter

work = Path(sys.argv[1])
root = Path(__file__).resolve().parents[4]
out = Path(sys.argv[2]) if len(sys.argv) > 2 else root / "game/battle/art/scenery/first_island_01.png"
canopy = Image.open(work / "canopy.png").convert("RGBA")
sun = np.asarray(Image.open(work / "sun.png").convert("L"), dtype=float) / 255
width, height = canopy.size
y, x = np.mgrid[:height, :width]
dx, dy = abs(x + .5 - width / 2), abs(y + .5 - height / 2)
board = dx / 192 + dy / 144 < 1

# A soft edge on the nearest crowns. Board objects are rendered live above this sprite.
edge = np.clip((dy - 113) / 74, 0, 1)
soft = canopy.convert("RGBa").filter(ImageFilter.GaussianBlur(.9))
canopy = Image.composite(soft, canopy.convert("RGBa"), Image.fromarray((edge * 255).astype("uint8"))).convert("RGBA")
if np.any(np.asarray(canopy)[:, :, 3][board] > 8):
    raise ValueError("A tree, rock or fern covers the playable board")

# Pigmented light over transparency preserves dirt, future water and edited terrain.
fade = np.clip(np.minimum((width / 2 - dx) / 84, (height / 2 - dy) / 65), 0, 1)
shade = (1 - sun) * .54 * fade
warm = sun * .13 * fade
alpha = shade + warm
color = (shade[:, :, None] * [24, 40, 59] + warm[:, :, None] * [247, 196, 111])
color /= np.maximum(alpha[:, :, None], 1e-6)
rgba = np.dstack((color, alpha * 255))
lighting = Image.fromarray(np.rint(rgba).astype("uint8"))
Image.alpha_composite(lighting, canopy).save(out, optimize=True)
print(f"{out.name}: {int(board.sum())} board pixels clear of scenery, "
      f"{(sun[board] < .25).mean():.1%} in tree shadow, {(sun[board] > .9).mean():.1%} in direct sun")
