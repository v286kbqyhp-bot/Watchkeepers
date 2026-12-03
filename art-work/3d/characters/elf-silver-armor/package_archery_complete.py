from PIL import Image,ImageDraw
from pathlib import Path
W=Path(__file__).resolve().parent;O=W.parents[3]/'art-work/2d/characters/elf-silver-armor/archery-complete'
keys=[0,12,65,104,106,107,118,128,144]
for folder in O.iterdir():
 if not folder.is_dir() or folder.name.startswith('draft'):continue
 if not all((folder/f'{f:03}.png').exists() for f in keys):continue
 c=Image.new('RGB',(960,1020),(30,30,30));draw=ImageDraw.Draw(c)
 for i,f in enumerate(keys):
  im=Image.open(folder/f'{f:03}.png').convert('RGB').resize((320,320));x=i%3*320;y=i//3*340;c.paste(im,(x,y));draw.text((x+7,y+322),f'{folder.name} / {f}',fill='white')
 c.save(O/f'{folder.name}-keyframes.jpg',quality=90)
 if folder.name in ['front45','hands'] and (folder/'145.png').exists():
  gif=O/f'{folder.name}-loop.gif'
  if not gif.exists() or gif.stat().st_mtime<(folder/'145.png').stat().st_mtime:
   ims=[Image.open(folder/f'{f:03}.png').convert('RGB').resize((480,480)) for f in range(145)]
   ims[0].save(gif,save_all=True,append_images=ims[1:],duration=([30,30,40]*49)[:145],loop=0)
  for page in range(5):
   c=Image.new('RGB',(1200,1130),(30,30,30));draw=ImageDraw.Draw(c)
   for i,f in enumerate(range(page*30,min((page+1)*30,145))):
    im=Image.open(folder/f'{f:03}.png').convert('RGB').resize((200,200));x=i%6*200;y=i//6*226;c.paste(im,(x,y));draw.text((x+5,y+202),str(f),fill='white')
   c.save(O/f'{folder.name}-sequence-{page}.jpg',quality=90)
print('Packaged archery previews')
