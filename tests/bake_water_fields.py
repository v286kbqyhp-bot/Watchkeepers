"""Bake editable pixel masks and two-pass 8-neighbour chamfer distance fields.
Run with --reuse-masks after painting mask-1.png / mask-2.png by hand.
No reference-game pixels are generated or copied here.
"""
import math
import sys
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / 'game/battle/art/terrain/water/fields'
OUT.mkdir(parents=True, exist_ok=True)
W, H = 384, 192
LAYOUTS = [
    {(2,2),(3,2),(4,2),(2,3),(3,3),(4,3),(3,4),(4,4),(5,4)},
    {(1,1),(3,2),(4,2),(4,3),(4,4),(7,5),(7,6)},
]

def distance(mask, inside):
    d = [999.0 if v == inside else 0.0 for v in mask]
    # Padded outside of the board is land; the second sweep covers reverse directions.
    for ys, xs, offsets in [
        (range(H), range(W), [(-1,0,1),(0,-1,1),(-1,-1,1.41421356),(1,-1,1.41421356)]),
        (range(H-1,-1,-1), range(W-1,-1,-1), [(1,0,1),(0,1,1),(1,1,1.41421356),(-1,1,1.41421356)])
    ]:
        for y in ys:
            for x in xs:
                i = y*W+x
                for dx, dy, cost in offsets:
                    xx, yy = x+dx, y+dy
                    if 0 <= xx < W and 0 <= yy < H:
                        d[i] = min(d[i], d[yy*W+xx]+cost)
                    elif inside:
                        d[i] = min(d[i], cost)
    return d

for n, cells in enumerate(LAYOUTS, 1):
    mask_path = OUT / f'mask-{n}.png'
    if '--reuse-masks' in sys.argv:
        im = Image.open(mask_path).convert('L')
        assert im.size == (W,H)
        mask = [v >= 128 for v in im.getdata()]
    else:
        mask = []
        for y in range(H):
            for x in range(W):
                dx, dy = x+128.5-320, y+68.5-80
                a,b = (dx/24+dy/12)/2+.5, (-dx/24+dy/12)/2+.5
                c = (math.floor(a), math.floor(b))
                if c not in cells:
                    mask.append(False)
                    continue
                nearest = 2.0
                for iy in range(-1,2):
                    for ix in range(-1,2):
                        land=(c[0]+ix,c[1]+iy)
                        if land not in cells:
                            qx=max(abs(a-land[0]-.5)-.5,0)
                            qy=max(abs(b-land[1]-.5)-.5,0)
                            nearest=min(nearest, math.hypot(qx,qy))
                # A small deterministic pixel cutout stays within the designated water cells.
                erosion=.045+.025*math.sin(x*.43+y*.27)+.018*math.sin(y*.91-x*.17)
                mask.append(nearest > erosion)
        im=Image.new('L',(W,H)); im.putdata([255 if v else 0 for v in mask]); im.save(mask_path)
    inner, outer = distance(mask, True), distance(mask, False)
    field=Image.new('RGBA',(W,H))
    field.putdata([(255 if v else 0,round(min(a/24,1)*255),round(min(b/8,1)*255),255)
                   for v,a,b in zip(mask,inner,outer)])
    field.save(OUT/f'field-{n}.png')
    assert all(v <= 0 or m for v,m in zip(inner,mask))
    print(f'layout {n}: {sum(mask)} water pixels, {W}x{H} RGBA field')
