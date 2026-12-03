from pathlib import Path
from PIL import Image,ImageDraw
import json,hashlib
R=Path(__file__).resolve().parents[4];O=R/'art-work/2d/characters/rafa-durand-goblin/delivery-audit';views=['front','back','left','right','front45','back45'];keys=[0,18,24,30,36,48,72,96]
for view in views:
 p=O/view
 if not (p/'receipt.json').exists():continue
 for page,fs in enumerate([range(0,49),range(49,97)]):
  out=Image.new('RGB',(1400,1540),'#333');d=ImageDraw.Draw(out)
  for j,f in enumerate(fs):
   im=Image.open(p/f'{f:03}.png').convert('RGB').resize((200,200));x=j%7*200;y=j//7*220;out.paste(im,(x,y));d.text((x+4,y+202),f'{view} {f}',fill='white')
  out.save(O/f'{view}-all-{page}.jpg')
 ims=[Image.open(p/f'{f:03}.png').convert('RGB').resize((400,400)) for f in range(97)];ims[0].save(O/f'{view}-motion.gif',save_all=True,append_images=ims[1:],duration=[33]*96+[500],loop=0)
if all((O/v/'receipt.json').exists() for v in views):
 for page,fs in enumerate([keys[:4],keys[4:]]):
  out=Image.new('RGB',(1440,1060),'#333');d=ImageDraw.Draw(out)
  for row,f in enumerate(fs):
   for col,view in enumerate(views):
    im=Image.open(O/view/f'{f:03}.png').convert('RGB').resize((240,240));out.paste(im,(col*240,row*265));d.text((col*240+5,row*265+242),f'{view} {f}',fill='white')
  out.save(O/f'six-angle-keyframes-{page}.jpg')
 print('ALL SIX PACKAGED')
else:print('Packaged finished views only')
