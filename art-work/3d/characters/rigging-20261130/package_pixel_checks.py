from PIL import Image, ImageDraw
from pathlib import Path
import json
R=Path(__file__).resolve().parents[4];P=R/'art-work/2d/characters';OUT=P/'rig-review-20261130';OUT.mkdir(parents=True,exist_ok=True)
items=[('sylveraeth','hover'),('sylveraeth','defeat'),('rafa-durand-goblin','defeat'),('elf-silver-armor','defeat')]
allframes={}
for name,label in items:
 d=P/name/('pixel-'+label);meta=json.loads((d/'preview.json').read_text());frames=[]
 for f in meta['frames']:
  im=Image.open(d/f'{f:03}.png').convert('RGBA').resize((80,80),Image.Resampling.LANCZOS)
  bg=Image.new('RGBA',(80,80),(48,51,55,255));bg.alpha_composite(im);frames.append(bg.convert('RGB'))
 allframes[name,label]=frames
 frames[0].save(OUT/f'{name}-{label}-80.gif',save_all=True,append_images=frames[1:],duration=100,loop=0,disposal=2)
 large=[im.resize((320,320),Image.Resampling.NEAREST) for im in frames]
 large[0].save(OUT/f'{name}-{label}.gif',save_all=True,append_images=large[1:],duration=100,loop=0,disposal=2)
 # Every sampled frame can be inspected as a contact sheet.
 sheet=Image.new('RGB',(8*160,4*180),(35,35,35));dr=ImageDraw.Draw(sheet)
 for i,im in enumerate(frames):
  x=i%8*160;y=i//8*180;sheet.paste(im.resize((160,160),Image.Resampling.NEAREST),(x,y));dr.text((x+4,y+162),str(meta['frames'][i]),fill='white')
 sheet.save(OUT/f'{name}-{label}-sheet.png')
combined=[]
for i in range(31):
 image=Image.new('RGB',(960,345),(48,51,55));dr=ImageDraw.Draw(image)
 for col,name in enumerate(['elf-silver-armor','sylveraeth','rafa-durand-goblin']):
  frames=allframes[name,'defeat'];image.paste(frames[min(i,len(frames)-1)].resize((320,320),Image.Resampling.NEAREST),(col*320,25));dr.text((col*320+10,6),name,fill='white')
 combined.append(image)
combined[0].save(OUT/'defeat-comparison.gif',save_all=True,append_images=combined[1:],duration=100,loop=0,disposal=2)
print(OUT)
