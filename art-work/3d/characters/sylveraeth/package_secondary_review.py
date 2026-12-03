from PIL import Image,ImageDraw
from pathlib import Path
W=Path(__file__).resolve().parent;O=W.parents[3]/'art-work/2d/characters/sylveraeth/breath-hair-review'
keys=[0,11,22,34,45,56,67,79,89]
for folder in O.iterdir():
 if not folder.is_dir():continue
 present=[f for f in keys if (folder/f'{f:03}.png').exists()]
 if len(present)!=9:continue
 canvas=Image.new('RGB',(960,1020),(30,30,30));draw=ImageDraw.Draw(canvas)
 for i,f in enumerate(present):
  im=Image.open(folder/f'{f:03}.png').convert('RGB').resize((320,320));x=i%3*320;y=i//3*340;canvas.paste(im,(x,y));draw.text((x+8,y+322),f'{folder.name} / frame {f}',fill='white')
 canvas.save(O/f'{folder.name}-keyframes.jpg',quality=90)
 if folder.name in ['front45','headright'] and (folder/'090.png').exists():
  gif=O/f'{folder.name}-loop.gif'
  if not gif.exists() or gif.stat().st_mtime<(folder/'090.png').stat().st_mtime:
   ims=[Image.open(folder/f'{f:03}.png').convert('RGB').resize((420,420)) for f in range(90)]
   ims[0].save(gif,save_all=True,append_images=ims[1:],duration=[30,30,40]*30,loop=0)
  for k in range(3):
   canvas=Image.new('RGB',(1200,1130),(30,30,30));draw=ImageDraw.Draw(canvas)
   for i,f in enumerate(range(k*30,(k+1)*30)):
    im=Image.open(folder/f'{f:03}.png').convert('RGB').resize((200,200));x=i%6*200;y=i//6*226;canvas.paste(im,(x,y));draw.text((x+4,y+202),str(f),fill='white')
   canvas.save(O/f'{folder.name}-sequence-{k}.jpg',quality=90)
print('packaged',O)
