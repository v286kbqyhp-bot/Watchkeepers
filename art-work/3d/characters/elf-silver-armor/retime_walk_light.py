"""Retime the existing walk only; keep geometry, skin weights and every keyed pose."""
import bpy,math,json,hashlib,sys
from pathlib import Path
from mathutils import Vector
O=Path(__file__).resolve().parent;P=O.parents[3]/'art-work/2d/characters/elf-silver-armor/walk-light';P.mkdir(parents=True,exist_ok=True)
bpy.ops.wm.open_mainfile(filepath=str(O/'elf-walk-loop.blend'),load_ui=False)
s=bpy.context.scene;r=bpy.data.objects['Elf Quaternius fitted rig'];original=r.animation_data.action
s.render.fps=30
old_period=40;period=40;compression=.5;contact_phase=21
def map_time(f):
    # Keep the overall cycle duration. Compress the low-foot/weight-transfer
    # windows around source 1 and 21; give that time to the continuous swing.
    # Positive derivative everywhere: 0.5–1.5 new frames per source frame.
    phase=2*math.pi/20
    return period*f/old_period-(period/old_period)*compression/phase*(math.sin(phase*(f-contact_phase))-math.sin(-phase*contact_phase))
def curves(a):
    for layer in a.layers:
        for strip in layer.strips:
            for bag in strip.channelbags:yield from bag.fcurves
poses={}
for f in range(41):
    s.frame_set(f);bpy.context.view_layer.update()
    poses[f]={b.name:(r.matrix_world@b.matrix).copy() for b in r.pose.bones}
original.use_fake_user=True
light=original.copy();light.name='Elf Walk Light Loop';light.use_fake_user=True
for curve in curves(light):
    for k in curve.keyframe_points:
        left=k.handle_left.copy();right=k.handle_right.copy();co=k.co.copy()
        k.co.x=map_time(co.x)
        k.handle_left=(map_time(left.x),left.y);k.handle_right=(map_time(right.x),right.y)
        k.interpolation='LINEAR'
    curve.update()
light['period_frames']=period;light['fps']=30
light['retiming']='40-frame period retained; compress landing/weight transfer only; original poses retained'
light.asset_mark();r.animation_data.action=light;r.animation_data.action_slot=light.slots[0]
max_pose_error=0
for f in range(41):
    t=map_time(f);s.frame_set(math.floor(t),subframe=t-math.floor(t));bpy.context.view_layer.update()
    for b in r.pose.bones:
        m=r.matrix_world@b.matrix;ref=poses[f][b.name]
        max_pose_error=max(max_pose_error,max(abs(m[i][j]-ref[i][j]) for i in range(4) for j in range(4)))
assert max_pose_error<1e-5,('retiming changed keyed poses',max_pose_error)
loop_poses={}
for f in [0,1,10,39,40,41,50,79,80]:
    s.frame_set(f);bpy.context.view_layer.update();loop_poses[f]={b.name:(r.matrix_world@b.matrix).copy() for b in r.pose.bones}
seam=max(abs(loop_poses[a][n][i][j]-loop_poses[b][n][i][j]) for a,b in [(0,40),(1,41),(10,50),(39,79),(0,80)] for n in loop_poses[0] for i in range(4) for j in range(4))
assert seam<1e-5,seam
s.frame_start=0;s.frame_end=39;s.frame_set(0);s.sync_mode='FRAME_DROP'
s['status']='Lighter walk timing review; no skin or geometry changes in this revision'
s['walk_period_seconds']=40/30;s['walk_reference_seconds']=40/30
text=bpy.data.texts.get('ANIMATION_REVIEW') or bpy.data.texts.new('ANIMATION_REVIEW');text.clear()
text.write('落脚停留调整检查稿\n当前 Action：Elf Walk Light Loop，30 fps，0–39 帧，一轮 1.33 秒。\n整体周期与旧版一致；仅压缩落脚／转移重心阶段，时间分配给摆腿。\n所有原关键姿势、骨架、蒙皮、网格保持不变。\n空格暂停／继续；原版本另存保留。腿部整体视觉仍以实际检查为准。\n')
bpy.ops.wm.save_as_mainfile(filepath=str(O/'elf-walk-light.blend'))
report={'source':'elf-walk-loop.blend','output':'elf-walk-light.blend','source_duration_seconds':40/30,'duration_seconds':40/30,
        'fps':30,'period_frames':40,'steps_per_minute_before':90,'steps_per_minute_after':90,
        'source_landing_window_frames':[17,25],'landing_window_old_seconds':8/30,'landing_window_new_seconds':(map_time(25)-map_time(17))/30,
        'time_mapping':[{'source_frame':f,'new_frame':map_time(f)} for f in range(41)],
        'keyed_pose_max_matrix_error':max_pose_error,'repeated_loop_max_matrix_error':seam,
        'geometry_changed':False,'skin_changed':False,'status':'timing preview, pending user review',
        'blend_sha256':hashlib.sha256((O/'elf-walk-light.blend').read_bytes()).hexdigest()}
(P/'timing-validation.json').write_text(json.dumps(report,ensure_ascii=False,indent=2)+'\n')
print('LIGHT_WALK',json.dumps({k:report[k] for k in ['duration_seconds','keyed_pose_max_matrix_error','repeated_loop_max_matrix_error']}))
# Review continuous frames at actual 30 fps. Side view makes the foot rhythm visible.
if '--render-review' not in sys.argv:
    sys.exit(0)
s.cycles.samples=12;s.cycles.use_denoising=True;s.render.resolution_x=480;s.render.resolution_y=480
for name,loc in [('front',(2,-6,2.0)),('side',(-5,-1,2.0))]:
    (P/name).mkdir(exist_ok=True)
    s.camera.location=loc;s.camera.rotation_euler=(Vector((0,0,.85))-s.camera.location).to_track_quat('-Z','Y').to_euler()
    for f in range(period):
        s.frame_set(f);s.render.filepath=str(P/name/f'{f:03d}.png');bpy.ops.render.render(write_still=True)
