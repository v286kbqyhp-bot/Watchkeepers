from pathlib import Path
from PIL import Image,ImageDraw
W=Path(__file__).resolve().parent;R=W.parents[3];O=R/'art-work/2d/characters/elf-silver-armor/idle-review';views=['front','back','left','right','front45','back45']
for view in views:
 files=sorted((O/view).glob('*.png'))
 if len(files)!=75:continue
 for part,start in enumerate([0,38]):
  fs=files[start:start+38];canvas=Image.new('RGB',(1190,1140),(235,235,235));d=ImageDraw.Draw(canvas)
  for i,f in enumerate(fs):
   im=Image.open(f).convert('RGB').resize((170,170));x=i%7*170;y=i//7*190;canvas.paste(im,(x,y));d.text((x+4,y+173),f'{view} {f.stem}',fill='black')
  canvas.save(O/f'{view}-all-{part}.jpg',quality=93)
 ims=[Image.open(f).convert('RGB').resize((400,400)) for f in files];ims[0].save(O/f'{view}.gif',save_all=True,append_images=ims[1:],duration=[30,30,40]*25,loop=0)
keys=[0,15,30,45,60,74];sheet=Image.new('RGB',(1440,1440),(235,235,235));d=ImageDraw.Draw(sheet)
for r,view in enumerate(views):
 for c,f in enumerate(keys):
  p=O/view/f'{f:03}.png'
  if p.exists():sheet.paste(Image.open(p).convert('RGB').resize((240,220)),(c*240,r*240));d.text((c*240+4,r*240+222),f'{view} {f}',fill='black')
sheet.save(O/'six-view-keyframes.jpg',quality=95)
