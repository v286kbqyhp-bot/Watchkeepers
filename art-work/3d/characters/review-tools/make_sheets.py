import sys,json
from pathlib import Path
from PIL import Image,ImageDraw
p=Path(sys.argv[1]);mode=sys.argv[2] if len(sys.argv)>2 else 'angles'
receipt=json.loads((p/mode/'receipt.json').read_text());scenes=sorted({r['scene'] for r in receipt['records']})
for si,scene in enumerate(scenes):
 records=[r for r in receipt['records'] if r['scene']==scene];frames=records[0]['frames'];per=6 if mode=='angles' else 8
 for page,start in enumerate(range(0,len(frames),per)):
  fs=frames[start:start+per];w=230;h=250;im=Image.new('RGB',(6*w,len(fs)*h+40),(36,38,40));d=ImageDraw.Draw(im);d.text((8,8),f'{scene} | {mode} | SHA {receipt["sha256"][:12]}',fill='white')
  for row,f in enumerate(fs):
   for col,rec in enumerate(records):
    img=Image.open(p/mode/f'{si+1:02}'/rec['view']/f'{f:03}.png').convert('RGB');img.thumbnail((w,w));x=col*w;y=row*h+40;im.paste(img,(x,y));d.text((x+4,y+w+2),f'{rec["view"]} / {f}',fill='white')
  im.save(p/f'{mode}-{si+1:02}-{page+1:02}.jpg',quality=90)
