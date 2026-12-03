"""Render source-speed breathing and an extended cast, without FX obscuring motion."""
import bpy,json,shutil
from pathlib import Path
from mathutils import Vector
from bpy_extras.object_utils import world_to_camera_view
O=Path(__file__).resolve().parent
P=O.parents[3]/'art-work/2d/characters/elf-silver-armor/breathing-loop-v5'
report=json.loads((P/'loop-validation.json').read_text())
clipped=[]
def load(name):
    bpy.ops.wm.open_mainfile(filepath=str(O/name),load_ui=False)
    s=bpy.context.scene
    for obj in s.objects:
        if obj.type=='MESH' and not obj.get('source_asset'):obj.hide_render=True
    return s
def render(s,f,path,label):
    s.frame_set(f);dg=bpy.context.evaluated_depsgraph_get();dg.update()
    for obj in s.objects:
        if obj.type!='MESH' or obj.hide_render:continue
        eo=obj.evaluated_get(dg)
        for corner in eo.bound_box:
            p=world_to_camera_view(s,s.camera,eo.matrix_world@Vector(corner))
            if p.x<0 or p.x>1 or p.y<0 or p.y>1:
                clipped.append([label,f,obj.name]);break
    s.render.filepath=str(path);bpy.ops.render.render(write_still=True)
(P/'loop-frames').mkdir(exist_ok=True);(P/'cast-frames').mkdir(exist_ok=True)
s=load('spell-breathing-loop.blend')
for f in range(63):render(s,f,P/'loop-frames'/f'{f:03d}.png','loop')
s=load('cast-breathing-preview.blend')
for f in range(0,len(report['full_sequence']),2):
    dst=P/'cast-frames'/f'{f//2:03d}.png'
    row=report['full_sequence'][f]
    if row['phase']=='hold':shutil.copyfile(P/'loop-frames'/f"{row['source_frame']:03d}.png",dst)
    else:render(s,f,dst,'cast')
report['render']={'loop_fps':30,'cast_fps':15,'loop_frames':63,'cast_frames':len(range(0,len(report['full_sequence']),2)),
                  'clipped':clipped,'staff_hidden_for_body_review':True,'effects':False}
(P/'loop-validation.json').write_text(json.dumps(report,ensure_ascii=False,indent=2)+'\n')
assert not clipped,clipped
print('LOOP_RENDER',json.dumps(report['render']))
