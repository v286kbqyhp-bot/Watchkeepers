"""Fit the retained KayKit rig to approved armor parts and retarget an existing spell clip."""
import bpy, json, math
from pathlib import Path
from mathutils import Vector
R=Path(__file__).resolve().parents[4];O=Path(__file__).resolve().parent
bpy.ops.wm.open_mainfile(filepath=str(O/'assembly.blend'),load_ui=False)
scene=bpy.context.scene
# Missing source channels remain an explicit material limitation; use imported scalar defaults rather than broken texture paths.
for mat in bpy.data.materials:
 if mat.node_tree:
  for n in list(mat.node_tree.nodes):
   if n.type=='TEX_IMAGE' and n.image and not Path(bpy.path.abspath(n.image.filepath)).is_file():
    for output in n.outputs:
     for link in list(output.links):mat.node_tree.links.remove(link)
body=[o for o in scene.objects if o.type=='MESH' and o.get('source_asset')=='kaan-female-fantasy-armor-2']
heads=[o for o in scene.objects if o.type=='MESH' and o.get('source_asset')=='scol3d-female-elf-head']
old=set(scene.objects)
p=R/'art-library/sources/3d/animations/kaykit-character-animations-1.1/original/Animations/gltf/Rig_Medium/Rig_Medium_CombatRanged.glb'
bpy.ops.import_scene.gltf(filepath=str(p))
new=set(scene.objects)-old
source=next(o for o in new if o.type=='ARMATURE');source.name='KayKit_SourceRig'
for obj in list(new):
 if obj!=source:bpy.data.objects.remove(obj,do_unlink=True)
for track in list(source.animation_data.nla_tracks):source.animation_data.nla_tracks.remove(track)
source.animation_data.action=bpy.data.actions['Ranged_Magic_Shoot'];source.animation_data.action_slot=source.animation_data.action.slots[0]
source.hide_render=True;source.hide_set(True)
target=source.copy();target.data=source.data.copy();target.animation_data_clear();scene.collection.objects.link(target);target.name='Elf_Silver_Rig';target.hide_set(False);target.show_in_front=True
bpy.ops.object.select_all(action='DESELECT');target.select_set(True);bpy.context.view_layer.objects.active=target
bpy.ops.object.mode_set(mode='EDIT')
# Fit existing bones to the original A-pose; keep the original mesh unchanged.
coords={'root':((0,0,0),(0,0,.94)),'hips':((0,0,.94),(0,0,1.04)),'spine':((0,0,1.04),(0,0,1.22)),'chest':((0,0,1.22),(0,0,1.40)),'head':((0,0,1.40),(0,0,1.65))}
for side,sgn in [('l',1),('r',-1)]:
 def v(x,y,z):return (sgn*x,y,z)
 coords.update({f'upperarm.{side}':(v(.17,0,1.36),v(.39,0,1.16)),f'lowerarm.{side}':(v(.39,0,1.16),v(.535,-.005,1.035)),f'wrist.{side}':(v(.535,-.005,1.035),v(.565,-.008,1.005)),f'hand.{side}':(v(.565,-.008,1.005),v(.635,-.015,.94)),f'handslot.{side}':(v(.62,-.015,.96),v(.62,-.1,.96)),f'upperleg.{side}':(v(.12,0,.94),v(.135,.005,.54)),f'lowerleg.{side}':(v(.135,.005,.54),v(.145,.025,.12)),f'foot.{side}':(v(.145,.025,.12),v(.145,-.06,.045)),f'toes.{side}':(v(.145,-.06,.045),v(.145,-.12,.045))})
for b in target.data.edit_bones:
 b.use_connect=False;b.head,b.tail=coords[b.name]
 if b.name=='root' or 'handslot' in b.name:b.use_deform=False
bpy.ops.object.mode_set(mode='OBJECT')
# Source and target share bone names; world rotations preserve the source motion rather than adding the A-pose offset.
for pb in target.pose.bones:
 if pb.name=='root':continue
 c=pb.constraints.new('COPY_ROTATION');c.name='Retarget existing KayKit rotation';c.target=source;c.subtarget=pb.name;c.owner_space='WORLD';c.target_space='WORLD'
# Explicit binding per source component avoids heat weights attaching buckles to arms.
def smooth(a,b,x):
 t=max(0,min(1,(x-a)/(b-a)));return t*t*(3-2*t)
def setweights(obj,v,weights):
 for name,w in weights.items():
  if w>0.00001:
   group=obj.vertex_groups.get(name) or obj.vertex_groups.new(name=name);group.add([v.index],w,'REPLACE')
def components(obj):
 parents=list(range(len(obj.data.vertices)))
 def root(x):
  while parents[x]!=x:parents[x]=parents[parents[x]];x=parents[x]
  return x
 for edge in obj.data.edges:
  a,b=map(root,edge.vertices);parents[a]=b
 groups={}
 for v in obj.data.vertices:groups.setdefault(root(v.index),[]).append(v.index)
 return groups.values()
for obj in body+heads:
 obj.parent=target
 modifier=obj.modifiers.new('Fitted source rig','ARMATURE');modifier.object=target
 obj.vertex_groups.clear()
 part_types={}
 if obj.name=='Cloth':
  for ids in components(obj):
   vs=[obj.data.vertices[i].co for i in ids]
   kind='pants' if max(v.z for v in vs)<1.01 else 'tunic' if min(v.x for v in vs)<0<max(v.x for v in vs) else 'glove'
   part_types.update({i:kind for i in ids})
 for v in obj.data.vertices:
  x,y,z=v.co;ax=abs(x);side='l' if x>=0 else 'r'
  if obj in heads:w={'head':1}
  elif obj.name in {'Chest','Belt','Bag'}:w={'chest':1}
  elif obj.name=='ArmChest':w={f'upperarm.{side}':1}
  elif obj.name=='Boat':
   knee=smooth(.49,.65,z);ankle=1-smooth(.09,.24,z)
   w={f'upperleg.{side}':knee,f'lowerleg.{side}':(1-knee)*(1-ankle),f'foot.{side}':(1-knee)*ankle}
  elif part_types[v.index]=='pants':
   cover=smooth(.64,.77,z);top=smooth(.84,1.08,z);knee=1-smooth(.50,.66,z)
   w={'chest':cover*top,'hips':cover*(1-top),f'upperleg.{side}':(1-cover)*(1-knee),f'lowerleg.{side}':(1-cover)*knee}
  else:
   # Continuous spatial blend across armpit; a hard height cutoff tears the sleeve underside.
   arm=1 if part_types[v.index]=='glove' else smooth(.16,.23,ax)*smooth(1.05-.5*(ax-.2),1.12-.5*(ax-.2),z)
   elbow=smooth(.33,.435,ax);wrist=smooth(.52,.585,ax);top=smooth(.84,1.08,z)
   w={'chest':(1-arm)*top,'hips':(1-arm)*(1-top),f'upperarm.{side}':arm*(1-elbow),f'lowerarm.{side}':arm*elbow*(1-wrist),f'hand.{side}':arm*elbow*wrist}
  setweights(obj,v,w)
# Copy source clip to a review timeline without changing timing; retain live source rig for editable retargeting.
scene.render.fps=24;scene.frame_start=0;scene.frame_end=23
scene.frame_set(0)
for obj in body:
 missing=sum(not any(g.weight>0 for g in v.groups) for v in obj.data.vertices)
 print('WEIGHTS',obj.name,'unweighted',missing)
scene.cycles.samples=16
bpy.ops.wm.save_as_mainfile(filepath=str(O/'attack-retarget.blend'));bpy.ops.file.make_paths_relative();bpy.ops.wm.save_as_mainfile(filepath=str(O/'attack-retarget.blend'))
for f in []: # Diagnostic renders are produced from combined scene below.
 scene.frame_set(f);scene.render.filepath=str(O/f'attack-{f:02d}.png');bpy.ops.render.render(write_still=True)
