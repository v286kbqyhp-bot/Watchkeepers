"""Author the battle controls and the heavy bitmap headings. Requires Pillow and psd-tools."""
from math import cos, sin, pi
from pathlib import Path
import json
from zipfile import ZipFile
from PIL import Image, ImageChops, ImageDraw, ImageFont
from psd_tools import PSDImage
from psd_tools.api.layers import Group, PixelLayer

HERE = Path(__file__).resolve().parent
GAME = HERE.parents[3] / "game"
DEST = GAME / "battle/art/ui/field"
SIZE = 48
BONE, LIGHT, SHADE = "#e3d7c3", "#fcf0dc", "#b9a999"
CHAR, SOOT, CLOTH = "#403432", "#1c261f", "#2c3c31"
PINE_OUT, PINE_DARK, PINE_MID, PINE_HI = "#1c261f", "#243228", "#2f4134", "#465c4b"
GOLD_DARK, GOLD_MID, GOLD_HI, GOLD_PALE = "#7c6538", "#b59a5c", "#dfc888", "#f6eccd"
SEAL_DARK, SEAL_MID, SEAL_HI, SEAL_BRIGHT = "#5c201b", "#8f3830", "#b84f42", "#d87d68"
PAPER_MID, PAPER_HI, PAPER_SHADE, PAPER_EDGE = "#f2e7ce", "#fbf4e3", "#e2d4b5", "#cbb994"


def blank(size=(SIZE, SIZE)):
    return Image.new("RGBA", size)


def _oct_points(box, c):
    x, y, r, b = box
    return [(x + c, y), (r - c, y), (r, y + c), (r, b - c), (r - c, b), (x + c, b), (x, b - c), (x, y + c)]


def face(kind, state):
    base, rim, mark = blank(), blank(), blank()
    cut = ImageDraw.Draw(base)

    def plate(box, color):
        if kind != "Settings":
            cut.ellipse(box, fill=color)
        else:
            cut.polygon(_oct_points(box, 7), fill=color)

    held = state == "Pressed"
    muted = state == "Disabled"
    hover = state == "Hover"
    top = 2 if held else 0

    if kind == "Settings":
        outer_rim = "#8b887d" if muted else (GOLD_HI if hover else GOLD_MID)
        rim_shade = "#57554f" if muted else GOLD_DARK
        surface = "#4c544e" if muted else (PINE_DARK if held else (PINE_HI if hover else PINE_MID))
        hi_arc = "#687069" if muted else "#5d7663"
        lo_arc = "#383f3a" if muted else PINE_DARK
        ink = "#9ea39b" if muted else (GOLD_PALE if hover else "#efe2c0")
        ink_shadow = "#2b302c" if muted else PINE_OUT
    elif kind == "Advance":
        outer_rim = "#999386" if muted else (GOLD_PALE if hover else GOLD_HI)
        rim_shade = "#666158" if muted else GOLD_DARK
        surface = "#8b867b" if muted else ("#9c834c" if held else ("#d7be7c" if hover else "#c3a663"))
        hi_arc = "#aba598" if muted else GOLD_PALE
        lo_arc = "#6d685e" if muted else "#8b723f"
        ink = "#524f49" if muted else PINE_OUT
        ink_shadow = "#aba598" if muted else GOLD_PALE
    else:  # Unmoved (fire-wax crimson with brass bezel)
        outer_rim = "#8c847d" if muted else (GOLD_PALE if hover else GOLD_HI)
        rim_shade = "#5b5550" if muted else GOLD_DARK
        surface = "#7a736d" if muted else (SEAL_DARK if held else ("#a94438" if hover else SEAL_MID))
        hi_arc = "#968f88" if muted else SEAL_BRIGHT
        lo_arc = "#5a544f" if muted else SEAL_DARK
        ink = "#b9b3ac" if muted else (GOLD_PALE if hover else "#f7ebd0")
        ink_shadow = "#47423e" if muted else "#471713"

    # Drop shadow + dark outline
    plate((1, 4, 46, 46), PINE_OUT)
    plate((1, 1 + top, 46, 44 + top), PINE_OUT)
    # Beveled brass bezel
    plate((2, 2 + top, 45, 43 + top), rim_shade)
    plate((2, 2 + top, 45, 41 + top), outer_rim)
    # Inner dark groove + recessed face
    plate((5, 5 + top, 42, 40 + top), PINE_OUT)
    plate((6, 6 + top, 41, 39 + top), surface)

    # Subtle metallic rim highlights
    trim = ImageDraw.Draw(rim)
    if kind == "Settings":
        trim.line([(10, 7 + top), (37, 7 + top)], fill=hi_arc)
        trim.line([(10, 38 + top), (37, 38 + top)], fill=lo_arc)
        for px, py in ((9, 9 + top), (38, 9 + top), (9, 36 + top), (38, 36 + top)):
            trim.point((px, py), fill=outer_rim)
    else:
        trim.arc((7, 7 + top, 40, 38 + top), 205, 335, fill=hi_arc)
        trim.arc((7, 7 + top, 40, 38 + top), 25, 155, fill=lo_arc)
        # Top-left glint on bezel
        trim.arc((3, 3 + top, 44, 41 + top), 210, 260, fill=GOLD_PALE if not muted else "#b8b2a6")

    glyph = ImageDraw.Draw(mark)

    def draw_gear(dy, color):
        points = []
        for i in range(8):
            for delta, radius in ((-0.46, 7.5), (-0.24, 7.5), (-0.20, 10.5), (0.20, 10.5), (0.24, 7.5)):
                angle = (i + delta) * pi / 4
                points.append((round(23.5 + radius * cos(angle)), round(22.0 + dy + radius * sin(angle))))
        glyph.polygon(points, fill=color)

    if kind == "Settings":
        draw_gear(1, ink_shadow)
        draw_gear(0, ink)
        glyph.ellipse((19, 18, 28, 27), fill=surface)
        glyph.ellipse((20, 19, 27, 26), outline=ink_shadow)
        glyph.ellipse((21, 20, 26, 25), fill=ink)
    elif kind == "Advance":
        # Crisp double chevron / advance arrow
        arrow = [(12, 19), (24, 19), (24, 13), (36, 22), (24, 31), (24, 25), (12, 25)]
        glyph.polygon([(x, y + 1) for x, y in arrow], fill=ink_shadow)
        glyph.polygon(arrow, fill=ink)
    else:
        # Refined serif-like exclamation mark with diamond dot
        stem = [(21, 11), (26, 11), (25, 24), (22, 24)]
        dot = [(23, 27), (26, 30), (23, 33), (20, 30)]
        glyph.polygon([(x, y + 1) for x, y in stem], fill=ink_shadow)
        glyph.polygon([(x, y + 1) for x, y in dot], fill=ink_shadow)
        glyph.polygon(stem, fill=ink)
        glyph.polygon(dot, fill=ink)

    if held:
        mark = ImageChops.offset(mark, 0, 2)
    return base, rim, mark


def sheet(paper):
    """96x64 9-slice panel matching the forge & victory ledger aesthetic (deep pine + warm parchment + antique gold corners)."""
    w, h = 96, 64
    canvas = blank((w, h))
    d = ImageDraw.Draw(canvas)
    if paper:
        # Drop shadow (bottom 2px)
        d.rectangle((2, 4, w - 1, h - 1), fill=(24, 34, 27, 150))
        # Outer deep pine frame (matching victory ledger)
        d.polygon([(2, 0), (w - 3, 0), (w - 1, 2), (w - 1, h - 4), (w - 3, h - 2), (2, h - 2), (0, h - 4), (0, 2)], fill=PINE_OUT)
        d.rectangle((1, 1, w - 2, h - 3), fill=PINE_MID)
        d.line([(2, 1), (w - 3, 1)], fill=PINE_HI)
        d.line([(2, h - 3), (w - 3, h - 3)], fill=PINE_DARK)
        # Antique gold inner bezel
        d.rectangle((3, 3, w - 4, h - 5), fill=GOLD_MID)
        d.rectangle((4, 4, w - 5, h - 6), fill=PAPER_MID)
        # Warm parchment inner highlights & subtle bottom-right page thickness
        d.line([(5, 5), (w - 6, 5)], fill=PAPER_HI)
        d.line([(5, 5), (5, h - 7)], fill=PAPER_HI)
        d.line([(5, h - 7), (w - 6, h - 7)], fill=PAPER_SHADE)
        d.line([(w - 6, 6), (w - 6, h - 7)], fill=PAPER_SHADE)
        d.line([(4, h - 6), (w - 5, h - 6)], fill=PAPER_EDGE)
        # Subtle inner hairline rule
        d.rectangle((6, 6, w - 7, h - 8), outline="#e6d9bc")
        # Antique gold corner brackets & rivets
        for cx, cy, sx, sy in ((3, 3, 1, 1), (w - 4, 3, -1, 1), (3, h - 5, 1, -1), (w - 4, h - 5, -1, -1)):
            d.line([(cx, cy), (cx + 6 * sx, cy)], fill=GOLD_HI)
            d.line([(cx, cy), (cx, cy + 6 * sy)], fill=GOLD_HI)
            d.line([(cx + sx, cy + sy), (cx + 4 * sx, cy + sy)], fill=GOLD_DARK)
            d.line([(cx + sx, cy + sy), (cx + sx, cy + 4 * sy)], fill=GOLD_DARK)
            d.point((cx + 2 * sx, cy + 2 * sy), fill=GOLD_HI)
    else:
        # Deep pine tactical dark card with antique gold trim
        d.rectangle((2, 4, w - 1, h - 1), fill=(18, 25, 20, 170))
        d.polygon([(2, 0), (w - 3, 0), (w - 1, 2), (w - 1, h - 4), (w - 3, h - 2), (2, h - 2), (0, h - 4), (0, 2)], fill=PINE_OUT)
        d.rectangle((1, 1, w - 2, h - 3), fill=GOLD_DARK)
        d.line([(2, 1), (w - 3, 1)], fill=GOLD_MID)
        d.rectangle((2, 2, w - 3, h - 4), fill=PINE_MID)
        d.line([(3, 3), (w - 4, 3)], fill=PINE_HI)
        d.line([(3, h - 5), (w - 4, h - 5)], fill=PINE_DARK)
        # Corner gold rivets
        for rx, ry in ((4, 4), (w - 5, 4), (4, h - 6), (w - 5, h - 6)):
            d.point((rx, ry), fill=GOLD_HI)
    return canvas


def headlines(base, name, chars):
    # Rasterize the existing OFL family once. Each source dot becomes
    # two square pixels with one additional horizontal pixel of weight.
    source=ImageFont.truetype(str(GAME/"camp/art/fonts/ark-pixel-12px-proportional-zh_hans.ttf"),base)
    missing=bytes(source.getmask("\uffff"))
    tile_w,tile_h=(base+2)*2,(base+4)*2
    out=blank((tile_w*len(chars),tile_h))
    lines=[
        f'info face="{name}" size={base*2} bold=1 italic=0 charset="" unicode=1 stretchH=100 smooth=0 aa=0 padding=0,0,0,0 spacing=0,0',
        f'common lineHeight={base*2+6} base={base*2+2} scaleW={out.width} scaleH={out.height} pages=1 packed=0',
        f'page id=0 file="{name}.png"', f'chars count={len(chars)}',
    ]
    for i,c in enumerate(chars):
        assert bytes(source.getmask(c)) != missing, f"Missing glyph {c} in {name}"
        mask=Image.new("L",(base+2,base+4))
        ImageDraw.Draw(mask).text((0,0),c,font=source,fill=255)
        mask=mask.point(lambda x:255 if x>=128 else 0).resize((tile_w,tile_h),Image.Resampling.NEAREST)
        mask=ImageChops.lighter(mask,ImageChops.offset(mask,1,0))
        if not mask.getbbox():
            box=(0,0,1,1)
        else:
            box=mask.getbbox()
        glyph=Image.new("RGBA",mask.size,"white")
        glyph.putalpha(mask)
        out.alpha_composite(glyph,(i*tile_w,0))
        x,y,r,b=box
        lines.append(f'char id={ord(c)} x={i*tile_w+x} y={y} width={r-x} height={b-y} xoffset={x} yoffset={y} xadvance={round(source.getlength(c))*2+1} page=0 chnl=15')
    out.save(DEST/(name+".png"))
    (DEST/(name+".fnt")).write_text("\n".join(lines)+"\n",encoding="ascii")

def movement_boot():
    # Right-facing shoe. Heel begins at x=3, flush with the back of the collar.
    # The split underneath denotes the arch, the extension to the right is the toe.
    rows = (
        "................",
        ".....oooooo.....",
        "...ooabecco.....",
        "...obbbbbao.....",
        "....obsdco......",
        "....obsaho......",
        "....ossbdoo.....",
        "....ossahco.....",
        "....odsdbaoo....",
        "...oosssddabo...",
        "...oddsdsbbbaoo.",
        "...oddddsssbbbo.",
        "...occccsbaacco.",
        "...occcoocccco..",
        "....ooo.........",
        "................",
    )
    colors={"o":"#3b302b","d":"#665043","s":"#8d6050","b":"#b57d5b","a":"#d3a581","h":"#ead2a2","c":"#554539","e":"#362c2b"}
    image=blank((16,16))
    pen=ImageDraw.Draw(image)
    for y,row in enumerate(rows):
        assert len(row)==16
        for x,c in enumerate(row):
            if c!=".": pen.point((x,y),fill=colors[c])
    return image

def action_plate(state):
    """Ivory-parchment disc with antique gold bezel so weapon, cross and cancel glyphs read crisply."""
    base, rim = blank(), blank()
    cut = ImageDraw.Draw(base)
    held = state == "Pressed"
    muted = state == "Disabled"
    top = 2 if held else 0
    outer_rim = "#999386" if muted else GOLD_MID
    rim_shade = "#666158" if muted else GOLD_DARK
    surface = "#c4bcb0" if muted else ("#d0c4ad" if held else PAPER_MID)
    hi_arc = "#d7d0c4" if muted else PAPER_HI
    lo_arc = "#9a9387" if muted else PAPER_EDGE
    cut.ellipse((1, 4, 46, 46), fill=PINE_OUT)
    cut.ellipse((1, 1 + top, 46, 44 + top), fill=PINE_OUT)
    cut.ellipse((2, 2 + top, 45, 43 + top), fill=rim_shade)
    cut.ellipse((2, 2 + top, 45, 41 + top), fill=outer_rim)
    cut.ellipse((4, 4 + top, 43, 40 + top), fill=PINE_OUT)
    cut.ellipse((5, 5 + top, 42, 39 + top), fill=surface)
    trim = ImageDraw.Draw(rim)
    trim.arc((6, 6 + top, 41, 38 + top), 205, 335, fill=hi_arc)
    trim.arc((6, 6 + top, 41, 38 + top), 25, 155, fill=lo_arc)
    base.alpha_composite(rim)
    return base


def action_discs():
    # Keep the approved weapon, cross, skill and cancel drawings from the project's
    # layered Pixelorama original. All of them sit on the same field-button plate.
    src=HERE.parent/"battle-actions/battle-action-icons.pxo"
    with ZipFile(src) as archive:
        record=json.loads(archive.read("data.json"))
        size=(record["size_x"],record["size_y"])
        names=[layer["name"] for layer in record["layers"]]
        glyphs=blank(size)
        for name in ("攻击 · 锻造炉剑、弓、杖、锤","技能 · 牵引符文","取消 · 黑叉","治疗 · 绿色十字"):
            data=archive.read(f"image_data/frames/1/layer_{names.index(name)+1}")
            glyphs.alpha_composite(Image.frombytes("RGBA",size,data))
    muted=ImageChops.multiply(glyphs.convert("L"),Image.new("L",size,170)).convert("RGBA")
    muted.putalpha(glyphs.getchannel("A"))
    atlas=blank((size[0],SIZE*5))
    for row,(state,ink) in enumerate((("Normal",glyphs),("Disabled",muted),("Pressed",glyphs),("Disabled",muted))):
        plate=action_plate(state)
        for x in range(0,size[0],SIZE): atlas.alpha_composite(plate,(x,row*SIZE))
        atlas.alpha_composite(ink,(0,row*SIZE))
    mask=Image.new("RGBA",(SIZE,SIZE),"white")
    mask.putalpha(action_plate("Normal").getchannel("A"))
    atlas.paste(mask,(0,4*SIZE))
    atlas.save(DEST/"field-actions.png")


def main():
    atlas=blank((SIZE*4,SIZE*3))
    project=PSDImage.new("RGB",(atlas.width,atlas.height+SIZE))
    for j,kind in enumerate(("Settings","Advance","Unmoved")):
        group=Group.new(project,kind)
        for i,state in enumerate(("Normal","Hover","Pressed","Disabled")):
            sub=Group.new(group,state)
            for label,img in zip(("Plate","Edge","Symbol"),face(kind,state)):
                PixelLayer.frompil(img,sub,label,top=j*SIZE,left=i*SIZE)
                atlas.alpha_composite(img,(i*SIZE,j*SIZE))
    boot=movement_boot()
    movement=Group.new(project,"Movement")
    PixelLayer.frompil(boot.crop((0,0,16,12)),movement,"Upper",top=atlas.height+16,left=16)
    PixelLayer.frompil(boot.crop((0,12,16,16)),movement,"Sole and heel",top=atlas.height+28,left=16)
    boot.save(DEST/"movement-boot.png")
    project.save(HERE/"field-badges.psd")
    atlas.save(DEST/"field-badges.png")
    sheet(False).save(DEST/"field-cloth.png")
    sheet(True).save(DEST/"field-paper.png")
    headlines(12,"field-heading"," 回合0123456789/")
    action_discs()


if __name__ == "__main__":
    main()
