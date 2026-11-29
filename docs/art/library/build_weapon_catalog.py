"""Build the local review catalog from observed Fab library cards; no network calls."""
import csv
import json
from pathlib import Path

HERE = Path(__file__).resolve().parent
rows = list(csv.DictReader((HERE / 'weapon-parts.tsv').open(encoding='utf-8'), delimiter='\t'))
assert len({r['listing_id'] for r in rows}) == len(rows)
downloaded = json.loads((HERE.parent / 'weapons/assets.json').read_text(encoding='utf-8'))
owned_files = {a['source'].rsplit('/', 1)[-1] for a in downloaded['assets']}
for i, r in enumerate(rows, 1):
    r.update(number=f'W{i:03}', url='https://www.fab.com/listings/' + r['listing_id'],
             image='https://media.fab.com/image_previews/gallery_images/' + r.pop('image_path'),
             author='Quixel Megascans', downloaded=r['listing_id'] in owned_files,
             ownership='已在 Fab 我的库中看到', technical_status='待检查，未作为游戏成品验收',
             license_status='使用前逐项核对许可；库内已有不代表允许公开分发原包')
(HERE / 'weapon-parts.json').write_text(json.dumps(rows, ensure_ascii=False, indent=2) + '\n', encoding='utf-8')
template = (HERE / 'weapon-catalog.template.html').read_text(encoding='utf-8')
page = template.replace('__CATALOG_DATA__', json.dumps(rows, ensure_ascii=False).replace('<', '\\u003c'))
(HERE / 'weapon-catalog.html').write_text(page, encoding='utf-8')
print(f'Built {len(rows)} cards; {len(owned_files)} previously downloaded assets; no network requests.')
