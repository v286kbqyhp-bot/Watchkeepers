"""
打开独立平视正前审阅工程 camp-eyelevel-characters-review.blend，
切至 CampEyeLevelCam 平视相机、Material Preview 材质视图并循环播放呼吸待机动画，
保护其他正在运行的 Blender 实例，同时写入实机播放与截图核验记录。
"""

import json
from pathlib import Path
import bpy

REPO_ROOT = Path(__file__).resolve().parents[4]
OUT_DIR = REPO_ROOT / "docs/art/camp"
OUT_DIR.mkdir(parents=True, exist_ok=True)


def setup_playback():
    wm = bpy.context.window_manager
    if not wm.windows:
        return 0.5
    win = wm.windows[0]
    sc = win.scene
    if "CampEyeLevelCam" in sc.objects:
        sc.camera = sc.objects["CampEyeLevelCam"]
    sc.frame_set(sc.frame_start)
    sc.sync_mode = "FRAME_DROP"

    for area in win.screen.areas:
        if area.type == "VIEW_3D":
            sp = area.spaces.active
            sp.shading.type = "MATERIAL"
            sp.shading.use_scene_lights = True
            sp.shading.use_scene_world = True
            sp.overlay.show_overlays = False
            sp.region_3d.view_perspective = "CAMERA"
            with bpy.context.temp_override(window=win, area=area):
                if not win.screen.is_animation_playing:
                    bpy.ops.screen.animation_play()

    bpy.app.timers.register(capture_proof, first_interval=2.0)
    return None


def capture_proof():
    wm = bpy.context.window_manager
    if not wm.windows:
        return None
    win = wm.windows[0]
    sc = win.scene
    shot_path = OUT_DIR / "blender-eyelevel-handoff.png"
    with bpy.context.temp_override(window=win):
        bpy.ops.screen.screenshot(filepath=str(shot_path))

    report = {
        "blend_file": bpy.data.filepath,
        "scene": sc.name,
        "camera": sc.camera.name if sc.camera else None,
        "frame_range": [sc.frame_start, sc.frame_end],
        "fps": sc.render.fps,
        "sampled_frame": sc.frame_current,
        "is_playing": win.screen.is_animation_playing,
        "status": "review_draft_awaiting_author_confirmation",
    }
    (OUT_DIR / "blender-eyelevel-handoff.json").write_text(json.dumps(report, ensure_ascii=False, indent=2))
    return None


bpy.app.timers.register(setup_playback, first_interval=1.2)
