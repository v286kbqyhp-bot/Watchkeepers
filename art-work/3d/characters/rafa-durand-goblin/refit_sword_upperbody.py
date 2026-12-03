import bpy,bmesh,json,numpy as np
from pathlib import Path
from mathutils import Vector
W=Path(__file__).resolve().parent;bpy.ops.wm.open_mainfile(filepath=str(W/'goblin-sword-review.blend'),load_ui=False);s=bpy.context.scene;r=bpy.data.objects['rafa-durand-goblin fitted rig'];ob=bpy.data.objects['GOBLIN'];r.animation_data_clear();r.location=(0,0,0)
for pb in r.pose.bones:pb.matrix_basis.identity()
adj=[[] for _ in ob.data.vertices]
for e in ob.data.edges:
 a,b=e.vertices;adj[a].append(b);adj[b].append(a)
seen=set();components=[]
for i in range(len(adj)):
 if i in seen:continue
 todo=[i];seen.add(i);c=[]
 while todo:
  j=todo.pop();c.append(j)
  for k in adj[j]:
   if k not in seen:seen.add(k);todo.append(k)
 components.append(c)
skin=max(components,key=len);ids=set(skin)
bpy.ops.object.select_all(action='DESELECT');r.hide_set(False);r.select_set(True);bpy.context.view_layer.objects.active=r;bpy.ops.object.mode_set(mode='EDIT');eb=r.data.edit_bones
updates={'spine_03':((0,-.015,1.39),(0,-.015,1.595)),'neck_01':((0,-.015,1.595),(0,-.015,1.66)),'Head':((0,-.015,1.66),(0,-.015,1.80))}
for side,sign in [('l',1),('r',-1)]:
 shoulder=(sign*.20,0,1.535);elbow=(sign*.255,.005,1.305);wrist=(sign*.275,-.03,1.11);handtail=(sign*.28,-.035,1.025)
 oldhead=eb['hand_'+side].head.copy();delta=Vector(wrist)-oldhead
 for b in eb:
  if b.name.endswith('_'+side) and b.name.startswith(('thumb','index','middle','ring','pinky')):b.head+=delta;b.tail+=delta
 updates.update({'clavicle_'+side:((0,-.015,1.535),shoulder),'upperarm_'+side:(shoulder,elbow),'lowerarm_'+side:(elbow,wrist),'hand_'+side:(wrist,handtail)})
for n,(h,t) in updates.items():eb[n].use_connect=False;eb[n].head=h;eb[n].tail=t
bpy.ops.object.mode_set(mode='OBJECT')
proxy=ob.copy();proxy.data=ob.data.copy();s.collection.objects.link(proxy);proxy.name='Upper-body heat-weight working copy';proxy.parent=None;proxy.matrix_world.identity()
for m in list(proxy.modifiers):proxy.modifiers.remove(m)
for g in list(proxy.vertex_groups):proxy.vertex_groups.remove(g)
bm=bmesh.new();bm.from_mesh(proxy.data);bm.verts.ensure_lookup_table();layer=bm.verts.layers.int.new('original_index')
for v in bm.verts:v[layer]=v.index
bmesh.ops.delete(bm,geom=[v for v in bm.verts if v.index not in ids],context='VERTS');bm.verts.index_update();mapping=[v[layer] for v in bm.verts];bm.to_mesh(proxy.data);bm.free()
bpy.ops.object.select_all(action='DESELECT');proxy.hide_set(False);proxy.select_set(True);r.select_set(True);bpy.context.view_layer.objects.active=r;bpy.ops.object.parent_set(type='ARMATURE_AUTO');print('HEAT DONE',flush=True)
def sm(t):t=max(0,min(1,t));return t*t*(3-2*t)
def setweights(i,d):
 for vg in ob.vertex_groups:vg.remove([i])
 total=sum(d.values());assert total>0
 for n,w in d.items():
  if w>1e-8:
   vg=ob.vertex_groups.get(n) or ob.vertex_groups.new(name=n);vg.add([i],w/total,'REPLACE')
def torso(z):
 anchors=[(1.13,'pelvis'),(1.24,'spine_01'),(1.36,'spine_02'),(1.47,'spine_03'),(1.57,'spine_03'),(1.63,'neck_01'),(1.66,'Head')]
 if z<=anchors[0][0]:return {'pelvis':1}
 if z>=1.66:return {'Head':1}
 for (a,n),(b,m) in zip(anchors,anchors[1:]):
  if a<=z<=b:
   t=sm((z-a)/(b-a));d={n:1-t};d[m]=d.get(m,0)+t;return d
changed=[]
for v,i in zip(proxy.data.vertices,mapping):
 p=ob.data.vertices[i].co;x,y,z=p
 if z<1.2:continue
 old={ob.vertex_groups[g.group].name:g.weight for g in ob.data.vertices[i].groups};heat={proxy.vertex_groups[g.group].name:g.weight for g in v.groups if g.weight>1e-8};assert heat
 # Keep face rigid, and keep arm influences out of the central rib cage.
 t=sm((z-1.2)/.05);d={n:w*(1-t) for n,w in old.items()}
 for n,w in heat.items():d[n]=d.get(n,0)+w*t
 if z>=1.66:d={'Head':1}
 else:
  core=(1-sm((abs(x)-.135)/.065))*sm((z-1.2)/.05)
  d={n:w*(1-core) for n,w in d.items()}
  for n,w in torso(z).items():d[n]=d.get(n,0)+w*core
 setweights(i,d);changed.append(i)
def dist(p,b):a=b.head_local;v=b.tail_local-a;t=max(0,min(1,(p-a).dot(v)/v.length_squared));return (p-a-v*t).length
parts=[]
for c in components:
 if c is skin:continue
 v=np.array([ob.data.vertices[i].co[:] for i in c]);center=Vector(v.mean(0));x,y,z=center
 if abs(x)>.17 and 1.02<z<1.55:
  side='l' if x>0 else 'r';names=['upperarm_'+side,'lowerarm_'+side,'hand_'+side];n=min(names,key=lambda n:dist(center,r.data.bones[n]))
  for i in c:setweights(i,{n:1})
  parts.append({'vertices':len(c),'bone':n})
 elif abs(x)<.13 and 1.48<z<1.69:
  for i in c:setweights(i,torso(ob.data.vertices[i].co.z))
  parts.append({'vertices':len(c),'bone':'necklace anatomy blend'})
bpy.data.objects.remove(proxy,do_unlink=True);s.frame_set(0)
bpy.ops.wm.save_as_mainfile(filepath=str(W/'goblin-upperbody-binding.blend'),compress=True)
(W/'upperbody-binding-report.json').write_text(json.dumps({'bone_refit':updates,'upper_skin_reweighted':len(changed),'accessories':parts,'geometry':'original vertices unchanged','scope':'sword review only; approved defeat file untouched'},indent=2))
