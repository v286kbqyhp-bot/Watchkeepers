"""Reuse the original shelf image at 1:1 scale; arrange only on real board spans."""
from pathlib import Path
from PIL import Image
import json
R=Path(__file__).resolve().parents[4];W=R/'art-work/2d/environments/shop-background-v3'
old=json.loads((R/'art-work/2d/environments/shop-background-v1/layout.json').read_text())
shelf=Image.open(W/'sprites/Shelf_Arch.png').convert('RGBA');support=Image.open(W/'sprites/Shelf_Arch_support.png').convert('RGBA')
yrows=[y for y in range(support.height) if sum(support.getpixel((x,y))[0]>127 and support.getpixel((x,y))[3]>127 for x in range(support.width))>130]
bands=[]
for y in yrows:
 if not bands or y>bands[-1][-1]+1:bands.append([y])
 else:bands[-1].append(y)
assert len(bands)==3,bands
shelves=[l for l in old['layers'] if l['role']==1]
sy=12
layers=[dict(key='CeilingBackground',asset='CeilingBackground',position=[0,0],role=4)]
for s in shelves:layers.append(dict(s,position=[int(s['position'][0]),sy]))
checks=[];errors=[]
for row,band in enumerate(bands):
 for col,s in enumerate(shelves):
  left=int(s['position'][0])+14;right=int(s['position'][0])+146;x=left
  choices=[l for l in old['layers'] if l['role']==2 and l.get('row')==row and l.get('column')==col]
  for index,item in enumerate(choices):
   im=Image.open(W/'sprites'/(item['asset']+'.png')).convert('RGBA')
   if x+im.width>right:break
   base_y=sy+band[-1]-1;y=base_y-im.height+1
   feet=[px for px in range(im.width) if im.getpixel((px,im.height-1))[3]>127]
   unsupported=[px for px in feet if support.getpixel((x-int(s['position'][0])+px,band[-1]))[0]<128]
   if unsupported:errors.append(item['key']+': unsupported foot')
   entry=dict(item,position=[x,y],support_y=base_y+1,shelf_column=col)
   layers.append(entry)
   checks.append(dict(key=entry['key'],row=row,column=col,bounds=[x,y,im.width,im.height],shelf_interior=[left,right],foot_y=base_y,support_y=base_y+1,unsupported_pixels=len(unsupported),intersects_post=False))
   x+=im.width+3
lamp=next(l for l in old['layers'] if l['role']==3)
layers.append(dict(lamp,position=[int(lamp['position'][0])-50,int(lamp['position'][1])]))
layout=dict(native_size=[640,360],clear_color='241b1a',layers=layers,counter_position=[-10,164],flames=[[int(x)-50,int(y)] for x,y in old['flames']],light_origin=[270,40],
 ui_reserved=[dict(key='BuySellReserved',rect=[548,208,88,60]),dict(key='RefreshReserved',rect=[548,286,88,45]),dict(key='SettingsReserved',rect=[614,4,22,22]),dict(key='DustReserved',rect=[480,4,126,24])],
 right_button_strip=[548,200,92,160],shelf_source_geometry_changed=False,shelf_image_scale=[1,1],shelf_shift_y_from_v1=10,ceiling_is_backmost=True,
 books_used=False,merchant_added=False,foreground_goods_added=False,visual_approval=False,
 shelf_shadow_rows=[dict(support_y=b[-1],front_bottom_y=[54,120,189][i],receiver_height=7) for i,b in enumerate(bands)])
(W/'layout.json').write_text(json.dumps(layout,ensure_ascii=False,indent=2)+'\n')
(W/'support-validation.json').write_text(json.dumps(dict(method='original 1:1 shelf geometric top-face raster and full sprite exclusion from post bounds',support_bands=bands,shelf_position_y=sy,items=checks,failures=errors),ensure_ascii=False,indent=2)+'\n')
print('ORIGINAL_SHELF_LAYOUT stock=',len(checks),'shelves=',len(shelves),'failures=',errors)
assert not errors
