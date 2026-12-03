"""Local waist collision correction. No facial, neck, shoulder or bone animation edits."""
import bpy,json,hashlib,numpy as np
from pathlib import Path
from mathutils import Matrix,Vector
from mathutils.bvhtree import BVHTree
W=Path(__file__).resolve().parent;P=W.parents[3]/'art-work/2d/characters/elf-silver-armor/sword-waist-fix';P.mkdir(parents=True,exist_ok=True)
BASE=W/'elf-sword-attack-review.blend';bpy.ops.wm.open_mainfile(filepath=str(BASE),load_ui=False);s=bpy.context.scene;s.name='Elf - Sword waist corrected';rig=bpy.data.objects['Elf Quaternius fitted rig'];o=bpy.data.objects['Cloth'];chest=bpy.data.objects['Chest']
rest=np.array([v.co[:] for v in o.data.vertices]);weights=[[(o.vertex_groups[g.group].name,g.weight) for g in v.groups] for v in o.data.vertices]
# The tunic is one connected component; exclude the separate trousers and gloves.
parent=list(range(len(o.data.vertices)))
def root(i):
 while parent[i]!=i:parent[i]=parent[parent[i]];i=parent[i]
 return i
for e in o.data.edges:a,b=map(root,e.vertices);parent[a]=b
comps={}
for v in o.data.vertices:comps.setdefault(root(v.index),[]).append(v.index)
tunic=next(ids for ids in comps.values() if min(rest[i,0] for i in ids)<-.3 and max(rest[i,0] for i in ids)>.3)
ids=[i for i in tunic if .89<rest[i,2]<1.125 and abs(rest[i,0])<.19]
# The unmodified cuirass is rigidly attached to spine_03. Test its main shell in rest space.
cp=list(range(len(chest.data.vertices)))
def cr(i):
 while cp[i]!=i:cp[i]=cp[cp[i]];i=cp[i]
 return i
for e in chest.data.edges:a,b=map(cr,e.vertices);cp[a]=b
cs={}
for v in chest.data.vertices:cs.setdefault(cr(v.index),[]).append(v.index)
main=set(max(cs.values(),key=len));tree=BVHTree.FromPolygons([v.co[:] for v in chest.data.vertices],[list(p.vertices) for p in chest.data.polygons if all(i in main for i in p.vertices)])
# Preserve original vertices and armature. Corrective shape keys apply only local inward displacement.
o.shape_key_add(name='Basis');records=[];all_keys=[];bone_rest={b.name:b.matrix_local.inverted() for b in rig.data.bones}
for f in range(101):
 s.frame_set(f);bpy.context.view_layer.update();dg=bpy.context.evaluated_depsgraph_get();ev=o.evaluated_get(dg);posed=np.array([v.co[:] for v in ev.data.vertices]);C=rig.pose.bones['spine_03'].matrix@bone_rest['spine_03'];Ci=C.inverted();corr=np.zeros_like(rest);changed=[]
 for i in ids:
  p=Ci@Vector(posed[i]);z=p.z
  if z<.962 or z>1.12:continue
  origin=Vector((0,0,z));rad=Vector((p.x,p.y,0));radius=rad.length
  if radius<.01:continue
  direction=rad.normalized();hits=[];offset=0.
  for j in range(8):
   hit,normal,idx,dist=tree.ray_cast(origin+direction*offset,direction,.35-offset)
   if hit is None:break
   t=(hit-origin).length;hits.append(t);offset=t+.0001
  if not hits:continue
  limit=max(hits)-.004
  if radius<=limit:continue
  goal=origin+direction*limit;delta=C.to_3x3()@(goal-p)
  # Invert this vertex's existing linear skin transform, keeping its original weights.
  S=np.zeros((4,4))
  for name,weight in weights[i]:S+=weight*np.array(rig.pose.bones[name].matrix@bone_rest[name])
  corr[i]=np.linalg.solve(S[:3,:3],np.array(delta));changed.append(i)
 # The same boundary condition on the nearby vertices prevents a one-vertex spike.
 k=o.shape_key_add(name=f'Waist clearance {f:03}');arr=(rest+corr).astype(np.float32);k.data.foreach_set('co',arr.ravel());k.slider_min=0;k.slider_max=1
 for frame,value in [(f-1,0),(f,1),(f+1,0)]:k.value=value;k.keyframe_insert(data_path='value',frame=frame)
 k.value=0;all_keys.append(k);records.append({'frame':f,'changed_vertices':len(changed),'max_rest_correction_m':float(np.linalg.norm(corr,axis=1).max())})
# Only two adjacent local corrective keys blend on subframes.
for layer in o.data.shape_keys.animation_data.action.layers:
 for strip in layer.strips:
  for bag in strip.channelbags:
   for c in bag.fcurves:
    for k in c.keyframe_points:k.interpolation='LINEAR'
s.frame_set(0);s['status']='Local waist correction; original face, neck, shoulders, body/sword actions and skin weights preserved; pending review'
bpy.ops.wm.save_as_mainfile(filepath=str(W/'elf-sword-waist-fixed-review.blend'),compress=True)
report={'source':BASE.name,'source_sha256':hashlib.sha256(BASE.read_bytes()).hexdigest(),'sha256':hashlib.sha256((W/'elf-sword-waist-fixed-review.blend').read_bytes()).hexdigest(),'scope':'Cloth tunic waist only, shape-key inward clearance; no weight or character action changes','eligible_vertices':len(ids),'frames':records,'max_correction_m':max(r['max_rest_correction_m'] for r in records),'status':'pending visual checks'};(W/'sword-waist-fix-report.json').write_text(json.dumps(report,indent=2));print(json.dumps({k:v for k,v in report.items() if k!='frames'}),flush=True)
s.render.resolution_x=s.render.resolution_y=720;s.render.resolution_percentage=100;s.cycles.samples=6;s.cycles.use_denoising=True
for view,loc in [('front45',(-4,-5,1.8)),('back45',(4,5,1.8)),('front',(0,-5,1.4))]:
 s.camera.location=loc;s.camera.rotation_euler=(Vector((0,0,1.05))-s.camera.location).to_track_quat('-Z','Y').to_euler();s.camera.data.ortho_scale=1.3
 for f in [0,31,34,41,51]:
  s.frame_set(f);s.render.filepath=str(P/f'after-{view}-{f:03}.png');bpy.ops.render.render(write_still=True)
