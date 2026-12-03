"""Export authored Pixelorama components as four independent Godot Node2D scenes."""
from pathlib import Path
import json, shutil

WORK = Path(__file__).resolve().parent
OUT = WORK / 'godot-preview'
(OUT / 'components').mkdir(parents=True, exist_ok=True)
components = json.loads((WORK / 'components.json').read_text())
validation = json.loads((WORK / 'validation.json').read_text())
assert not validation['failures'], validation['failures']
origins = [r['frame_origin'] for r in validation['panels']]
for item in components:
    dest = OUT / 'components' / f"layer-{item['index']:02d}.png"
    shutil.copyfile(item['png'], dest)
    item['resource'] = 'res://components/' + dest.name
for number in range(1, 5):
    owned = [c for c in components if c['panel'] == number]
    origin = origins[number - 1]
    lines = [f'[gd_scene load_steps={len(owned)+1} format=3]']
    for c in owned:
        lines += [f'[ext_resource type="Texture2D" path="{c["resource"]}" id="t{c["index"]}"]']
    lines += [f'[node name="Panel{number:02d}" type="Node2D"]', 'texture_filter = 1',
              f'metadata/panel_id = {number}',
              'metadata/authoring_note = "边框 → 背景 → 人物 → 对话框 → 像素文字；只需动画此父节点"']
    for c in owned:
        label = c['name'].replace('/', '_').replace('／', '_')
        lines += [f'[node name="L{c["index"]:02d}_{label}" type="Sprite2D" parent="."]',
                  'centered = false', 'texture_filter = 1', 'z_as_relative = false',
                  f'z_index = {c["index"]}',
                  f'position = Vector2({-origin[0]}, {-origin[1]})',
                  f'texture = ExtResource("t{c["index"]}")']
    (OUT / f'panel_{number:02d}.tscn').write_text('\n\n'.join(lines)+'\n')
paper = next(c for c in components if c['panel'] == 0)
lines = ['[gd_scene load_steps=6 format=3]',
         f'[ext_resource type="Texture2D" path="{paper["resource"]}" id="paper"]']
for number in range(1, 5):
    lines += [f'[ext_resource type="PackedScene" path="res://panel_{number:02d}.tscn" id="p{number}"]']
lines += ['[node name="ImperialCouncil" type="Node2D"]', 'texture_filter = 1',
          '[node name="Paper" type="Sprite2D" parent="."]', 'centered = false',
          'z_index = -1', 'texture = ExtResource("paper")']
for number, (x, y) in enumerate(origins, 1):
    lines += [f'[node name="Panel{number:02d}" parent="." instance=ExtResource("p{number}")]',
              f'position = Vector2({x}, {y})']
(OUT / 'page.tscn').write_text('\n\n'.join(lines)+'\n')
(OUT / 'project.godot').write_text('''config_version=5
[application]
config/name="御前会议 · 独立分镜节点审阅"
run/main_scene="res://page.tscn"
[display]
window/size/viewport_width=683
window/size/viewport_height=512
window/size/window_width_override=1366
window/size/window_height_override=1024
window/stretch/mode="canvas_items"
[rendering]
renderer/rendering_method="gl_compatibility"
textures/default_filters/use_nearest_mipmap_filter=false
''')
(OUT / 'components.json').write_text(json.dumps(components,ensure_ascii=False,indent=2))
(WORK / 'dialogue.json').write_text(json.dumps(validation['texts'],ensure_ascii=False,indent=2))
print('Exported 4 independent panel scenes,',len(components),'component layers.')
