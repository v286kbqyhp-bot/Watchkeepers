"""Repair lower cuirass and covered waist attachment. Preserve face and original body motion."""
import bpy,json,hashlib,numpy as np
from pathlib import Path
from mathutils import Vector
W=Path(__file__).resolve().parent;P=W.parents[3]/'art-work/2d/characters/elf-silver-armor/sword-lower-armor';P.mkdir(parents=True,exist_ok=True)
BASE=W/'elf-sword-attack-review.blend';bpy.ops.wm.open_mainfile(filepath=str(BASE),load_ui=False);s=bpy.context.scene;s.name='Elf - Sword lower armor corrected';rig=bpy.data.objects['Elf Quaternius fitted rig']
print('SPINE',[(b.name,list(b.head_local),list(b.tail_local)) for b in rig.data.bones if b.name.startswith(('spine','pelvis'))],flush=True)
def smooth(a,b,x):
 t=max(0,min(1,(x-a)/(b-a)));return t*t*(3-2*t)
changed={}
for name in ['Chest','Belt','Bag']:
 o=bpy.data.objects[name];count=0
 for v in o.data.vertices:
  z=v.co.z
  # Lower overlapping lames and belt follow the lumbar region, upper breastplate stays rigid.
  mix=smooth(1.075,1.19,z)
  if mix>=1:continue
  for group in o.vertex_groups:group.remove([v.index])
  for n,w in [('spine_01',1-mix),('spine_03',mix)]:
   if w>0:(o.vertex_groups.get(n) or o.vertex_groups.new(name=n)).add([v.index],w,'REPLACE')
  count+=1
 changed[name]=count
# Match only the covered tunic waist to its armor layer; keep hem, sleeves and trousers.
o=bpy.data.objects['Cloth'];parent=list(range(len(o.data.vertices)))
def root(i):
 while parent[i]!=i:parent[i]=parent[parent[i]];i=parent[i]
 return i
for e in o.data.edges:a,b=map(root,e.vertices);parent[a]=b
comps={}
for v in o.data.vertices:comps.setdefault(root(v.index),[]).append(v.index)
tunic=next(ids for ids in comps.values() if min(o.data.vertices[i].co.x for i in ids)<-.3 and max(o.data.vertices[i].co.x for i in ids)>.3)
count=0
for i in tunic:
 v=o.data.vertices[i];x,y,z=v.co;factor=smooth(.82,.99,z)*(1-smooth(.145,.20,abs(x)))*(1-smooth(1.19,1.21,z))
 if factor<1e-6:continue
 mix=smooth(1.075,1.19,z);weights={o.vertex_groups[g.group].name:g.weight*(1-factor) for g in v.groups};weights['spine_01']=weights.get('spine_01',0)+(1-mix)*factor;weights['spine_03']=weights.get('spine_03',0)+mix*factor
 for g in o.vertex_groups:g.remove([i])
 for n,value in weights.items():
  if value>1e-7:(o.vertex_groups.get(n) or o.vertex_groups.new(name=n)).add([i],value,'REPLACE')
 count+=1
changed['Cloth covered waist']=count
# The dark patches were the inner trouser waistband crossing the outer tunic.
# Match both layers in the waistband only; preserve the thigh/knee/boot motion.
trousers=next(ids for ids in comps.values() if min(o.data.vertices[i].co.z for i in ids)<.6 and max(o.data.vertices[i].co.z for i in ids)<1.05)
count=0
for i in trousers:
 v=o.data.vertices[i];x,y,z=v.co;factor=smooth(.82,.99,z)*(1-smooth(.145,.20,abs(x)))
 if factor<1e-6:continue
 mix=smooth(1.075,1.19,z);weights={o.vertex_groups[g.group].name:g.weight*(1-factor) for g in v.groups};weights['spine_01']=weights.get('spine_01',0)+(1-mix)*factor;weights['spine_03']=weights.get('spine_03',0)+mix*factor
 for g in o.vertex_groups:g.remove([i])
 for n,value in weights.items():
  if value>1e-7:(o.vertex_groups.get(n) or o.vertex_groups.new(name=n)).add([i],value,'REPLACE')
 count+=1
changed['Cloth inner waistband']=count
vg=o.vertex_groups.new(name='Waist transition smoothing')
for i in tunic:
 v=o.data.vertices[i];factor=smooth(.76,.84,v.co.z)*(1-smooth(.98,1.10,v.co.z))*(1-smooth(.16,.26,abs(v.co.x)))
 if factor>1e-6:vg.add([i],factor,'REPLACE')
m=o.modifiers.new('Waist transition - corrective smoothing','CORRECTIVE_SMOOTH');m.factor=.6;m.iterations=8;m.smooth_type='LENGTH_WEIGHTED';m.vertex_group=vg.name

s.frame_set(0);s['status']='Waist armor binding correction only; face, hair, sleeves, hem, limbs and original sword motion unchanged; pending review'
bpy.ops.wm.save_as_mainfile(filepath=str(W/'elf-sword-lower-armor-review.blend'),compress=True)
report={'source':BASE.name,'source_sha256':hashlib.sha256(BASE.read_bytes()).hexdigest(),'sha256':hashlib.sha256((W/'elf-sword-lower-armor-review.blend').read_bytes()).hexdigest(),'reweighted_vertices':changed,'scope':'Chest/Belt/Bag lower attachment only; no geometry/face/body-action change; covered tunic waist follows same armor attachment','status':'pending visual checks'};(W/'sword-lower-armor-report.json').write_text(json.dumps(report,indent=2));print('REPORT',json.dumps(report),flush=True)
s.render.resolution_x=s.render.resolution_y=640;s.render.resolution_percentage=100;s.cycles.samples=5;s.cycles.use_denoising=True
for view,loc in [('front45',(-4,-5,1.8)),('back45',(4,5,1.8)),('front',(0,-5,1.4))]:
 s.camera.location=loc;s.camera.rotation_euler=(Vector((0,0,1.08))-s.camera.location).to_track_quat('-Z','Y').to_euler();s.camera.data.ortho_scale=1.4
 for f in [0,41]:
  s.frame_set(f);s.render.filepath=str(P/f'{view}-{f:03}.png');bpy.ops.render.render(write_still=True)
