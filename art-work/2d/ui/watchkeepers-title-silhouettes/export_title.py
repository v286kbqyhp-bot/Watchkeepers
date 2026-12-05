"""Export the selected Pixelorama cover and the four approved comic panels for Godot."""

import json
from pathlib import Path
from zipfile import ZipFile

import numpy as np
from PIL import Image


SOURCE = Path(__file__).resolve().parent
ROOT = SOURCE.parents[3]
OUT = ROOT / "game/title/art"
COMIC = ROOT / "art-work/2d/comics/imperial-council-v2"
NEAREST = Image.Resampling.NEAREST


def export_poster():
    with ZipFile(SOURCE / "守望者-双竖线菜单.pxo") as archive:
        doc = json.loads(archive.read("data.json"))
        size = (doc["size_x"], doc["size_y"])
        layers = {
            layer["name"]: Image.frombytes("RGBA", size, archive.read(f"image_data/frames/1/layer_{i}"))
            for i, layer in enumerate(doc["layers"], start=1)
        }
        swatches = json.loads(doc["palettes"][0]["守望者原稿 · 24色"])["colors"]
    inks = [tuple(round(float(v) * 255) for v in s["color"].strip("()").split(", ")) for s in swatches]
    art = layers["原画 · 320×180 · 24色"].resize((320, 180), NEAREST)
    pixels = np.asarray(art)
    indices = np.full((180, 320), -1, dtype=int)
    for i, color in enumerate(inks):
        indices[(pixels == color).all(axis=2)] = i
    assert indices.min() >= 0
    # Split in the paper gaps. Some castle shadows reuse red ink, so color alone cannot
    # determine which portrait moves. Only the teal shoulder overlaps the city at its foot.
    x = np.arange(320)[None, :]
    printed = indices != 1
    elf = printed & (x < 101)
    druid = printed & ((x >= 210) | ((x >= 200) & (indices >= 17)) | ((x >= 209) & (indices == 0)))
    masks = {"elf": elf, "gold": printed & ~elf & ~druid, "druid": druid}
    proof = Image.new("RGBA", art.size, inks[1])
    for name, mask in masks.items():
        part = Image.fromarray(np.where(mask[..., None], pixels, 0).astype("uint8"))
        part.save(OUT / f"{name}.png", optimize=True)
        proof.alpha_composite(part)
    assert proof.tobytes() == art.tobytes()
    layers["菜单底色 · 原稿浅金"].resize(art.size, NEAREST).save(OUT / "wash.png", optimize=True)
    mark = Image.alpha_composite(layers["英文字标 · WATCHKEEPERS"], layers["中文片名 · 守望者"])
    assert mark.getbbox() == (249, 453, 711, 532)
    mark.crop(mark.getbbox()).save(OUT / "wordmark.png", optimize=True)
    atlas = Image.new("RGBA", (112 * 4, 116 * 2))
    for i, name in enumerate(("新游戏", "继续", "选项", "退出")):
        cell = layers["选中 · " + name].crop((424, 212, 536, 328))
        atlas.paste(cell, (i * 112, 0))
        enabled = np.array(cell)
        if i != 1:
            line = enabled[30:59]
            line[(line == [105, 101, 82, 255]).all(axis=2)] = [30, 56, 48, 255]
        atlas.paste(Image.fromarray(enabled), (i * 112, 116))
    atlas.save(OUT / "commands.png", optimize=True)


def export_comic():
    specs = json.loads((COMIC / "components.json").read_text())
    layers = [(item, Image.open(COMIC / "layers" / Path(item["png"]).name).convert("RGBA")) for item in specs]
    paper = layers[0][1]
    assert paper.getpixel((0, 0)) == (244, 236, 217, 255)
    city = next(img for item, img in layers if item["name"].startswith("第1格／王都背景"))
    city.save(OUT / "council-city.png", optimize=True)
    ink = Image.new("RGBA", paper.size)
    for item, image in layers:
        if item["panel"] == 1 and image is not city:
            ink.alpha_composite(image)
    ink.save(OUT / "council-caption-frame.png", optimize=True)
    previous = Image.alpha_composite(Image.alpha_composite(paper, city), ink)
    for number in (2, 3, 4):
        page = paper.copy()
        for item, image in layers:
            if number == 4 and item["panel"] == 4 and item["name"].startswith(("baron／", "台词7／")):
                continue
            if 0 < item["panel"] <= number:
                page.alpha_composite(image)
        # Later speech and figures cross frames. Preserve the original global layer order.
        changed = np.any(np.asarray(page) != np.asarray(previous), axis=2)
        delta = Image.fromarray(np.where(changed[..., None], np.asarray(page), 0).astype("uint8"))
        delta.save(OUT / f"council-{number}.png", optimize=True)
        previous = Image.alpha_composite(previous, delta)
    # The fourth room stays in place while the original portrait rises across the gutter.
    # Separate the speech so that it can appear after the figure has settled.
    for prefix, filename in (("baron／", "council-baron.png"), ("台词7／", "council-baron-speech.png")):
        component = Image.new("RGBA", paper.size)
        for item, image in layers:
            if item["panel"] == 4 and item["name"].startswith(prefix):
                component.alpha_composite(image)
        bounds = component.getbbox()
        assert bounds[:2] == ((491, 315) if prefix == "baron／" else (371, 382))
        component.crop(bounds).save(OUT / filename, optimize=True)
        previous = Image.alpha_composite(previous, component)
    reference = Image.open(ROOT / "docs/art/comic/imperial-council-v2/comic-native.png").convert("RGB")
    difference = np.abs(np.asarray(previous.convert("RGB"), dtype=int) - np.asarray(reference, dtype=int))
    assert difference.max() <= 2, difference.max()


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    export_poster()
    export_comic()
