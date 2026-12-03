"""User-directed weapon-only change: front-center, forward tilt, recoil, return; no FX."""
import bpy,math,json,hashlib
from pathlib import Path
from mathutils import Vector,Matrix
O=Path(__file__).resolve().parent;P=O.parents[3]/'art-work/2d/characters/elf-silver-armor/staff-front-recoil';P.mkdir(parents=True,exist_ok=True)
bpy.ops.wm.open_mainfile(filepath=str(O/'elf-motion-review.blend'),load_ui=False)
s=bpy.data.scenes['02 Staff attack']
if bpy.context.window:bpy.context.window.scene=s
mount=s.objects['Independent floating staff'];rig=s.objects['Elf Quaternius fitted rig'];gem=s.objects['GemRig']
old_action=mount.animation_data.action
old_action.use_fake_user=True
mount.animation_data_clear()
rest=Vector((-.5,-.12,.16));front=Vector((0,-.90,.12));pivot=Vector((0,0,.64))
def smooth(a,b,f):
    t=max(0,min(1,(f-a)/(b-a)));return t*t*(3-2*t)
body_before={}
for f in [0,15,31,60,158,164,174,190,202]:
    s.frame_set(f);bpy.context.view_layer.update();body_before[f]={b.name:b.matrix.copy() for b in rig.pose.bones}
samples=[]
for f in range(203):
    travel=smooth(15,31,f)
    base=rest.lerp(front,travel)
    angle=15*smooth(31,40,f)
    phase='idle' if f<15 else 'move_front' if f<31 else 'tilt' if f<40 else 'ready'
    if 158<=f<164:
        t=smooth(158,164,f);angle=15*(1-t);base=front+Vector((0,.02*t,0));phase='recoil'
    elif 164<=f<174:
        t=smooth(164,172,f);angle=5*t;base=front+Vector((0,.02-.01*t,0));phase='settle'
    elif f>=174:
        t=smooth(174,190,f);angle=5*(1-t);base=(front+Vector((0,.01,0))).lerp(rest,t);phase='return' if f<190 else 'idle'
    rotation=Matrix.Rotation(math.radians(angle),3,'X')
    mount.location=base+pivot-rotation@pivot
    mount.rotation_mode='XYZ';mount.rotation_euler=(math.radians(angle),0,0)
    mount.keyframe_insert(data_path='location',frame=f);mount.keyframe_insert(data_path='rotation_euler',frame=f)
    samples.append({'frame':f,'phase':phase,'pitch_degrees':angle,'base_position':list(base)})
mount.animation_data.action.name='Staff Front Tilt Recoil Return'
mount.animation_data.action.use_fake_user=True
for layer in mount.animation_data.action.layers:
    for strip in layer.strips:
        for bag in strip.channelbags:
            for curve in bag.fcurves:
                for key in curve.keyframe_points:key.interpolation='LINEAR'
# Defer effects completely: retain only the original constant crystal material.
crystal=s.objects['05 | FLOATING CUT GEM'];nt=crystal.data.materials[0].node_tree;nt.animation_data_clear()
nt.nodes['Principled BSDF'].inputs['Emission Strength'].default_value=1.3
for marker in list(s.timeline_markers):s.timeline_markers.remove(marker)
for f,name in [(0,'Idle'),(15,'Reach / move front'),(31,'Front center'),(40,'Forward tilt'),(158,'Release cue - no FX'),(164,'Recoil peak'),(174,'Return'),(190,'Original position')]:s.timeline_markers.new(name,frame=f)
s['review_show_staff']=True
s['status']='Weapon trajectory review: front-center, tilt, post-release recoil, return; FX deferred'
s['staff_forward_tilt_degrees']=15;s['staff_recoil_pitch_degrees']=0;s['staff_recoil_distance']=.02
error=0;max_side_offset=0
for row in samples:
    f=row['frame'];s.frame_set(f);bpy.context.view_layer.update()
    row['gem_world']=list(gem.matrix_world.translation)
    if 31<=f<174:max_side_offset=max(max_side_offset,abs(gem.matrix_world.translation.x-(rig.matrix_world@rig.pose.bones['root'].head).x))
    if f in body_before:
        for b in rig.pose.bones:error=max(error,max(abs(b.matrix[i][j]-body_before[f][b.name][i][j]) for i in range(4) for j in range(4)))
assert error<1e-7,error
assert max_side_offset<1e-6,max_side_offset
s.frame_set(202);bpy.context.view_layer.update();end=mount.matrix_world.copy()
s.frame_set(0);bpy.context.view_layer.update();return_error=max(abs(end[i][j]-mount.matrix_world[i][j]) for i in range(4) for j in range(4))
assert return_error<1e-6,return_error
s.camera.location=(2.8,-5.5,2.2);target=Vector((-.08,-.3,.85));s.camera.rotation_euler=(target-s.camera.location).to_track_quat('-Z','Y').to_euler();s.camera.data.ortho_scale=2.35
for screen in bpy.data.screens:
    for area in screen.areas:
        if area.type=='VIEW_3D':
            space=area.spaces.active;space.shading.type='MATERIAL';space.overlay.show_overlays=False
            space.region_3d.view_perspective='ORTHO';space.region_3d.view_rotation=s.camera.rotation_euler.to_quaternion();space.region_3d.view_location=target;space.region_3d.view_distance=3.2
s.frame_start=0;s.frame_end=202;s.frame_set(0);s.sync_mode='FRAME_DROP'
text=bpy.data.texts.get('ANIMATION_REVIEW') or bpy.data.texts.new('ANIMATION_REVIEW');text.clear()
text.write('本轮只修改法杖轨迹，身体与走路不改。\n默认 Scene：02 Staff attack。\n原位 → 伸手时移到角色正前方 → 前倾 → 释放时间点 → 回弹 → 回原位。\n暂不接特效；宝石保留原始恒定材质，不做蓄能闪光。\n检查值：前倾 15°，回弹至直立并后移 0.02 场景单位，再收回原位。均保留可编辑关键帧。\n空格暂停／继续。\n')
bpy.ops.wm.save_as_mainfile(filepath=str(O/'elf-motion-review-front-staff.blend'))
report={'file':'elf-motion-review-front-staff.blend','body_pose_max_error':error,'front_axis_max_side_offset':max_side_offset,
        'return_transform_max_error':return_error,'fx_added':False,'frames':samples,
        'sha256':hashlib.sha256((O/'elf-motion-review-front-staff.blend').read_bytes()).hexdigest()}
(P/'trajectory-validation.json').write_text(json.dumps(report,ensure_ascii=False,indent=2)+'\n')
print('STAFF_TRAJECTORY',json.dumps({k:report[k] for k in ['body_pose_max_error','front_axis_max_side_offset','return_transform_max_error']}))
# Orthographic frontal and side checks expose sideways offset and pitch separately.
s.render.resolution_x=512;s.render.resolution_y=512;s.cycles.samples=12;s.cycles.use_denoising=True
for view,loc in [('front',(0,-6,1.8)),('side',(-6,-.3,1.8))]:
    s.camera.location=loc;s.camera.rotation_euler=(Vector((0,-.3,.85))-s.camera.location).to_track_quat('-Z','Y').to_euler()
    for f in [0,40,164,190]:
        s.frame_set(f);s.render.filepath=str(P/f'{view}-{f:03d}.png');bpy.ops.render.render(write_still=True)
