import bpy,json,hashlib
import numpy as np
from pathlib import Path
W=Path(__file__).resolve().parent;file=W/'elf-idle-review.blend'
bpy.ops.wm.open_mainfile(filepath=str(file),load_ui=False);s=bpy.context.scene;meshes=[o for o in s.objects if o.type=='MESH' and not o.hide_render and o.get('source_asset')];names=[o.name for o in meshes]
def signature(o):
 h=hashlib.sha256()
 for v in o.data.vertices:
  h.update(np.asarray(v.co,dtype=np.float32).tobytes())
  for g in v.groups:h.update(f'{g.group}:{g.weight:.9g};'.encode())
 return h.hexdigest()
current={o.name:signature(o) for o in meshes}
with bpy.data.libraries.load(str(W/'elf-hit-review.blend'),link=False) as (a,b):b.objects=list(names)
checks={n:signature(o)==current[n] for n,o in zip(names,b.objects)}
for o in b.objects:bpy.data.objects.remove(o,do_unlink=True)
poses={}
for f in [0,74,75,76,149,150,151]:
 s.frame_set(f);bpy.context.view_layer.update();dg=bpy.context.evaluated_depsgraph_get();poses[f]={}
 for o in meshes:
  ev=o.evaluated_get(dg);v=np.array([v.co[:] for v in ev.data.vertices]);m=np.array(ev.matrix_world);poses[f][o.name]=v@m[:3,:3].T+m[:3,3]
repeat={f'{a}-{b}':max(float(np.max(np.abs(poses[a][n]-poses[b][n]))) for n in names) for a,b in [(0,75),(0,150),(74,149),(76,151)]}
assert all(checks.values()) and max(repeat.values())<1e-6
r={'sha256':hashlib.sha256(file.read_bytes()).hexdigest(),'geometry_weights_match_accepted_binding':checks,'repeated_cycle_vertex_error_m':repeat,'playback_range':[s.frame_start,s.frame_end],'fps':s.render.fps}
(W/'idle-saved-readback.json').write_text(json.dumps(r,indent=2));print(json.dumps(r),flush=True)
