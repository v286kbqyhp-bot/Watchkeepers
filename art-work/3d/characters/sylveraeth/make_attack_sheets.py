from PIL import Image,ImageDraw
from pathlib import Path
import json
W=Path(__file__).resolve().parent;R=W.parents[3];D=R/'art-work/2d/characters/sylveraeth/floating-attacks-review'
for kind in ['staff','sword','bow']:
 for mode in ['continuous','angles']:
  directory=D/kind/mode
  if not (directory/'receipt.json').exists():continue
  receipt=json.loads((directory/'receipt.json').read_text());frames=receipt['frames'];chunk=60 if mode=='continuous' else 18;size=260 if mode=='continuous' else 360;cols=6
  for part,start in enumerate(range(0,len(frames),chunk)):
   fs=frames[start:start+chunk];rows=(len(fs)+cols-1)//cols;im=Image.new('RGB',(cols*size,rows*(size+22)),(35,35,35));draw=ImageDraw.Draw(im)
   for i,(view,f) in enumerate(fs):
    tile=Image.open(directory/f'{view}-{f:03}.png').convert('RGB');tile.thumbnail((size,size));x=(i%cols)*size;y=(i//cols)*(size+22);im.paste(tile,(x,y));draw.text((x+6,y+size+3),f'{kind} {view} {f:03}',fill='white')
   im.save(D/kind/f'{mode}-sheet-{part+1}.jpg',quality=90)
