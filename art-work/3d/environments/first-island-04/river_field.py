"""Bake the two exterior reaches of the fourth mission's A3–H4 river."""
import sys
from pathlib import Path

import numpy as np
from PIL import Image


# In board coordinates, u crosses the left and right edges at -0.5 and 7.5.
# Each station gives u, the centre of the channel on v, and its half-width on v.
upstream = [
    (-32, 8.6, .72), (-14, 7.95, .73), (-9.9, 7.25, .69),
    (-6.4, 6.95, .67), (-4.8, 6.15, .76), (-3.6, 4.43, .84),
    (-2.6, 2.52, .75), (-1.65, 1.32, .50), (-1.14, 1.42, .37),
    (-.80, 1.88, .39), (-.64, 2., .445), (-.5, 2., .455),
]
downstream = [
    (7.5, 3., .455), (7.62, 3., .445), (7.85, 3.32, .36),
    (8.12, 3.65, .36), (8.55, 3.79, .44), (9.35, 3.46, .57),
    (10.45, 2.62, .76), (11.55, 1.95, .66), (12.75, 1.75, .54),
    (14.35, 1.86, .56), (16.35, .89, .76), (18.6, -.66, .69),
    (22., -1.92, .65), (40., -5.2, .74),
]


def profile(stations, u):
    anchors, values, radii = np.asarray(stations).T
    # Hermite interpolation with a horizontal tangent at each change of direction.
    slopes = np.gradient(values, anchors)
    steps = np.diff(values)
    turning_points = np.flatnonzero(steps[:-1] * steps[1:] <= 0) + 1
    slopes[turning_points] = 0
    slopes[0] = slopes[-1] = 0
    index = (np.searchsorted(anchors, u) - 1).clip(0, len(anchors) - 2)
    span = anchors[index + 1] - anchors[index]
    t = ((u - anchors[index]) / span).clip(0, 1)
    a, b = values[index], values[index + 1]
    m, n = slopes[index], slopes[index + 1]
    centre = (2*t**3 - 3*t**2 + 1)*a + (t**3 - 2*t**2 + t)*span*m
    centre += (3*t**2 - 2*t**3)*b + (t**3 - t**2)*span*n
    derivative = 6*t*(1-t)*(b-a)/span + (3*t**2 - 4*t + 1)*m + (3*t**2 - 2*t)*n
    pixels_per_v = 2*24*18 / np.hypot(24*(1-derivative), 18*(1+derivative))
    return centre, np.interp(u, anchors, radii), pixels_per_v


def bake(path):
    height, width = 640, 1024
    y, x = np.mgrid[:height, :width] + .5
    x -= width/2
    y -= height/2
    u = (y/18 + 7 + x/24)/2
    v = (y/18 + 7 - x/24)/2
    field = np.full((height, width, 3), [0, 0, 255], dtype=np.uint8)
    reaches = [(upstream, -.5, 2, u < -.5), (downstream, 7.5, 3, u >= 7.5)]
    for stations, mouth, channel, exterior in reaches:
        centre, radius, scale = profile(stations, u)
        rough = 1.05*np.sin(.18*y + .044*x) + .65*np.sin(.37*y - .11*x)
        depth = (radius - abs(v-centre))*scale + rough*np.minimum(abs(u-mouth), 1)
        wet = depth > 0
        across = np.clip(.5 + (v-centre)/(2*radius), 0, 1)
        blue = np.where(wet, across, np.clip(-depth/8, 0, 1))
        field[exterior] = np.rint(255*np.stack((wet, np.clip(depth/24, 0, 1), blue), axis=-1)[exterior])
        lip = exterior & (abs(u-mouth) < .04) & wet
        if not lip.any() or not np.all(np.floor(v[lip] + .5) == channel):
            raise ValueError("River must meet exactly the authored water cell at the board edge")
    board = (u >= -.5) & (u < 7.5) & (v >= -.5) & (v < 7.5)
    assert np.all(field[board] == (0, 0, 255))
    Image.fromarray(field).save(path, optimize=True)


if __name__ == "__main__":
    bake(Path(sys.argv[1]))
