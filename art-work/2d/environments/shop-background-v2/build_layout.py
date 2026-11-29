"""Arrange approved sprite parts; verify their lowest opaque feet against 3D face data."""
from PIL import Image
from pathlib import Path
import json, shutil
ROOT=Path(__file__).resolve().parents[4]
w=ROOT/'art-work/2d/environments/shop-background-v2';p=w/'sprites';g=ROOT/'game/shop/background_review'
support=Image.open(p/'WideShelf_support.png').convert('RGBA')
ys=[y for y in range(support.height) if sum(support.getpixel((x,y))[0]>127 and support.getpixel((x,y))[3]>127 for x in range(support.width))>480]
bands=[]
for y in ys:
 if not bands or y>bands[-1][-1]+1:bands.append([y])
 else:bands[-1].append(y)
assert len(bands)==3,bands
shelf_y=32
layers=[dict(key='continuous_shelf_two_outer_posts',asset='WideShelf',position=[0,shelf_y],role=1)]
patterns=[
 ['SmallBottles_1','Potion_4','Potion_1','Pot_1','Bottle_1','Scroll_1','Potion_2','Pouch_Large','SmallBottle','Chalice','Vase_2','Potion_1','Rope_3'],
 ['Vase_4','Potion_1','Cauldron','Candle_2','Bottle_1','Potion_4','SmallBottle','Bag','Chalice','Potion_2','Scroll_2','Pot_1','Rope_2'],
 ['CandleStick_Triple','SmallBottles_1','Potion_1','Potion_4','Pot_1','Potion_2','Scroll_2','Bottle_1','SmallBottle','Vase_2','Pouch_Large','Rope_2']]
checks=[];errors=[]
for row,(band,pattern) in enumerate(zip(bands,patterns)):
 contact=shelf_y+band[-1]-1
 x=12;index=0
 while True:
  id=pattern[index%len(pattern)];im=Image.open(p/(id+'.png')).convert('RGBA')
  if x+im.width>528:break
  y=contact-im.height+1
  foot=[fx for fx in range(im.width) if im.getpixel((fx,im.height-1))[3]>127]
  invalid=[fx for fx in foot if support.getpixel((x+fx,band[-1]))[0]<128]
  if invalid:errors.append(f'{row}/{id}: {len(invalid)} unsupported foot pixels')
  key=f'stock_r{row}_{index:02}_{id}'
  layers.append(dict(key=key,asset=id,position=[x,y],role=2,row=row,support_y=contact+1))
  checks.append(dict(key=key,base_y=contact,support_y=contact+1,foot_pixels=len(foot),unsupported_pixels=len(invalid)))
  x+=im.width+3;index+=1
layers.append(dict(key='ceiling_from_original_stall_cloth',asset='Ceiling',position=[-6,-22],role=4))
layers.append(dict(key='hanging_chandelier_texture',asset='Chandelier',position=[230,-18],role=3))
old=json.loads((ROOT/'art-work/2d/environments/shop-background-v1/layout.json').read_text())
layout=dict(native_size=[640,360],clear_color='241b1a',layers=layers,counter_position=[-10,164],flames=[[x-50,y] for x,y in old['flames']],light_origin=[270,40],
 ui_reserved=[dict(key='BuySellReserved',rect=[548,175,88,60]),dict(key='RefreshReserved',rect=[548,260,88,45]),dict(key='SettingsReserved',rect=[614,4,22,22]),dict(key='DustReserved',rect=[480,4,126,24])],
 right_button_strip=[548,160,92,200],books_used=False,merchant_added=False,foreground_goods_added=False,visual_approval=False,lighting='native 2D point light, PCF13 soft shadows, shared reduced normal strength')
for target in [w/'layout.json',g/'layout.json']:target.write_text(json.dumps(layout,indent=2,ensure_ascii=False)+'\n')
for source in p.glob('*.png'):shutil.copy2(source,g/'sprites'/source.name)
(w/'support-validation.json').write_text(json.dumps(dict(method='visible horizontal geometric face mask; each lowest opaque foot pixel tested on the next pixel row',support_bands=bands,shelf_position=[0,shelf_y],items=checks,failures=errors),indent=2)+'\n')
manifest=json.loads((ROOT/'art-work/2d/environments/shop-background-v1/export-manifest.json').read_text())
manifest['assets']=json.loads((w/'structure-manifest.json').read_text())['assets']
manifest.update(geometry_changed=True,geometry_changes='One widened shelf and original stall roof triangles only; no new geometry',visual_approval=False,depth_write='opaque export pipeline, ALPHA output removed to avoid original backboard covering front rails')
(w/'export-manifest.json').write_text(json.dumps(manifest,indent=2,ensure_ascii=False)+'\n')
print('stock_count',len(checks),'support_failures',errors,'reserved_right_strip',layout['right_button_strip'])
assert not errors
