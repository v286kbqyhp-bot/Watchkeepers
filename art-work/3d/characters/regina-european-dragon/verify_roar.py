import bpy,json,hashlib
from pathlib import Path
O=Path(__file__).resolve().parent;f=O/'dragon-rising-roar-low-memory-review.blend';bpy.ops.wm.open_mainfile(filepath=str(f));s=bpy.data.scenes['01 Dragon - Fly'];a=bpy.data.scenes['02 Dragon - Rising roar attack'];sr=next(o for o in s.objects if o.type=='ARMATURE');ar=next(o for o in a.objects if o.type=='ARMATURE');changed=set(json.loads((O/'roar-build-report.json').read_text())['changed_bones']);maxloc=maxscale=maxrot=0
for fr in range(1,81):
 bpy.context.window.scene=s;s.frame_set(fr);base={b.name:(b.location.copy(),b.rotation_quaternion.copy(),b.scale.copy()) for b in sr.pose.bones}
 bpy.context.window.scene=a;a.frame_set(fr)
 for b in ar.pose.bones:
  l,q,z=base[b.name];maxloc=max(maxloc,(b.location-l).length);maxscale=max(maxscale,(b.scale-z).length)
  if b.name not in changed:maxrot=max(maxrot,abs(q.rotation_difference(b.rotation_quaternion).angle))
# Mesh coordinates, topology and named skin weights against original import.
with bpy.data.libraries.load(str(O/'source-import.blend'),link=False) as (src,dst):dst.objects=[n for n in src.objects if n in ['Dragon','Eye Left','Eye Right','Teeth Bottom','Teeth Top']]
def fingerprint(o):
 data=[[(v.co[:],[(o.vertex_groups[g.group].name,round(g.weight,7)) for g in v.groups]) for v in o.data.vertices], [tuple(p.vertices) for p in o.data.polygons]]
 return hashlib.sha256(repr(data).encode()).hexdigest()
checks=[]
for ob in dst.objects:
 base=ob.name.rsplit('.',1)[0] if ob.name.rsplit('.',1)[-1].isdigit() else ob.name
 candidate=next(o for o in a.objects if o.type=='MESH' and (o.name==base or o.name.startswith(base+'.')))
 checks.append({'mesh':base,'original_geometry_and_weights_identical':fingerprint(ob)==fingerprint(candidate)})
assert all(c['original_geometry_and_weights_identical'] for c in checks)
assert maxloc<1e-6 and maxscale<1e-6 and maxrot<.002
result={'sha256':hashlib.sha256(f.read_bytes()).hexdigest(),'frames_checked':80,'max_bone_local_location_difference':maxloc,'max_scale_difference':maxscale,'max_unchanged_bone_rotation_difference_radians':maxrot,'meshes':checks,'status':'technical preservation checks passed; visual author review pending'};(O/'roar-preservation-check.json').write_text(json.dumps(result,indent=2));print(json.dumps(result))
