"""Launch with Blender FILE.blend --python THIS.py; prepare editable UI and play once."""
import bpy,json,hashlib
from pathlib import Path
O=Path(__file__).resolve().parent
s=bpy.context.scene
bpy.context.preferences.view.show_splash=False
rig=bpy.data.objects.get('Elf Quaternius fitted rig')
if not rig or not rig.animation_data or not rig.animation_data.action:
    raise RuntimeError('No fitted character animation in this file')
for obj in bpy.context.selected_objects:obj.select_set(False)
rig.hide_set(False);rig.select_set(True);bpy.context.view_layer.objects.active=rig
for obj in s.objects:
    if obj.type=='MESH':obj.hide_set(obj.hide_render if s.get('review_show_staff',False) else not bool(obj.get('source_asset')))
source=bpy.data.objects.get('Quaternius original motion')
if source:source.hide_set(True)
for screen in bpy.data.screens:
    for area in screen.areas:
        if area.type=='VIEW_3D':
            space=area.spaces.active;space.shading.type='MATERIAL'
            space.shading.use_scene_lights=False;space.shading.use_scene_world=False
            space.overlay.show_overlays=False
            space.region_3d.view_perspective='CAMERA';space.region_3d.view_camera_zoom=10
        elif area.type=='PROPERTIES':area.spaces.active.context='DATA'
s.sync_mode='FRAME_DROP';s.frame_set(s.frame_start)
s['review_instructions']='Space: pause/play. Middle mouse: orbit after leaving camera with Numpad 0. Inspection draft, not approved.'
text=bpy.data.texts.get('ANIMATION_REVIEW') or bpy.data.texts.new('ANIMATION_REVIEW')
text.clear();text.write(f'当前工程：{bpy.data.filepath}\n动作：{rig.animation_data.action.name}\n帧率：{s.render.fps}\n循环范围：{s.frame_start}–{s.frame_end}\n状态：{s.get("status","检查稿，未获作者视觉认可")}\n空格暂停／继续；可直接编辑骨架和权重。\n走路与施法已改用 character-rig-v5.blend，旧预览不作为通过依据。\n')
if len(bpy.data.scenes)>1:text.write('\n右上角 Scene 切换：\n01 Walk - shorter landing：缩短落脚停留，整体仍为 40 帧。\n02 Staff attack：当前的悬浮法杖攻击，0–202 帧。\n')
bpy.ops.wm.save_as_mainfile(filepath=bpy.data.filepath)
state={'path':bpy.data.filepath,'action':rig.animation_data.action.name,'fps':s.render.fps,
       'frame_start':s.frame_start,'frame_end':s.frame_end,'status':'inspection draft',
       'sha256':hashlib.sha256(Path(bpy.data.filepath).read_bytes()).hexdigest()}
attempts=0
def check_playing():
    global attempts
    attempts+=1
    state['observed_frame']=s.frame_current
    state['playing']=any(w.screen.is_animation_playing for w in bpy.context.window_manager.windows)
    state['frame_advanced']=s.frame_current!=state['initial_frame']
    (O/'blender-handoff.json').write_text(json.dumps(state,ensure_ascii=False,indent=2)+'\n')
    if state['frame_advanced']:
        for window in bpy.context.window_manager.windows:
            area=next((a for a in window.screen.areas if a.type=='VIEW_3D'),None)
            if area:
                path=O/(Path(bpy.data.filepath).stem+'-blender-window.png')
                with bpy.context.temp_override(window=window,area=area):bpy.ops.screen.screenshot(filepath=str(path))
                state['window_screenshot']=str(path)
                (O/'blender-handoff.json').write_text(json.dumps(state,ensure_ascii=False,indent=2)+'\n')
                break
    return .7 if not state['frame_advanced'] and attempts<15 else None
def start_playing():
    for window in bpy.context.window_manager.windows:
        area=next((a for a in window.screen.areas if a.type=='VIEW_3D'),None)
        if area:
            state['initial_frame']=s.frame_current
            if not window.screen.is_animation_playing:
                with bpy.context.temp_override(window=window,area=area):bpy.ops.screen.animation_play()
            bpy.app.timers.register(check_playing,first_interval=1.2)
            return None
    return .5
bpy.app.timers.register(start_playing,first_interval=1.5)
