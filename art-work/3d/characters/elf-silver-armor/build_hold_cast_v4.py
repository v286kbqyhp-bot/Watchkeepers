"""V4 diagnostic: length-aware weight donor; Quaternius rig; approved reach/hold/floating-staff cast."""
import bpy, math, json, sys
from pathlib import Path
from mathutils import Vector, Matrix
from mathutils.kdtree import KDTree
from bpy_extras.object_utils import world_to_camera_view
R=Path(__file__).resolve().parents[4];O=Path(__file__).resolve().parent
P=R/'art-work/2d/characters/elf-silver-armor/hold-cast-v4';P.mkdir(parents=True,exist_ok=True)
bpy.ops.wm.open_mainfile(filepath=str(O/'assembly.blend'),load_ui=False)
s=bpy.context.scene;s.render.fps=30
meshes=[o for o in s.objects if o.type=='MESH'];armor=[o for o in meshes if o.get('source_asset')=='kaan-female-fantasy-armor-2'];heads=[o for o in meshes if o not in armor]
for m in bpy.data.materials:
 if m.node_tree:
  for n in m.node_tree.nodes:
   if n.type=='TEX_IMAGE' and n.image and not Path(bpy.path.abspath(n.image.filepath)).is_file():
    for output in n.outputs:
     for link in list(output.links):m.node_tree.links.remove(link)
old=set(s.objects)
bpy.ops.import_scene.gltf(filepath=str(R/'art-library/sources/3d/animations/quaternius-ual1-standard/original/Unreal-Godot/UAL1_Standard.glb'))
new=set(s.objects)-old;src=next(o for o in new if o.type=='ARMATURE');donor=next(o for o in new if o.type=='MESH')
src.name='Quaternius original motion';src.hide_render=True
for t in list(src.animation_data.nla_tracks):src.animation_data.nla_tracks.remove(t)
for a in bpy.data.actions:a.use_fake_user=True
src.animation_data.action=None
for pb in src.pose.bones:pb.matrix_basis=Matrix.Identity(4)
rest={b.name:b.matrix_local.copy() for b in src.data.bones}
tgt=src.copy();tgt.data=src.data.copy();tgt.animation_data_clear();s.collection.objects.link(tgt);tgt.name='Elf Quaternius fitted rig';tgt.show_in_front=True
coords={'root':((0,0,0),(0,.9181,0)),'pelvis':((0,.025,.94),(0,.015,1.04)),'spine_01':((0,.015,1.04),(0,.005,1.13)),'spine_02':((0,.005,1.13),(0,.005,1.22)),'spine_03':((0,.005,1.22),(0,.01,1.37)),'neck_01':((0,.01,1.37),(0,0,1.44)),'Head':((0,0,1.44),(0,0,1.53))}
hand_maps={}
for side,sign in [('l',1),('r',-1)]:
 def v(x,y,z):return (sign*x,y,z)
 coords.update({f'clavicle_{side}':(v(.02,.01,1.35),v(.16,.035,1.34)),f'upperarm_{side}':(v(.16,.035,1.34),v(.36,.015,1.155)),f'lowerarm_{side}':(v(.36,.015,1.155),v(.535,-.06,1.04)),f'thigh_{side}':(v(.12,0,.94),v(.135,.005,.54)),f'calf_{side}':(v(.135,.005,.54),v(.145,.025,.12)),f'foot_{side}':(v(.145,.025,.12),v(.145,-.06,.045)),f'ball_{side}':(v(.145,-.06,.045),v(.145,-.12,.045)),f'ball_leaf_{side}':(v(.145,-.12,.045),v(.145,-.18,.045))})
 old_hand=src.data.bones['hand_'+side].head_local
 hand_maps[side]=Matrix.Translation(v(.535,-.06,1.04))@Matrix.Rotation(math.radians(-12*sign),4,'Z')@Matrix.Rotation(math.radians(37*sign),4,'Y')@Matrix.Scale(.52,4)@Matrix.Translation(-old_hand)
bpy.ops.object.select_all(action='DESELECT');tgt.select_set(True);bpy.context.view_layer.objects.active=tgt;bpy.ops.object.mode_set(mode='EDIT')
for b in tgt.data.edit_bones:
 b.use_connect=False
 if b.name in coords:
  h,t=map(Vector,coords[b.name]);old_h=b.head.copy();old_vec=b.tail-b.head;new_vec=t-h
  trans=Matrix.Translation(h)@old_vec.rotation_difference(new_vec).to_matrix().to_4x4()@Matrix.Scale(new_vec.length/old_vec.length,4)@Matrix.Translation(-old_h)
  b.transform(trans)
 else:b.transform(hand_maps[b.name[-1]])
 b.use_deform=b.name!='root' and '_leaf' not in b.name
bpy.ops.object.mode_set(mode='OBJECT')
# Warp the original skinned mannequin into fitted rest shape solely as a weight donor.
# Bone rest matrices omit length: scale donor offsets as well as joint positions.
transforms={b.name:tgt.data.bones[b.name].matrix_local@Matrix.Scale(tgt.data.bones[b.name].length/b.length,4)@b.matrix_local.inverted() for b in src.data.bones}
kd=KDTree(len(donor.data.vertices));weights=[]
for v in donor.data.vertices:
 w={donor.vertex_groups[g.group].name:g.weight for g in v.groups if g.weight>1e-6};total=sum(w.values());p=Vector((0,0,0))
 for n,val in w.items():p+=(transforms[n]@(donor.matrix_world@v.co))*(val/total)
 kd.insert(p,v.index);weights.append(w)
kd.balance()
def smooth(a,b,x):
 t=max(0,min(1,(x-a)/(b-a)));return t*t*(3-2*t)
def groups(obj):
 ids=list(range(len(obj.data.vertices)))
 def root(x):
  while ids[x]!=x:ids[x]=ids[ids[x]];x=ids[x]
  return x
 for e in obj.data.edges:a,b=map(root,e.vertices);ids[a]=b
 d={}
 for v in obj.data.vertices:d.setdefault(root(v.index),[]).append(v.index)
 return d.values()
for obj in meshes:
 obj.parent=tgt;obj.vertex_groups.clear();mod=obj.modifiers.new('Source-weight transferred skin','ARMATURE');mod.object=tgt;mod.use_deform_preserve_volume=True
 kinds={}
 if obj.name=='Cloth':
  for ids in groups(obj):
   vs=[obj.data.vertices[i].co for i in ids];kind='pants' if max(v.z for v in vs)<1.01 else 'tunic' if min(v.x for v in vs)<0<max(v.x for v in vs) else 'glove';kinds.update({i:kind for i in ids})
 for v in obj.data.vertices:
  x,y,z=v.co;ax=abs(x);side='l' if x>=0 else 'r'
  if obj in heads:w={'Head':1}
  elif obj.name in ['Chest','Belt','Bag']:w={'spine_03':1}
  elif obj.name=='ArmChest':w={f'upperarm_{side}':.75,f'clavicle_{side}':.25}
  else:
   w={};total=0
   for point,index,d in kd.find_n(v.co,4):
    factor=1/max(d,.0001)**3;total+=factor
    for bone,value in weights[index].items():w[bone]=w.get(bone,0)+value*factor
   w={bone:value/total for bone,value in w.items()}
   if obj.name=='Cloth' and kinds[v.index] in ['pants','tunic'] and ax<.23 and z<1.12:
    top=smooth(.84,1.08,z);coverage=1 if kinds[v.index]=='tunic' else smooth(.64,.77,z)
    w={n:value*(1-coverage) for n,value in w.items()};w['spine_03']=w.get('spine_03',0)+coverage*top;w['pelvis']=w.get('pelvis',0)+coverage*(1-top)
  if obj.name=='Cloth' and kinds[v.index]=='tunic':
   coverage=(1-smooth(.14,.22,ax))*smooth(1.08,1.12,z)
   w={n:value*(1-coverage) for n,value in w.items()};w['spine_03']=w.get('spine_03',0)+coverage
  total=sum(w.values())
  for name,value in w.items():
   if value>1e-5:
    vg=obj.vertex_groups.get(name) or obj.vertex_groups.new(name=name);vg.add([v.index],value/total,'REPLACE')
for o in new:
 if o!=src:bpy.data.objects.remove(o,do_unlink=True)
# Motion source sequence, including the user-requested fixed reach pose during charge.
sequence=[]
for f in range(15):sequence.append(('idle','Idle_Loop',f,0,0))
for f in range(17):sequence.append(('reach','Spell_Simple_Enter',f,0,0))
for f in range(45):sequence.append(('hold','Spell_Simple_Idle_Loop',0,0,0))
for f in range(30):sequence.append(('charge','Spell_Simple_Idle_Loop',0,(f+1)/30,0))
for f in range(16):sequence.append(('release','Spell_Simple_Shoot',f,1-f/15,0))
for f in range(14):sequence.append(('recover','Spell_Simple_Exit',f,0,0))
for f in range(15):sequence.append(('idle','Idle_Loop',f,0,0))
# Sample whole source poses, not a few rotation channels: pelvis translation remains part of the motion.
samples=[]
for phase,name,frame,charge,flash in sequence:
 action=bpy.data.actions[name];src.animation_data.action=action;src.animation_data.action_slot=action.slots[0];s.frame_set(frame);bpy.context.view_layer.update()
 samples.append({b.name:b.matrix.copy() for b in src.pose.bones})
# Write target bone basis using explicit parent/rest conversions; no live copy constraints or fixed-foot IK.
arm_names={n for n in rest if n.startswith(('upperarm','lowerarm','hand','index','middle','ring','pinky','thumb'))}
for frame,pose in enumerate(samples):
 s.frame_set(frame);world={}
 for pb in tgt.pose.bones:
  b=pb.bone;name=pb.name;M=pose[name];q=M.to_quaternion()
  if name not in arm_names:q=q@rest[name].to_quaternion().inverted()@b.matrix_local.to_quaternion()
  if name=='root':head=M.translation.copy()
  elif name=='pelvis':head=b.head_local+(M.translation-rest[name].translation)*( .94/.9167 )
  else:head=(world[b.parent.name]@tgt.data.bones[b.parent.name].matrix_local.inverted())@b.head_local
  desired=Matrix.Translation(head)@q.to_matrix().to_4x4();world[name]=desired
  kwargs={'parent_matrix':world[b.parent.name],'parent_matrix_local':b.parent.matrix_local} if b.parent else {}
  pb.matrix_basis=b.convert_local_to_pose(desired,b.matrix_local,invert=True,**kwargs)
  pb.rotation_mode='QUATERNION'
  for prop in ['location','rotation_quaternion','scale']:pb.keyframe_insert(data_path=prop,frame=frame)
tgt.animation_data.action.name='Approved Reach Hold Charge Release';src.hide_set(True)
# Existing staff, kept independent from the character's hands. Discard the rejected sweeping motion only in this new draft.
names=['StaffRig','GemRig','01 | Solid continuous wood shaft','05 | FLOATING CUT GEM','W083 A | Complete root cradle','W083 B | Complete root cradle','W088 | Natural root transition']
with bpy.data.libraries.load(str(R/'art-work/3d/weapons/root-crystal-staff/staff_anim.blend'),link=False) as (a,b):b.objects=names
for o in b.objects:s.collection.objects.link(o)
staff=bpy.data.objects['StaffRig'];gem=bpy.data.objects['GemRig'];staff.animation_data_clear();gem.animation_data_clear()
staff.location=(0,0,.72);staff.rotation_euler=(0,0,0);gem.rotation_euler=(0,0,0)
mount=bpy.data.objects.new('Independent floating staff',None);s.collection.objects.link(mount);mount.scale=(.64,)*3;staff.parent=mount;staff.matrix_parent_inverse=Matrix.Identity(4)
meta=[]
for f,(phase,name,sf,charge,flash) in enumerate(sequence):
 s.frame_set(f)
 # A fixed front position during hold and charge, with only a small release response.
 t=0 if f<15 else smooth(15,32,f) if f<32 else 1 if phase in ['hold','charge','release'] else 1-smooth(123,137,f) if phase=='recover' else 0
 mount.location=Vector((-.50,-.12,.16)).lerp(Vector((-.28,-.72,.12)),t);mount.rotation_euler=(0,0,0)
 if phase=='release':
  flash=[.15,.45,.72,1,.65,.3,.1]+[0]*9;flash=flash[sf];mount.rotation_euler.x=math.radians(5)*math.sin(math.pi*sf/15)
 mount.keyframe_insert(data_path='location',frame=f);mount.keyframe_insert(data_path='rotation_euler',frame=f)
 # Grounding offsets only whole-character height; source limb rotations and weight shift are retained.
 bpy.context.view_layer.update();eo=bpy.data.objects['Boat'].evaluated_get(bpy.context.evaluated_depsgraph_get());zmin=min((eo.matrix_world@v.co).z for v in eo.data.vertices)
 tgt.location.z-=zmin;tgt.keyframe_insert(data_path='location',frame=f)
 meta.append({'frame':f,'phase':phase,'source_action':name,'source_frame':sf,'charge':charge,'flash':flash})
cam=s.camera;cam.location=(3.1,-5.5,2.5);cam.rotation_euler=(Vector((-.15,-.18,.85))-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.ortho_scale=2.3
s.frame_start=0;s.frame_end=len(sequence)-1;s.render.resolution_x=640;s.render.resolution_y=640;s.cycles.samples=16
s['status']='V4 binding diagnostic: approved original Quaternius reach/hold; independent floating staff; visual verification pending'
s.frame_set(50)
for screen in bpy.data.screens:
 for area in screen.areas:
  if area.type=='VIEW_3D':area.spaces.active.region_3d.view_perspective='CAMERA';area.spaces.active.overlay.show_overlays=False
bpy.ops.wm.save_as_mainfile(filepath=str(O/'hold-cast-v4.blend'));bpy.ops.file.make_paths_relative();bpy.ops.wm.save_as_mainfile(filepath=str(O/'hold-cast-v4.blend'))
for f in [0,60]:
 s.frame_set(f);s.render.filepath=str(P/f'pose-{f:03d}.png');bpy.ops.render.render(write_still=True)
(P/'timing.json').write_text(json.dumps({'fps':30,'frames':meta,'effects_source':'game/weapons/staff_pixel_preview/staff_fx_overlay.gd','effects_integrated':False},ensure_ascii=False,indent=2)+'\n')
