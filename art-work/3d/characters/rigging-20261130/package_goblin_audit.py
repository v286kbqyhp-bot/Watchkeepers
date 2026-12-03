from PIL import Image,ImageDraw
from pathlib import Path
import json,hashlib
R=Path(__file__).resolve().parents[4];O=R/'art-work/2d/characters/rafa-durand-goblin/final-audit';views=['front','back','left','right','front45','back45'];key=[0,12,18,24,28,30,34,36,42,48,54,60,72]
for view in views:
 p=O/view
 if len(list(p.glob('*.png')))!=73:continue
 # All frames retained in ordered sheets; closeups below retain full keyframe detail.
 for page,fs in enumerate([range(0,25),range(25,50),range(50,73)]):
  out=Image.new('RGB',(1000,1100),'#333');d=ImageDraw.Draw(out)
  for j,f in enumerate(fs):
   im=Image.open(p/f'{f:03}.png').convert('RGB').resize((200,200));x=j%5*200;y=j//5*220;out.paste(im,(x,y));d.text((x+5,y+202),f'{view} frame {f}',fill='white')
  out.save(O/f'{view}-sequence-{page}.jpg')
 # 30fps source cycle, then 0.8s final-pose hold; reset is preview-only.
 ims=[Image.open(p/f'{f:03}.png').convert('RGB').resize((400,400)) for f in range(73)]
 ims[0].save(O/f'{view}-motion.gif',save_all=True,append_images=ims[1:],duration=[33]*72+[833],loop=0)
# A 6-view keyframe contact for quick orientation (original PNGs retain detail).
if all((O/v/'receipt.json').exists() for v in views):
 out=Image.new('RGB',(1440,len(key)*265),'#333');d=ImageDraw.Draw(out)
 for row,f in enumerate(key):
  for col,view in enumerate(views):
   im=Image.open(O/view/f'{f:03}.png').convert('RGB').resize((240,240));out.paste(im,(col*240,row*265));d.text((col*240+5,row*265+242),f'{view} {f}',fill='white')
 out.save(O/'six-angle-keys.jpg')
 for start in [0,4,8,12]:
  out.crop((0,start*265,1440,min((start+4)*265,out.height))).save(O/f'six-angle-keys-{start}.jpg')
 print('PACKAGED all six full sequences')
