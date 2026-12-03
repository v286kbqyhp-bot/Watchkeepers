"""Adapt the existing Walk_Loop on the approved goblin binding, without scaling bones."""
import bpy, json, hashlib, numpy as np
from pathlib import Path
from mathutils import Matrix, Vector, Quaternion
W=Path(__file__).resolve().parent
BASE=W/'goblin-sword-structure-fixed-review.blend'
base_sha=hashlib.sha256(BASE.read_bytes()).hexdigest()
assert base_sha=='a2af68bbaeaa30ec7e1e4edb48ca930b4cfa09c12aa1fef15678f1c85390a7e6'
bpy.ops.wm.open_mainfile(filepath=str(BASE),load_ui=False)
s=bpy.context.scene;s.frame_set(0)
r=bpy.data.objects['rafa-durand-goblin fitted rig'];src=bpy.data.objects['rafa-durand-goblin source rig']
body=bpy.data.objects['GOBLIN'];cloth=bpy.data.objects['Goblin original waist cloth - sword motion'];sword=bpy.data.objects['SWORD'];meshes=[body,cloth,sword]
base={p.name:p.matrix.copy() for p in r.pose.bones}
def digest(o):
 h=hashlib.sha256();v=np.empty(len(o.data.vertices)*3,np.float32);o.data.vertices.foreach_get('co',v);h.update(v.tobytes())
 for vertex in o.data.vertices:
  for g in vertex.groups:h.update(f'{o.vertex_groups[g.group].name}:{g.weight:.9g};'.encode())
 for uv in o.data.uv_layers:
  a=np.empty(len(uv.data)*2,np.float32);uv.data.foreach_get('uv',a);h.update(a.tobytes())
 return h.hexdigest()
signatures={o.name:digest(o) for o in meshes}
# The approved static carry has a sharp torso/upper-arm weight boundary.
# Relax only connected shoulder skin in this derivative; preserve its geometry,
# rigid accessories, face, legs, and the existing approved source file.
adj=[set() for _ in body.data.vertices]
for e in body.data.edges:
 i,j=e.vertices;adj[i].add(j);adj[j].add(i)
seen=set();components=[]
for i in range(len(adj)):
 if i in seen:continue
 todo=[i];seen.add(i);ids=[]
 while todo:
  j=todo.pop();ids.append(j)
  for k in adj[j]:
   if k not in seen:seen.add(k);todo.append(k)
 components.append(ids)
skin=max(components,key=len);skinset=set(skin)
weld={}
for i in skin:weld.setdefault(tuple(round(x,5) for x in body.data.vertices[i].co),[]).append(i)
for ids in weld.values():
 if len(ids)>1:
  ns=set().union(*(adj[i] for i in ids),ids)
  for i in ids:adj[i].update(ns-{i})
weights=np.zeros((len(body.data.vertices),len(body.vertex_groups)))
for v in body.data.vertices:
 for g in v.groups:weights[v.index,g.group]=g.weight
original_weights=weights.copy()
def smooth(t):t=max(0,min(1,t));return t*t*(3-2*t)
shoulders={}
for i in skin:
 x,y,z=body.data.vertices[i].co
 amount=smooth((abs(x)-.115)/.055)*(1-smooth((abs(x)-.26)/.065))*smooth((z-1.29)/.07)*(1-smooth((z-1.54)/.07))
 if amount>0:shoulders[i]=amount
for _ in range(16):
 new=weights.copy()
 for i,amount in shoulders.items():
  ns=[j for j in adj[i] if j in skinset]
  if ns:new[i]=weights[i]*(1-.65*amount)+weights[ns].mean(axis=0)*(.65*amount)
 weights=new
for i in shoulders:
 weights[i]/=weights[i].sum()
 for vg in body.vertex_groups:
  v=float(weights[i,vg.index])
  if v>1e-8:vg.add([i],v,'REPLACE')
  else:vg.remove([i])
updated_signatures={o.name:digest(o) for o in meshes}
keep=set(meshes+[r,src,s.camera])|{o for o in s.objects if o.type=='LIGHT' or o.name=='QA Ground - contact reference only'}
for o in list(bpy.data.objects):
 if o not in keep:bpy.data.objects.remove(o,do_unlink=True)
for m in list(body.modifiers):
 if m.type=='COLLISION':body.modifiers.remove(m)
src.hide_set(False);src.animation_data_create()
for track in list(src.animation_data.nla_tracks):src.animation_data.nla_tracks.remove(track)
source=bpy.data.actions['Walk_Loop'];src.animation_data.action=source;src.animation_data.action_slot=source.slots[0]
last=round(source.frame_range[1]);cache=[]
for f in range(last+1):
 s.frame_set(f);bpy.context.view_layer.update();cache.append({p.name:p.matrix.copy() for p in src.pose.bones})
src.hide_set(True);src.hide_render=True
rest={b.name:b.matrix_local.copy() for b in r.data.bones};srest={b.name:b.matrix_local.copy() for b in src.data.bones};order=[]
def visit(b):
 order.append(b.name)
 for c in b.children:visit(c)
visit(r.data.bones['root'])
upper={'spine_01','spine_02','spine_03','neck_01','Head','upperarm_l','upperarm_r','lowerarm_l','lowerarm_r'}
means={};parentmeans={}
for n in upper:
 parent=src.data.bones[n].parent.name
 qs=[p[parent].to_quaternion().inverted()@p[n].to_quaternion() for p in cache[:-1]]
 for q in qs:q.make_compatible(qs[0])
 mean=Quaternion(np.asarray([tuple(q) for q in qs]).mean(axis=0));mean.normalize();means[n]=mean
 qs=[p[parent].to_quaternion() for p in cache[:-1]]
 for q in qs:q.make_compatible(qs[0])
 mean=Quaternion(np.asarray([tuple(q) for q in qs]).mean(axis=0));mean.normalize();parentmeans[n]=mean
scale=(r.data.bones['thigh_l'].length+r.data.bones['calf_l'].length)/(src.data.bones['thigh_l'].length+src.data.bones['calf_l'].length)
pelvis_mean=Vector(np.asarray([p['pelvis'].translation[:] for p in cache[:-1]]).mean(axis=0))
r.animation_data_clear();r.animation_data_create();a=bpy.data.actions.new('Goblin Walk - fitted sword carry loop');a.use_fake_user=True;a.asset_mark();r.animation_data.action=a
prev={};floor=[]
for f in range(last+1):
 s.frame_set(f);r.location=(0,0,0);world={};pose=cache[f if f<last else 0]
 for n in order:
  pb=r.pose.bones[n];b=pb.bone
  if n=='root':M=rest[n].copy()
  else:
   parent=b.parent.name
   if n=='pelvis':
    q=pose[n].to_quaternion()@srest[n].to_quaternion().inverted()@rest[n].to_quaternion()
    h=rest[n].translation+(pose[n].translation-pelvis_mean)*scale
   elif n.startswith(('thigh_','calf_','foot_','ball_')):
    # Retain anatomical rest roll; transfer the source bone direction change.
    q=pose[n].to_quaternion()@srest[n].to_quaternion().inverted()@rest[n].to_quaternion()
    h=world[parent]@rest[parent].inverted()@rest[n].translation
   else:
    delta=Quaternion()
    if n in upper:
     sp=src.data.bones[n].parent.name
     local=pose[sp].to_quaternion().inverted()@pose[n].to_quaternion()
     sr=parentmeans[n];delta=sr@(local@means[n].inverted())@sr.inverted()
    q=world[parent].to_quaternion()@base[parent].to_quaternion().inverted()@delta@base[n].to_quaternion()
    if n.startswith(('upperarm_','lowerarm_')):
     carry=world[parent].to_quaternion()@base[parent].to_quaternion().inverted()@base[n].to_quaternion()
     q=(carry@Vector((0,1,0))).rotation_difference(q@Vector((0,1,0)))@carry
    h=world[parent]@base[parent].inverted()@base[n].translation
   M=Matrix.Translation(h)@q.to_matrix().to_4x4()
  world[n]=M;kw={'parent_matrix':world[b.parent.name],'parent_matrix_local':rest[b.parent.name]} if b.parent else {}
  pb.matrix_basis=b.convert_local_to_pose(M,b.matrix_local,invert=True,**kw);pb.rotation_mode='QUATERNION';pb.scale=(1,1,1)
  if n in prev:pb.rotation_quaternion.make_compatible(prev[n])
  prev[n]=pb.rotation_quaternion.copy()
  for prop in ['location','rotation_quaternion']:pb.keyframe_insert(data_path=prop,frame=f)
 bpy.context.view_layer.update();ev=body.evaluated_get(bpy.context.evaluated_depsgraph_get())
 z=min((ev.matrix_world@v.co).z for v in ev.data.vertices)
 r.location.z=.003-z;r.keyframe_insert(data_path='location',frame=f);floor.append(float(r.location.z))
for layer in a.layers:
 for st in layer.strips:
  for bag in st.channelbags:
   for c in bag.fcurves:
    for k in c.keyframe_points:k.interpolation='LINEAR'
    c.modifiers.new('CYCLES')
a['source']='Quaternius Universal Animation Library 1 Standard / Walk_Loop / CC0'
a['adaptation']='Source lower-body stride; upper-body parent-relative swing around approved sword carry; fixed original fingers; rigid skull; no bone scaling.'
s.name='Goblin - Sword walk review';s.frame_start=0;s.frame_end=last-1;s.render.fps=30;s.sync_mode='FRAME_DROP';s.timeline_markers.clear()
s.timeline_markers.new('Walk loop start',frame=0);s.timeline_markers.new('Opposite step',frame=last//2)
s['body']=body.name;s['rig']=r.name;s['cloth']=cloth.name;s['weapon']=sword.name;s['status']='Walk candidate pending visual review';s['source_actions']='Quaternius Walk_Loop'
s.camera.location=(-4,-6,2.5);s.camera.rotation_euler=(Vector((0,0,.95))-s.camera.location).to_track_quat('-Z','Y').to_euler();s.camera.data.ortho_scale=2.8
for screen in bpy.data.screens:
 for area in screen.areas:
  if area.type=='VIEW_3D':
   sp=area.spaces.active;sp.shading.type='SOLID';sp.shading.light='STUDIO';sp.shading.color_type='TEXTURE';sp.shading.show_shadows=True;sp.shading.show_cavity=False;sp.overlay.show_overlays=False;sp.region_3d.view_perspective='CAMERA';sp.region_3d.view_camera_zoom=18
s.frame_set(0);assert updated_signatures=={o.name:digest(o) for o in meshes}
file=W/'goblin-walk-review.blend';bpy.ops.wm.save_as_mainfile(filepath=str(file),compress=True)
report={'file':file.name,'sha256':hashlib.sha256(file.read_bytes()).hexdigest(),'base':BASE.name,'base_sha256':base_sha,'base_geometry_weights_uv_signatures':signatures,'geometry_weights_uv_signatures':updated_signatures,'shoulder_skin_weight_relaxation_vertices':len(shoulders),'source_action':'Walk_Loop','source_frames':last+1,'action':a.name,'timeline':[0,last-1],'fps':30,'floor_offset_m':floor,'status':'draft pending visual review'}
(W/'walk-build.json').write_text(json.dumps(report,indent=2));print(json.dumps({k:v for k,v in report.items() if k!='floor_offset_m'}),flush=True)
