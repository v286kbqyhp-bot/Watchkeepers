import bpy,json,hashlib,sys
from pathlib import Path
O=Path(__file__).resolve().parent;kind=sys.argv[sys.argv.index('--')+1];f=O/f'dragon-{kind}-low-memory-review.blend';bpy.ops.wm.open_mainfile(filepath=str(f));s=bpy.context.scene;r=next(o for o in s.objects if o.type=='ARMATURE');meshes=[o for o in s.objects if o.type=='MESH']
with bpy.data.libraries.load(str(O/'source-import.blend'),link=False) as (src,dst):dst.objects=[n for n in src.objects if n in ['Dragon','Eye Left','Eye Right','Teeth Bottom','Teeth Top']]
def fingerprint(o):
 data=[[(v.co[:],[(o.vertex_groups[g.group].name,round(g.weight,7)) for g in v.groups]) for v in o.data.vertices],[tuple(p.vertices) for p in o.data.polygons]];return hashlib.sha256(repr(data).encode()).hexdigest()
checks=[]
for ob in dst.objects:
 base=ob.name.rsplit('.',1)[0] if ob.name.rsplit('.',1)[-1].isdigit() else ob.name;candidate=next(o for o in meshes if o.name==base or o.name.startswith(base+'.'));checks.append({'mesh':base,'original_geometry_and_weights_identical':fingerprint(ob)==fingerprint(candidate)})
assert len(checks)==5 and all(c['original_geometry_and_weights_identical'] for c in checks)
maxscale=0.;minfloor=999.;maxheld=0.;hold=None
for fr in range(s.frame_start,s.frame_end+1):
 s.frame_set(fr);bpy.context.view_layer.update()
 for b in r.pose.bones:maxscale=max(maxscale,max(abs(x-1) for x in b.scale))
 if kind=='death' and fr>=60:
  dg=bpy.context.evaluated_depsgraph_get();minz=min((o.evaluated_get(dg).matrix_world@v.co).z for o in meshes for v in o.evaluated_get(dg).data.vertices);minfloor=min(minfloor,minz)
  pose=[tuple(v for row in b.matrix for v in row) for b in r.pose.bones]+[tuple(v for row in r.matrix_world for v in row)]
  if hold is None:hold=pose
  maxheld=max(maxheld,max(abs(x-y) for a,b in zip(pose,hold) for x,y in zip(a,b)))
assert maxscale<.001,maxscale
if kind=='death':assert minfloor>-.0001 and maxheld<.0001,(minfloor,maxheld)
report={'file':f.name,'sha256':hashlib.sha256(f.read_bytes()).hexdigest(),'meshes':checks,'max_scale_error':maxscale,'held_pose_error':maxheld,'minimum_held_pose_world_z':minfloor if kind=='death' else None,'status':'technical checks passed; author visual review pending'};(O/f'{kind}-preservation-check.json').write_text(json.dumps(report,indent=2));print(report)
