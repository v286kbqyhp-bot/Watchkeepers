from pathlib import Path
from PIL import Image,ImageDraw
W=Path(__file__).resolve().parent;O=W.parents[3]/'art-work/2d/characters/sylveraeth/hover-review'
keys=[0,22,67,90,135,180,270,315,359]
for view in ['front','back','left','right','front45','back45']:
 if not all((O/view/f'{f:03}.png').is_file() for f in keys):continue
 out=Image.new('RGB',(960,1020),(235,235,235));d=ImageDraw.Draw(out)
 for i,f in enumerate(keys):
  x=i%3*320;y=i//3*340;out.paste(Image.open(O/view/f'{f:03}.png').convert('RGB').resize((320,320)),(x,y));d.text((x+5,y+322),f'{view} frame {f}',fill='black')
 out.save(O/f'{view}-keyframes.jpg',quality=94)
fs=list(range(0,360,9))+[359]
if all((O/'front45'/f'{f:03}.png').exists() for f in fs):
 out=Image.new('RGB',(1080,1400),(235,235,235));d=ImageDraw.Draw(out)
 for i,f in enumerate(fs):
  x=i%6*180;y=i//6*200;out.paste(Image.open(O/'front45'/f'{f:03}.png').convert('RGB').resize((180,180)),(x,y));d.text((x+4,y+182),f'front45 frame {f}',fill='black')
 out.save(O/'movement-sequence.jpg',quality=94)
if all((O/'front45'/f'{f:03}.png').exists() for f in range(0,360,3)):
 ims=[Image.open(O/'front45'/f'{f:03}.png').convert('RGB').resize((480,480)) for f in range(0,360,3)];ims[0].save(O/'hover-idle-and-move.gif',save_all=True,append_images=ims[1:],duration=100,loop=0)
