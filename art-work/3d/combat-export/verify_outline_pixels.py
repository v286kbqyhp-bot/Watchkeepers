"""Read-only check: no baked outline swatch remains in active character atlases."""
from pathlib import Path
from PIL import Image
import json
ROOT=Path(__file__).resolve().parents[3]
paths=sorted((ROOT/'game/battle/art/units/combat').glob('*.png'))
paths+=sorted((ROOT/'game/battle/art/units/elf_staff').glob('*_albedo.png'))
checks=[]
for path in paths:
    image=Image.open(path).convert('RGBA')
    pixels=list(image.getdata())
    count=sum(p[:3]==(26,20,36) and p[3]>0 for p in pixels)
    checks.append({'file':str(path.relative_to(ROOT)),'outline_pixels':count,'opaque_pixels':sum(p[3]>0 for p in pixels)})
out=ROOT/'docs/art/battle/eirvanna-integration/outline-verification.json'
out.write_text(json.dumps(checks,indent=2))
failures=sum(c['outline_pixels']>0 or c['opaque_pixels']==0 for c in checks)
print(f'Character outline failures={failures}; atlases={len(checks)}')
raise SystemExit(1 if failures else 0)
