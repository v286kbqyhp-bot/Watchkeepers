import bpy,json,hashlib,numpy as np
from pathlib import Path
from mathutils import Vector
from mathutils.bvhtree import BVHTree
W=Path(__file__).resolve().parent;file=W/'elf-sword-attack-review.blend';r=json.loads((W/'sword-build-report.json').read_text())
bpy.ops.wm.open_mainfile(filepath=str(file),load_ui=False);s=bpy.context.scene;rig=bpy.data.objects['Elf Quaternius fitted rig'];sword=bpy.data.objects['Fab Claymore - right hand review']
meshes=[bpy.data.objects[n] for n in r['mesh_weight_hashes']]
def sig(o):
 h=hashlib.sha256()
 for v in o.data.vertices:
  h.update(np.asarray(v.co,dtype=np.float32).tobytes())
  for g in v.groups:h.update(f'{g.group}:{g.weight:.9g};'.encode())
 return h.hexdigest()
checks={o.name:sig(o)==r['mesh_weight_hashes'][o.name] for o in meshes};length=0.;scale=0.;ground=0.;grip=0.;coords={};hits=[];bounds=[]
local=None
for f in range(s.frame_end+2):
 s.frame_set(f);bpy.context.view_layer.update();dg=bpy.context.evaluated_depsgraph_get();m=rig.matrix_world@rig.pose.bones['hand_r'].matrix
 h=m.inverted()@(sword.matrix_world@Vector((-36.5,0,1.8)))
 if local is None:local=h.copy()
 grip=max(grip,(h-local).length)
 for pb in rig.pose.bones:length=max(length,abs((pb.tail-pb.head).length-pb.bone.length));scale=max(scale,max(abs(x-1) for x in pb.scale))
 start=sword.matrix_world@Vector((-29,0,1.8));end=sword.matrix_world@Vector((45.56,0,1.8));direction=(end-start).normalized();distance=(end-start).length
 for o in meshes:
  ev=o.evaluated_get(dg);v=np.array([v.co[:] for v in ev.data.vertices]);mat=np.array(ev.matrix_world);world=v@mat[:3,:3].T+mat[:3,3];assert np.isfinite(world).all()
  if f in [0,s.frame_end+1]:coords.setdefault(f,{})[o.name]=world
  if o.name=='Boat':ground=max(ground,abs(float(world[:,2].min())))
  if o.name in ['Face','DarkNik Wavy Bob.001','Chest','Cloth','Boat']:
   tree=BVHTree.FromPolygons([Vector(x) for x in world],[list(p.vertices) for p in ev.data.polygons]);hit=tree.ray_cast(start,direction,distance)
   if hit[0] is not None:hits.append({'frame':f,'mesh':o.name,'point':list(hit[0])})
 bounds.append({'frame':f,'blade_tip_z':end.z})
seam=max(float(np.max(np.abs(coords[0][n]-coords[s.frame_end+1][n]))) for n in checks)
assert all(checks.values()) and length<1e-5 and scale<1e-6
out={'sha256':hashlib.sha256(file.read_bytes()).hexdigest(),'geometry_and_weights_unchanged':checks,'bone_length_error_m':length,'bone_scale_error':scale,'boot_ground_error_m':ground,'hand_local_grip_drift_m':grip,'loop_vertex_seam_m':seam,'blade_centerline_body_hits':hits,'frames_checked':s.frame_end+2,'limitation':'Centerline test excludes hands/arms, not proof of zero surface intersections. Combine with multi-angle visual review.'}
(W/'sword-saved-readback.json').write_text(json.dumps(out,indent=2));print(json.dumps(out),flush=True)
