"""Prepare the existing floating-staff cast for actual Blender review; no new assets."""
import bpy,json
from pathlib import Path
from mathutils import Vector
O=Path(__file__).resolve().parent
bpy.ops.wm.open_mainfile(filepath=str(O/'cast-breathing-preview.blend'),load_ui=False)
s=bpy.context.scene;s['review_show_staff']=True
for o in s.objects:
    if o.type=='MESH':o.hide_set(o.hide_render)
src=bpy.data.objects.get('Quaternius original motion')
if src:src.hide_set(True)
# Existing crystal material, using the same charge/release strength modulation as V2.
gem=bpy.data.objects['05 | FLOATING CUT GEM'];nt=gem.data.materials[0].node_tree;nt.animation_data_clear()
strength=nt.nodes['Principled BSDF'].inputs['Emission Strength']
for f in range(203):
    charge=max(0,min(1,(f-127)/30)) if f<158 else max(0,1-(f-158)/15) if f<174 else 0
    flash=([.15,.45,.72,1,.65,.3,.1]+[0]*9)[f-158] if 158<=f<174 else 0
    strength.default_value=1.3*(1+.68*charge+.55*flash);strength.keyframe_insert('default_value',frame=f)
for marker in list(s.timeline_markers):s.timeline_markers.remove(marker)
for frame,name in [(0,'待机'),(15,'伸手'),(32,'呼吸循环'),(128,'蓄能'),(158,'释放'),(174,'收手'),(188,'回到待机')]:s.timeline_markers.new(name,frame=frame)
s.camera.location=(3.1,-5.5,2.5);s.camera.rotation_euler=(Vector((-.15,-.18,.85))-s.camera.location).to_track_quat('-Z','Y').to_euler();s.camera.data.ortho_scale=2.3
s.frame_start=0;s.frame_end=202;s.frame_set(0)
s['status']='Floating staff attack motion review; existing gem charge only, particle/projectile/impact FX not integrated'
text=bpy.data.texts.get('ANIMATION_REVIEW') or bpy.data.texts.new('ANIMATION_REVIEW');text.clear()
text.write('悬浮法杖攻击动作检查稿\n0–202 帧，30 fps。伸手 → 呼吸等待 → 宝石蓄能 → 释放 → 收手。\n法杖独立悬浮，不握持。宝石只复用已有材质发光变化；粒子、弹道和命中特效尚未接入。\n腿部使用 V5 修正绑定，仍需视觉检查。\n')
bpy.ops.wm.save_as_mainfile(filepath=str(O/'elf-staff-cast-review.blend'))
print('STAFF_REVIEW',bpy.data.filepath)
