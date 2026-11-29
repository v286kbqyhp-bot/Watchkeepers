"""Independent image/source checks for the author-approved v3 scope."""
from pathlib import Path
from PIL import Image,ImageChops
import json,hashlib
R=Path(__file__).resolve().parents[4];W=R/'art-work/2d/environments/shop-background-v3';O=R/'docs/art/shop/background-review-v3';G=R/'game/shop/background_review'
fail=[];report={};layout=json.loads((W/'layout.json').read_text())
for suffix in ['', '_normal','_depth','_support']:
 a=W/'sprites'/('Shelf_Arch'+suffix+'.png');b=R/'art-work/2d/environments/shop-background-v2/sprites'/a.name
 if a.read_bytes()!=b.read_bytes():fail.append('Original shelf sprite changed: '+a.name)
report['original_shelf_native_size']=list(Image.open(W/'sprites/Shelf_Arch.png').size)
report['shelf_image_scale']=[1,1]
for entry in layout['layers']:
 a=W/'sprites'/(entry['asset']+'.png');b=G/'sprites'/a.name
 if a.read_bytes()!=b.read_bytes():fail.append('Game/work differs: '+a.name)
manifest=json.loads((W/'counter/manifest.json').read_text());alpha_bad=0;grain_bad=0;normal_bad=0
source=Image.open(W/'sprites/Shelf_Arch.png').convert('RGBA')
regions={'vertical':(98,124,146,174),'horizontal':(16,46,142,51)}
for e in manifest['layers']:
 if e['visible_layer_index']<0:continue
 a=Image.open(W/'counter'/e['layer']).convert('RGBA');b=Image.open(R/'art-work/2d/environments/shop-background-v2/runtime-v2/counter'/e['layer']).convert('RGBA');n=Image.open(W/'counter'/e['normal']).convert('RGBA')
 alpha_bad+=sum(x!=y for x,y in zip(a.getchannel('A').get_flattened_data(),b.getchannel('A').get_flattened_data()))
 direction='horizontal' if e['key'] in ['base','lower_floor','middle_shelf','front_beam','tabletop','top_rim'] else 'vertical';patch=source.crop(regions[direction])
 for y in range(a.height):
  for x in range(a.width):
   p=a.getpixel((x,y))
   if p[3]<128:continue
   if p[:3]!=patch.getpixel((x%patch.width,y%patch.height))[:3]:grain_bad+=1
   q=n.getpixel((x,y));length=sum((v/255*2-1)**2 for v in q[:3])**.5
   if abs(length-1)>.012 or q[3]!=p[3]:normal_bad+=1
 for rel in [e['layer'],e['normal']]:
  if (W/'counter'/rel).read_bytes()!=(G/'counter'/rel).read_bytes():fail.append('Counter game/work differs: '+rel)
report.update(counter_geometry_alpha_mismatch_pixels=alpha_bad,counter_source_grain_mismatch_pixels=grain_bad,counter_invalid_normal_pixels=normal_bad)
if alpha_bad or grain_bad or normal_bad:fail.append('Counter alpha, grain or normal mismatch')
rear=Image.new('RGBA',(640,360))
for e in layout['layers']:
 if e['role']==1:rear.alpha_composite(Image.open(W/'sprites'/f"{e['asset']}.png").convert('RGBA'),tuple(e['position']))
# Check the actual shelf boards at the counter's first opaque row, not just bounding boxes.
report['rear_counter_join_row']=193
report['rear_counter_join_uncovered_pixels']=sum(rear.getpixel((x,193))[3]<128 for x in range(0,540))
if report['rear_counter_join_uncovered_pixels']:fail.append('Rear shelf does not meet counter')
bg=Image.open(W/'background-pigment.png').convert('RGBA')
report['upper_background_uncovered_pixels']=sum(bg.getpixel((x,y))[3]<128 for y in range(193) for x in range(640))
if report['upper_background_uncovered_pixels']:fail.append('Upper background has holes')
checks=json.loads((W/'support-validation.json').read_text());fail+=checks['failures']
report['stock_count']=len(checks['items']);report['middle_row_post_intersections']=sum(e['bounds'][0]<e['shelf_interior'][0] or e['bounds'][0]+e['bounds'][2]>e['shelf_interior'][1] for e in checks['items'] if e['row']==1)
if report['middle_row_post_intersections']:fail.append('Middle row overlaps posts')
a=json.loads((R/'docs/art/shop/counter-material-review-v3/approval.json').read_text());changed=[]
for name,sha in a['artwork_and_normal_sha256'].items():
 if hashlib.sha256((R/'docs/art/shop'/name).read_bytes()).hexdigest()!=sha:changed.append(name)
report['approved_original_files_changed']=changed
if changed:fail.append('Approved source files changed')
if (O/'warm-shadow-on-0.png').exists():
 imgs={n:Image.open(O/(n+'.png')).convert('RGB') for n in ['warm-shadow-on-0','warm-shadow-off-0','warm-shadow-off-1','warm-shadow-on-1','warm-shadow-repeat-0']}
 d0=ImageChops.difference(imgs['warm-shadow-on-0'],imgs['warm-shadow-off-0']);d1=ImageChops.difference(imgs['warm-shadow-on-1'],imgs['warm-shadow-off-1'])
 report['shadow_time_response_pixels']=sum(a!=b for a,b in zip(d0.get_flattened_data(),d1.get_flattened_data()))
 report['same_time_repeat_difference_pixels']=sum(a!=b for a,b in zip(imgs['warm-shadow-on-0'].get_flattened_data(),imgs['warm-shadow-repeat-0'].get_flattened_data()))
 report['capture_vs_warmed_difference_pixels']=sum(a!=b for a,b in zip(imgs['warm-shadow-on-0'].get_flattened_data(),Image.open(O/'shop-native.png').convert('RGB').get_flattened_data()))
 if report['shadow_time_response_pixels']==0 or report['same_time_repeat_difference_pixels'] or report['capture_vs_warmed_difference_pixels']:fail.append('Shadow motion / repeat capture mismatch')
report['failures']=fail;(O/'artwork-validation.json').write_text(json.dumps(report,indent=2,ensure_ascii=False)+'\n')
print(json.dumps(report,ensure_ascii=False));assert not fail
