"""Remove only the exporter's exact artificial outline swatch, never model shading.
The source body palette is quantized to 1/14: (26,20,36) cannot be a body color.
Run with Pillow. Source Blender files, normals and material data maps stay intact.
"""
from pathlib import Path
from PIL import Image
import json
ROOT = Path(__file__).resolve().parents[3]
paths = sorted((ROOT/'game/battle/art/units/combat').glob('*.png'))
paths += sorted((ROOT/'game/battle/art/units/elf_staff').glob('*_albedo.png'))
report = {}
for path in paths:
    image = Image.open(path).convert('RGBA')
    pixels = list(image.getdata())
    count = sum(1 for p in pixels if p[:3] == (26,20,36) and p[3] > 0)
    if count:
        image.putdata([(0,0,0,0) if p[:3] == (26,20,36) else p for p in pixels])
        image.save(path)
    report[str(path.relative_to(ROOT))] = count
out = ROOT/'docs/art/battle/eirvanna-integration'
out.mkdir(parents=True,exist_ok=True)
(out/'outline-removal.json').write_text(json.dumps(report,indent=2))
print('Removed explicit outline pixels:',sum(report.values()))
