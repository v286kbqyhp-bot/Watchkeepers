import bpy,numpy as np,json,hashlib
from pathlib import Path
W=Path(__file__).resolve().parent

def act(a):
 if not a:return None
 return [[c.data_path,c.array_index,[[list(k.co),k.interpolation,list(k.handle_left),list(k.handle_right)] for k in c.keyframe_points],[m.type for m in c.modifiers]] for l in a.layers for st in l.strips for bag in st.channelbags for c in bag.fcurves]
def fingerprint(o):
 h=hashlib.sha256();v=np.empty(len(o.data.vertices)*3,np.float32);o.data.vertices.foreach_get('co',v);h.update(v.tobytes())
 if o.data.shape_keys:
  for k in o.data.shape_keys.key_blocks:k.data.foreach_get('co',v);h.update(v.tobytes())
  h.update(json.dumps(act(o.data.shape_keys.animation_data.action) if o.data.shape_keys.animation_data else None).encode())
 for uv in o.data.uv_layers:
  u=np.empty(len(uv.data)*2,np.float32);uv.data.foreach_get('uv',u);h.update(u.tobytes())
 return h.hexdigest()
old=W/'eirvanna-actions-review.blend1';new=W/'eirvanna-actions-volume-fixed-review.blend';records={}
for f in [old,new]:
 bpy.ops.wm.open_mainfile(filepath=str(f),load_ui=False);d={};cache={}
 for s in bpy.data.scenes:
  num=int(s.name[:2]);bpy.context.window.scene=s;s.frame_set(0);o=bpy.data.objects[s['body']]
  if o.data not in cache:cache[o.data]=fingerprint(o)
  d[num]=cache[o.data]
 records[f.name]={'sha256':hashlib.sha256(f.read_bytes()).hexdigest(),'body_hash':d}
unchanged=[i for i in range(1,11) if records[old.name]['body_hash'][i]==records[new.name]['body_hash'][i]]
assert unchanged==list(range(1,11)),unchanged
# Match exact baked deformation in packaged fall to its independently verified source.
final_fall={n:records[new.name]['body_hash'][n] for n in [11,12]}
bpy.ops.wm.open_mainfile(filepath=str(W/'eirvanna-fall-review.blend'),load_ui=False)
for s in bpy.data.scenes:
 bpy.context.window.scene=s;s.frame_set(0);n=12 if 'hover' in s.name else 11
 assert fingerprint(bpy.data.objects[s['body']])==final_fall[n]
report={'file':new.name,'sha256':records[new.name]['sha256'],'unchanged_body_scenes':unchanged,'prior_package_sha256':records[old.name]['sha256'],'fall_source_sha256':hashlib.sha256((W/'eirvanna-fall-review.blend').read_bytes()).hexdigest(),'fall_baked_geometry_and_animation_match':True,'status':'Geometry comparison only; visual and native checks recorded separately'}
(W/'volume-package-verification.json').write_text(json.dumps(report,indent=2));print(report,flush=True)
