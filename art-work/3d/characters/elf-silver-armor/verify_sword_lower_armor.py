import bpy,json,numpy as np,hashlib
from pathlib import Path
from mathutils.bvhtree import BVHTree
W=Path(__file__).resolve().parent
names=['Face','Eyes','EyeHair','DarkNik Wavy Bob.001','ArmChest','Boat','Cloth','Chest','Belt','Bag']
def mesh_sig(o,weights=True):
 h=hashlib.sha256()
 for v in o.data.vertices:
  h.update(np.asarray(v.co,dtype=np.float32).tobytes())
  if weights:
   for g in v.groups:h.update(f'{o.vertex_groups[g.group].name}:{g.weight:.9g};'.encode())
 return h.hexdigest()
def inspect(file):
 bpy.ops.wm.open_mainfile(filepath=str(file),load_ui=False);s=bpy.context.scene;rig=bpy.data.objects['Elf Quaternius fitted rig'];base={'geometry':{n:mesh_sig(bpy.data.objects[n],False) for n in names},'weights':{n:mesh_sig(bpy.data.objects[n]) for n in names},'poses':[],'face':[],'collision':[]}
 for f in range(101):
  s.frame_set(f);bpy.context.view_layer.update();dg=bpy.context.evaluated_depsgraph_get();base['poses'].append(np.array([np.array(b.matrix) for b in rig.pose.bones]));ev=bpy.data.objects['Face'].evaluated_get(dg);base['face'].append(np.array([v.co[:] for v in ev.data.vertices]))
  trees={}
  for n in ['Chest','Cloth']:
   o=bpy.data.objects[n];ev=o.evaluated_get(dg);polys=[list(p.vertices) for p in ev.data.polygons if all(o.data.vertices[i].co.z<1.19 for i in p.vertices) and any(o.data.vertices[i].co.z>.94 for i in p.vertices)]
   trees[n]=BVHTree.FromPolygons([ev.matrix_world@v.co for v in ev.data.vertices],polys)
  base['collision'].append(len(trees['Chest'].overlap(trees['Cloth'])))
 return base
old=inspect(W/'elf-sword-attack-review.blend');new=inspect(W/'elf-sword-lower-armor-review.blend');geo={n:old['geometry'][n]==new['geometry'][n] for n in names};weights={n:old['weights'][n]==new['weights'][n] for n in names};face=max(float(np.max(np.abs(a-b))) for a,b in zip(old['face'],new['face']));motion=max(float(np.max(np.abs(a-b))) for a,b in zip(old['poses'],new['poses']));assert all(geo.values()) and all(weights[n] for n in ['Face','Eyes','EyeHair','DarkNik Wavy Bob.001','ArmChest','Boat']) and face<1e-7 and motion<1e-7
r={'sha256':hashlib.sha256((W/'elf-sword-lower-armor-review.blend').read_bytes()).hexdigest(),'geometry_unchanged':geo,'weights_unchanged':weights,'face_evaluated_vertex_delta_m':face,'body_animation_matrix_delta':motion,'frames_checked':101,'waist_triangle_intersections_before':old['collision'],'waist_triangle_intersections_after':new['collision'],'limitations':'Intersection count includes hidden surfaces/seams and is only a diagnostic; inspect final near views.'};(W/'sword-lower-armor-readback.json').write_text(json.dumps(r,indent=2));print(json.dumps({k:v for k,v in r.items() if not k.startswith('waist_')}),flush=True);print('COLLISION',max(old['collision']),max(new['collision']),sum(old['collision']),sum(new['collision']),flush=True)
