from pathlib import Path
from PIL import Image,ImageDraw
import json
R=Path(__file__).resolve().parents[4];root=R/'art-work/2d/characters/sylveraeth/ground-idle-anatomy-refit-review'
for receipt in sorted(root.glob('*/receipt.json')):
 if receipt.parent.name in ['anatomy','rest-anatomy']:continue
 r=json.loads(receipt.read_text());jobs=r['frames'];size=220 if receipt.parent.name=='continuous' else 320
 for offset in range(0,len(jobs),30):
  chunk=jobs[offset:offset+30];sheet=Image.new('RGB',(size*6,(size+23)*((len(chunk)+5)//6)),(35,35,35));draw=ImageDraw.Draw(sheet)
  for i,(view,f) in enumerate(chunk):
   pic=Image.open(receipt.parent/f'{view}-{f:03}.png').convert('RGB').resize((size,size));x=(i%6)*size;y=(i//6)*(size+23);sheet.paste(pic,(x,y));draw.text((x+5,y+size+3),f'{view} frame {f}',fill='white')
  sheet.save(root/f'{receipt.parent.name}-sheet-{offset//30+1}.jpg',quality=92)
