import bpy,json,math,hashlib
from pathlib import Path
from mathutils import Vector
import numpy as np
O=Path(__file__).resolve().parent;file=O/'dragon-rising-roar-low-memory-review.blend';bpy.ops.wm.open_mainfile(filepath=str(file));out=O/'roar-qa';out.mkdir(exist_ok=True)
a=bpy.data.scenes['02 Dragon - Rising roar attack'];s=bpy.data.scenes['01 Dragon - Fly'];r=next(o for o in a.objects if o.type=='ARMATURE');src=next(o for o in s.objects if o.type=='ARMATURE');metrics={'sha256':hashlib.sha256(file.read_bytes()).hexdigest(),'frames':[]};start=None
bpy.context.window.scene=a
for f in range(1,81):
 a.frame_set(f);bpy.context.view_layer.update();mesh=next(o for o in a.objects if o.type=='MESH' and o.name.startswith('Dragon'));ob=mesh.evaluated_get(bpy.context.evaluated_depsgraph_get());v=np.array([ob.matrix_world@p.co for p in ob.data.vertices]);assert np.isfinite(v).all()
 if start is None:start=v.copy()
 metrics['frames'].append({'frame':f,'bounds':[v.min(0).tolist(),v.max(0).tolist()],'max_vertex_step':float(np.linalg.norm(v-prev,axis=1).max()) if f>1 else 0})
 prev=v.copy()
metrics['loop_endpoint_max_delta']=float(np.linalg.norm(v-start,axis=1).max());(O/'roar-qa-numerical.json').write_text(json.dumps(metrics,indent=2))
center=Vector((0,-.15,1.15));views={'front':(0,-6,0.3),'back':(0,6,.3),'left':(-6,0,.3),'right':(6,0,.3),'front-oblique':(3,-5,2),'back-oblique':(-3,5,2)}
a.render.resolution_x=620;a.render.resolution_y=620;a.render.resolution_percentage=100
for name,pos in views.items():
 cam=a.camera;cam.location=center+Vector(pos);cam.rotation_euler=(center-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.ortho_scale=3.7
 for f in [1,18,27,29,36,64]:
  a.frame_set(f);a.render.filepath=str(out/f'{name}-{f:03}.png');bpy.ops.render.render(write_still=True)
# Additional continuous frames around impact, full model and head close-up.
for mode in ['motion','mouth']:
 cam=a.camera;c=Vector((0,-.23,1.8)) if mode=='mouth' else center
 cam.location=c+Vector((5,-3,1));cam.rotation_euler=(c-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.ortho_scale=1.12 if mode=='mouth' else 3.7
 for f in range(15,54,3):
  a.frame_set(f);a.render.filepath=str(out/f'{mode}-{f:03}.png');bpy.ops.render.render(write_still=True)
print('QA COMPLETE',metrics['loop_endpoint_max_delta'])
