"""Apply the three battle palettes to existing Pixelorama glyphs, discs and panels."""
import json
from pathlib import Path
from zipfile import ZipFile

from PIL import Image, ImageColor


WORK = Path(__file__).resolve().parent
GAME = WORK.parents[3] / "game"
TILE = 48
DISC_KEYS = ("8fa9a6", "c3d3c5", "9db5ae", "78938f", "5c7779")
MARKS = ("攻击 · 锻造炉剑、弓、杖、锤", "技能 · 牵引符文", "取消 · 黑叉", "治疗 · 绿色十字")
OUT = GAME / "battle/art/ui/actions"


def export():
    with ZipFile(WORK / "battle-action-icons.pxo") as project:
        data = json.loads(project.read("data.json"))
        size = (data["size_x"], data["size_y"])
        names = [layer["name"] for layer in data["layers"]]
        glyphs = Image.new("RGBA", size)
        for name in MARKS:
            raw = project.read(f"image_data/frames/1/layer_{names.index(name) + 1}")
            glyphs.alpha_composite(Image.frombytes("RGBA", size, raw))

    muted = glyphs.copy()
    for y in range(size[1]):
        for x in range(size[0]):
            r, g, b, a = glyphs.getpixel((x, y))
            if a:
                gray = round((r * .2126 + g * .7152 + b * .0722) * .66)
                muted.putpixel((x, y), (gray, gray, gray, a))

    template = Image.open(GAME / "art/crests/template_disc_color.png").convert("RGBA")
    palettes = json.loads((GAME / "battle/presentation/command_colors.json").read_text())
    silver = palettes["eirvanna"]["disc"]
    # The held plate reuses the silver recess, with the original glyph as a separate layer.
    discs = [p["disc"] for p in sorted(palettes.values(), key=lambda p: p["row"])]
    discs.append((silver[3], silver[0], silver[2]))
    atlas = Image.new("RGBA", (size[0], TILE * (2 * len(discs) + 1)))
    for index, palette in enumerate(discs):
        # The command disc keeps the original highlights. Both dark bevel bands use its face color.
        face, highlight, edge = palette[:3]
        shades = (face, highlight, edge, face, face)
        colors = {ImageColor.getrgb("#" + key): ImageColor.getrgb(value)
                  for key, value in zip(DISC_KEYS, shades, strict=True)}
        disc = template.copy()
        for y in range(TILE):
            for x in range(TILE):
                *rgb, alpha = template.getpixel((x, y))
                if alpha:
                    disc.putpixel((x, y), (*colors[tuple(rgb)], alpha))
        for state, marks in enumerate((glyphs, muted)):
            row = (index * 2 + state) * TILE
            for x in range(0, size[0], TILE):
                atlas.paste(disc, (x, row))
            atlas.alpha_composite(marks, (0, row))
    veil = Image.new("RGBA", template.size, "white")
    veil.putalpha(template.getchannel("A"))
    atlas.paste(veil, (0, TILE * 2 * len(discs)))
    atlas.save(OUT / "party_actions.png")
    export_panels(palettes)


def export_panels(palettes):
    # Original ForgeBookSkin rows in order: HUD, brass, leather, annotation.
    original = Image.open(GAME / "forge/art/folio/forge-controls.png").convert("RGBA")
    rows = (9, 0, 1, 5)
    width, height = 64, 24
    result = Image.new("RGBA", (original.width, height * len(rows) * len(palettes)))
    for palette in palettes.values():
        edge = ImageColor.getrgb(palette["disc"][2])
        outline = ImageColor.getrgb(palette["disc"][4])
        for row, source_row in enumerate(rows):
            plate = ImageColor.getrgb(palette["button" if row == 1 else "panel"])
            for left in range(0, original.width, width):
                top = source_row * height
                tile = original.crop((left, top, left + width, top + height))
                middle = tile.getpixel((width // 2, height // 2))[:3]
                colors = {}
                for _, pixel in tile.getcolors():
                    diff = sum((c - m) * w for c, m, w in zip(pixel[:3], middle, (.2126, .7152, .0722))) / 255
                    tint = edge if diff > 0 else outline
                    amount = min(1, max(.3, abs(diff) * (4 if diff > 0 else 6))) if abs(diff) > .01 else 0
                    colors[pixel] = (*[round(p + (t - p) * amount) for p, t in zip(plate, tint)], pixel[3])
                tile.putdata([colors[tile.getpixel((x, y))] for y in range(height) for x in range(width)])
                result.paste(tile, (left, (palette["row"] * len(rows) + row) * height))
    result.save(OUT / "party_plates.png")


if __name__ == "__main__":
    export()
