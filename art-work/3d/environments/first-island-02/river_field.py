"""Bake the exterior river banks and a transverse flow coordinate in native board pixels."""
import sys
from pathlib import Path

import numpy as np
from PIL import Image

width, height = 1024, 640
y, x = np.mgrid[:height, :width] + .5
y -= height / 2
x -= width / 2

# The water enters at upper left, skirts the north tip, and leaves at lower right.
# Each cross-section gives (x, y, half-width normal to the bank).
sections = np.array([
    (-544, -236, 18), (-415, -180, 19), (-329, -151, 17), (-266, -139, 18),
    (-219, -141, 16), (-173, -149, 15), (-124, -155, 14), (-84, -162, 12), (-46, -170, 13),
    (-10, -172, 12), (12, -166, 12), (40, -154, 15), (72, -134, 17),
    (102, -117, 17), (131, -99, 19), (165, -74, 17), (198, -46, 16),
    (224, -16, 16), (242, 15, 20), (260, 44, 17), (285, 75, 15),
    (313, 104, 17), (341, 128, 18), (383, 151, 21), (449, 178, 20),
    (544, 221, 18),
], dtype=float)


def interpolate(values):
    stations = sections[:, 0]
    slope = np.gradient(values, stations)
    i = np.searchsorted(stations, x[:1]) - 1
    length = stations[i + 1] - stations[i]
    t = (x[:1] - stations[i]) / length
    return ((2*t**3 - 3*t**2 + 1) * values[i] + (t**3 - 2*t**2 + t) * length * slope[i]
            + (3*t**2 - 2*t**3) * values[i + 1] + (t**3 - t**2) * length * slope[i + 1])


centre = interpolate(sections[:, 1])
radius = interpolate(sections[:, 2])
across = (y - centre) / np.hypot(1, np.gradient(centre, axis=1))
# Small irregularities follow the bank, including the shallow inside of each bend.
irregularity = (1.55 * np.sin(y * .18 + x * .044) + .9 * np.sin(y * .37 - x * .11)
                + .55 * np.sin(y * .73 + x * .19))
depth = radius - abs(across) + irregularity
wet = depth > 0
distance = np.clip(depth, 0, 24) / 24
bank = np.where(wet, np.clip(.5 + across / (2 * radius), 0, 1), np.clip(-depth / 8, 0, 1))
board = abs(x) / 192 + abs(y) / 144 <= 1
if np.any(depth[board] > -8):
    raise ValueError("The river or its damp bank touches a playable pixel")
out = Path(sys.argv[1])
Image.fromarray(np.rint(np.stack([wet, distance, bank], axis=-1) * 255).astype("uint8")).save(out, optimize=True)
print(f"{out.name}: {wet.sum()} water pixels, {np.min(-depth[board]):.1f} px minimum clearance")
