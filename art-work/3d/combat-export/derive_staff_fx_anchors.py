"""Read existing sprite pixels to locate purple staff gems; does not edit images.
Run after exporting staff clips. Requires Pillow. Source hashes guard the result.
"""
import hashlib
import json
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parents[3]
ART = ROOT / "game/battle/art/units/combat"


def main():
    manifest = json.loads((ART / "clips.json").read_text())
    result = {}
    for clips in manifest["characters"].values():
        for key, clip in clips.items():
            if not key.endswith("staff"):
                continue
            for view in clip["views"].values():
                name = view["texture"]
                if name in result:
                    continue
                path = ART / name
                image = Image.open(path).convert("RGBA")
                anchors = []
                for index in range(len(clip["frames"])):
                    points = []
                    for y in range(80):
                        for x in range(80):
                            r, g, b, a = image.getpixel((index % clip["cols"] * 80 + x,
                                                        index // clip["cols"] * 80 + y))
                            if a > 127 and b > g + 18 and r > g + 10 and b > r - 8:
                                points.append((x, y))
                    if not points:
                        raise ValueError(f"No gem pixels in {name} frame {index}; inspect export")
                    anchors.append([round(sum(p[axis] for p in points) / len(points), 2)
                                    for axis in (0, 1)])
                result[name] = {"sha256": hashlib.sha256(path.read_bytes()).hexdigest(),
                                "gem_px": anchors}
    (ART / "staff_fx_anchors.json").write_text(json.dumps(result, indent=2) + "\n")


if __name__ == "__main__":
    main()
