from pathlib import Path
from PIL import Image,ImageDraw
source=Path(__file__).with_name('make_attack_sheets.py').read_text().replace("/floating-attacks-review","/reduced-preview");exec(compile(source,__file__,'exec'))
W=Path(__file__).resolve().parent;R=W.parents[3];old=R/'art-work/2d/characters/sylveraeth/floating-attacks-review/staff/close';new=R/'art-work/2d/characters/sylveraeth/reduced-preview/staff/close'
for name in ['left-031','left-124','front45-065','front45-100']:
 im=Image.new('RGB',(2000,1030),(35,35,35));d=ImageDraw.Draw(im)
 for i,p in enumerate([old,new]):
  im.paste(Image.open(p/(name+'.png')).convert('RGB'),(i*1000,30));d.text((i*1000+10,10),'Original 2,005,134 faces' if i==0 else 'Preview 200,513 faces',fill='white')
 im.save(new.parent/(name+'-comparison.jpg'),quality=93)
