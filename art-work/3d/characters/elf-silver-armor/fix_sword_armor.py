"""Correct only armor/underlayer binding in the rejected sword review; retain source performance."""
import bpy,json,hashlib,math,numpy as np
from pathlib import Path
from mathutils import Matrix,Vector
from mathutils.bvhtree import BVHTree
W=Path(__file__).resolve().parent;P=W.parents[3]/'art-work/2d/characters/elf-silver-armor/sword-armor-fix';P.mkdir(parents=True,exist_ok=True)
BASE=W/'elf-sword-attack-review.blend';bpy.ops.wm.open_mainfile(filepath=str(BASE),load_ui=False);s=bpy.context.scene;s.name='Elf - Sword armor corrected';rig=bpy.data.objects['Elf Quaternius fitted rig'];cloth=bpy.data.objects['Cloth'];face=bpy.data.objects['Face'];armor=bpy.data.objects['ArmChest'];chest=bpy.data.objects['Chest']
def smooth(a,b,x):
 t=max(0,min(1,(x-a)/(b-a)));return t*t*(3-2*t)
def reweight(o,i,blend):
 if blend<1e-7:return False
 v=o.data.vertices[i];weights={o.vertex_groups[g.group].name:g.weight*(1-blend) for g in v.groups};weights['spine_03']=weights.get('spine_03',0)+blend
 for g in o.vertex_groups:g.remove([i])
 for n,w in weights.items():
  if w>1e-7:(o.vertex_groups.get(n) or o.vertex_groups.new(name=n)).add([i],w,'REPLACE')
 return True
# Restrict changes to the connected tunic. Preserve trousers, gloves and hand/sword animation.
parents=list(range(len(cloth.data.vertices)))
def root(i):
 while parents[i]!=i:parents[i]=parents[parents[i]];i=parents[i]
 return i
for e in cloth.data.edges:a,b=map(root,e.vertices);parents[a]=b
comps={}
for v in cloth.data.vertices:comps.setdefault(root(v.index),[]).append(v.index)
tunic=next(ids for ids in comps.values() if min(cloth.data.vertices[i].co.x for i in ids)<-.3 and max(cloth.data.vertices[i].co.x for i in ids)>.3)
changed=[]
for i in tunic:
 v=cloth.data.vertices[i];x,y,z=v.co
 # Full chest-follow under cuirass; gradually return to sleeve and lower skirt.
 blend=(1-smooth(.145,.22,abs(x)))*smooth(.86,.985,z)
 if reweight(cloth,i,blend):changed.append(i)
neck=[]
for v in face.data.vertices:
 blend=1-smooth(1.405,1.46,v.co.z)
 if reweight(face,v.index,blend):neck.append(v.index)
# A rigid helper per pauldron replaces the shearing 75/25 linear skin mixture.
# Keep original shape/materials and add only clearance from the cuirass.
s.frame_set(0)
for o in bpy.context.selected_objects:o.select_set(False)
rig.hide_set(False);rig.select_set(True);bpy.context.view_layer.objects.active=rig;bpy.ops.object.mode_set(mode='EDIT')
for side,sign in [('l',1),('r',-1)]:
 b=rig.data.edit_bones.new('armor_shoulder_'+side);b.head=(sign*.19,.025,1.32);b.tail=(sign*.19,.025,1.42);b.parent=rig.data.edit_bones['root']
bpy.ops.object.mode_set(mode='OBJECT')
verts={};polys={};centers={}
for side,sign in [('l',1),('r',-1)]:
 ids=[v.index for v in armor.data.vertices if v.co.x*sign>0];mapping={v:i for i,v in enumerate(ids)};verts[side]=[armor.data.vertices[i].co.copy() for i in ids];polys[side]=[[mapping[i] for i in p.vertices] for p in armor.data.polygons if all(i in mapping for i in p.vertices)];centers[side]=sum(verts[side],Vector())/len(ids)
 for g in armor.vertex_groups:g.remove(ids)
 (armor.vertex_groups.get('armor_shoulder_'+side) or armor.vertex_groups.new(name='armor_shoulder_'+side)).add(ids,1,'REPLACE')
cache=[]
for f in range(101):
 s.frame_set(f);bpy.context.view_layer.update();dg=bpy.context.evaluated_depsgraph_get();ev=chest.evaluated_get(dg);ci=rig.matrix_world.inverted()@chest.matrix_world;tree=BVHTree.FromPolygons([ci@v.co for v in ev.data.vertices],[list(p.vertices) for p in ev.data.polygons]);row={}
 for side,sign in [('l',1),('r',-1)]:
  A=rig.pose.bones['upperarm_'+side].matrix@rig.data.bones['upperarm_'+side].matrix_local.inverted();B=rig.pose.bones['clavicle_'+side].matrix@rig.data.bones['clavicle_'+side].matrix_local.inverted();mix=np.array(A)*.75+np.array(B)*.25;u,sv,vt=np.linalg.svd(mix[:3,:3]);rot=Matrix(u@vt).to_4x4();c=centers[side];goal=Vector((mix@np.array([*c,1]))[:3]);rot.translation=goal-rot.to_3x3()@c
  chestrot=(rig.pose.bones['spine_03'].matrix@rig.data.bones['spine_03'].matrix_local.inverted()).to_3x3();direction=(chestrot@Vector((sign,0,.45))).normalized();dist=0
  for step in range(61):
   dist=step*.002;vv=[rot@v+direction*dist for v in verts[side]];other=BVHTree.FromPolygons(vv,polys[side])
   if not tree.overlap(other):break
  assert step<60,(f,side,dist)
  row[side]={'matrix':rot,'direction':direction,'required':dist+.002}
 cache.append(row)
# Envelope smooths clearance without ever undershooting its required value.
shifts={side:[] for side in ['l','r']}
for side in shifts:
 for f in range(101):
  shifts[side].append(max(cache[j%100][side]['required']-.002*abs(j-f) for j in range(f-5,f+6)))
prev={};records=[]
for f,row in enumerate(cache):
 s.frame_set(f)
 for side in ['l','r']:
  d=row[side];M=d['matrix'].copy();M.translation+=d['direction']*shifts[side][f];b=rig.pose.bones['armor_shoulder_'+side];b.matrix=M@b.bone.matrix_local;b.rotation_mode='QUATERNION';b.scale=(1,1,1)
  if side in prev:b.rotation_quaternion.make_compatible(prev[side])
  prev[side]=b.rotation_quaternion.copy()
  for prop in ['location','rotation_quaternion']:b.keyframe_insert(data_path=prop,frame=f)
 records.append({'frame':f,'shoulder_clearance_m':{side:shifts[side][f] for side in shifts}})
for layer in rig.animation_data.action.layers:
 for strip in layer.strips:
  for bag in strip.channelbags:
   for curve in bag.fcurves:
    if 'armor_shoulder_' in curve.data_path:
     for k in curve.keyframe_points:k.interpolation='LINEAR'
s.frame_set(0);s['status']='Sword armor corrective binding; original attack retained; pending visual review'
bpy.ops.wm.save_as_mainfile(filepath=str(W/'elf-sword-armor-fixed-review.blend'),compress=True)
report={'source':BASE.name,'source_sha256':hashlib.sha256(BASE.read_bytes()).hexdigest(),'sha256':hashlib.sha256((W/'elf-sword-armor-fixed-review.blend').read_bytes()).hexdigest(),'tunic_reweighted_vertices':len(changed),'neck_reweighted_vertices':len(neck),'pauldron_rigid_helpers':2,'max_clearance_m':{side:max(shifts[side]) for side in shifts},'frames':records,'status':'pending saved-file and visual checks'};(W/'sword-armor-fix-report.json').write_text(json.dumps(report,indent=2));print('ARMOR_FIX',json.dumps({k:v for k,v in report.items() if k!='frames'}),flush=True)
s.render.resolution_x=s.render.resolution_y=720;s.render.resolution_percentage=100;s.cycles.samples=6
for view,loc in [('front',(0,-5,1.55)),('front45',(-4,-5,2)),('back',(0,5,1.6))]:
 s.camera.location=loc;s.camera.rotation_euler=(Vector((0,0,1.25))-s.camera.location).to_track_quat('-Z','Y').to_euler();s.camera.data.ortho_scale=1.35
 for f in [0,28,31,34,41,51]:
  s.frame_set(f);s.render.filepath=str(P/f'after-{view}-{f:03}.png');bpy.ops.render.render(write_still=True)
