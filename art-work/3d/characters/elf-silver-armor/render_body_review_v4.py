"""Continuous body-only validation of the corrected weight transfer, without FX."""
import bpy, json, hashlib
from pathlib import Path
from mathutils import Vector
from bpy_extras.object_utils import world_to_camera_view
import numpy as np

O=Path(__file__).resolve().parent
P=O.parents[3]/'art-work/2d/characters/elf-silver-armor/hold-cast-v4'
bpy.ops.wm.open_mainfile(filepath=str(O/'hold-cast-v4.blend'),load_ui=False)
s=bpy.context.scene
rig=bpy.data.objects['Elf Quaternius fitted rig']
s.render.resolution_x=512;s.render.resolution_y=512;s.cycles.samples=12;s.cycles.use_denoising=True
objects=[o for o in s.objects if o.type=='MESH' and o.get('source_asset')]
# Isolate the body only in diagnostic renders. Keep staff in the editable file.
for o in s.objects:
    if o.type=='MESH' and o not in objects:o.hide_render=True
frames=[];previous=None
for f in range(152):
    s.frame_set(f);bpy.context.view_layer.update()
    heads={b.name:b.head.copy() for b in rig.pose.bones}
    frames.append({'frame':f,'max_joint_step':max((heads[n]-previous[n]).length for n in heads) if previous else 0})
    previous=heads
report={'blend_sha256':hashlib.sha256((O/'hold-cast-v4.blend').read_bytes()).hexdigest(),
        'frames':frames,'views':{},'status':'body diagnostic, pending visual acceptance',
        'preview_fps':15,'source_fps':30,'effects':False}
for name,loc in [('front',(2,-6,2.0)),('back',(-3,5,2.0))]:
    (P/name).mkdir(exist_ok=True)
    s.camera.location=loc
    s.camera.rotation_euler=(Vector((0,-.1,.85))-s.camera.location).to_track_quat('-Z','Y').to_euler()
    s.camera.data.ortho_scale=1.95
    clipped=[]
    for f in range(0,152,2):
        s.frame_set(f);dg=bpy.context.evaluated_depsgraph_get();dg.update()
        for o in objects:
            eo=o.evaluated_get(dg)
            if any((lambda p: p.x<0 or p.x>1 or p.y<0 or p.y>1)(world_to_camera_view(s,s.camera,eo.matrix_world@Vector(c))) for c in eo.bound_box):
                clipped.append({'frame':f,'object':o.name})
        s.render.filepath=str(P/name/f'{f//2:03d}.png');bpy.ops.render.render(write_still=True)
    report['views'][name]={'clipped':clipped,'frames':76}
(P/'body-review.json').write_text(json.dumps(report,ensure_ascii=False,indent=2)+'\n')
print('BODY_REVIEW',json.dumps({k:len(v['clipped']) for k,v in report['views'].items()}))
