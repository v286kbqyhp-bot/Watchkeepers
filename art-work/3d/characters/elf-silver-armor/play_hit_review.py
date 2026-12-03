"""Launch with Blender FILE --python THIS.py for a native material preview and playback receipt."""
import bpy,json,hashlib
from pathlib import Path
O=Path(__file__).resolve().parent
s=bpy.data.scenes['Elf - chest and head hit review']
bpy.context.window.scene=s
s.frame_set(0);s.sync_mode='FRAME_DROP'
record={'file':bpy.data.filepath,'sha256':hashlib.sha256(Path(bpy.data.filepath).read_bytes()).hexdigest(),'scene':s.name,'action':bpy.data.objects['Elf Quaternius fitted rig'].animation_data.action.name,'fps':30,'range':[s.frame_start,s.frame_end],'observed':[],'status':'inspection draft'}
count=0

def observe():
    global count
    count+=1
    record['observed'].append({'frame':s.frame_current,'playing':any(w.screen.is_animation_playing for w in bpy.context.window_manager.windows)})
    (O/'hit-blender-handoff.json').write_text(json.dumps(record,ensure_ascii=False,indent=2)+'\n')
    if count in [3,5,7,9]:
        for w in bpy.context.window_manager.windows:
            a=next((a for a in w.screen.areas if a.type=='VIEW_3D'),None)
            if a:
                with bpy.context.temp_override(window=w,area=a):
                    bpy.ops.screen.screenshot(filepath=str(O/f'hit-blender-window-{count}.png'))
                break
    return .7 if count<10 else None

def start():
    for w in bpy.context.window_manager.windows:
        a=next((a for a in w.screen.areas if a.type=='VIEW_3D'),None)
        if a:
            sp=a.spaces.active
            sp.shading.type='MATERIAL';sp.shading.use_scene_lights=False;sp.shading.use_scene_world=False
            sp.overlay.show_overlays=False
            sp.region_3d.view_perspective='CAMERA';sp.region_3d.view_camera_zoom=10
            with bpy.context.temp_override(window=w,area=a):
                if not w.screen.is_animation_playing:bpy.ops.screen.animation_play()
            bpy.app.timers.register(observe,first_interval=2)
            return None
    return .5
bpy.app.timers.register(start,first_interval=1)
