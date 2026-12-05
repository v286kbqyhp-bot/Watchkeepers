"""Copy the approved native layers and dialogue metadata into the game resource root."""
from pathlib import Path
import json
import shutil

ROOT = Path(__file__).resolve().parents[3]
OUT = ROOT / 'game/title/art/prologue'
OUT.mkdir(parents=True, exist_ok=True)
pages = []
source = ROOT / 'art-work/2d/comics/imperial-council-v2'
components = json.loads((source / 'components.json').read_text())
validation = json.loads((source / 'validation.json').read_text())
texts = {d['layer']: d for d in json.loads((source / 'dialogue.json').read_text())}
speakers = {'台词1': 'baron', '台词2': 'baron', '台词3': 'king', '说明5': 'baron', '台词6': 'king', '台词7': 'baron'}
council_reading = {
 '台词1': [184, 130, 150, 67], '台词2': [420, 23, 83, 61],
 '台词3': [512, 34, 60, 48], '说明5': [580, 114, 86, 62],
 '台词6': [476, 205, 145, 76], '台词7': [377, 399, 118, 67],
}
page = {'title': '御前会议', 'voices': {'baron': 0, 'king': 1}, 'size': validation['size'], 'panels': []}
for number, panel in enumerate(validation['panels'], 1):
    origin = panel['visual_origin']
    data = {'number': number, 'origin': origin, 'size': panel['size'], 'layers': [], 'lines': []}
    for c in components:
        if c['panel'] != number:
            continue
        name = c['name']
        stem = name.split('／')[0]
        if name in texts and stem in speakers:
            t = texts[name]
            data['lines'].append({'speaker': speakers[stem], 'text': t['text'],
                'position': [t['position'][i] - origin[i] for i in range(2)],
                'font_size': 12, 'line_spacing': -1, 'color': '252420',
                'reading_bounds': [council_reading[stem][0]-origin[0], council_reading[stem][1]-origin[1], *council_reading[stem][2:]],
                'reading_font_max': 14})
            continue
        filename = f'council-{c["index"]:02d}.png'
        shutil.copyfile(c['png'], OUT / filename)
        role = 'actor' if name.startswith(('king／', 'baron／')) else 'static'
        data['layers'].append({'name': name, 'role': role, 'position': [-v for v in origin],
            'texture': 'res://title/art/prologue/' + filename})
    page['panels'].append(data)
pages.append(page)

source = ROOT / 'art-work/2d/comics/erin-house-v2'
metadata = json.loads((source / '分层与检查.json').read_text())
assert not metadata['failures']
# These are the exact positions and intentional line breaks from the native text layers.
dialogue = {
    '①男爵': ('baron', [208, 103], '国王交给了我\n一项任务，要派人\n前往东部边境，\n采集地精领地上\n的水晶。\n你可有合适的人选？'),
    '③推荐艾琳': ('hiel', [505, 153.5], '洛萨特家的女儿\n艾琳，还被软禁\n在他们的宅邸里。\n她出身魔法世家，\n也懂得魔法，\n应该是个不错\n的人选。'),
    '④希尔安排采集': ('hiel', [355, 625], '洛萨特小姐，困在这宅子里这么久，\n也该出去透透气了。男爵安排你\n去东境，采集地精领地上的水晶。'),
    '⑤艾琳答应': ('erin', [326, 768.5], '既然是男爵\n的安排，\n我去便是。'),
    '艾琳内心独白': ('erin', [1090, 152], '出去透透气……\n\n只要离开这里，\n就有机会逃走。'),
}
house_reading = {
 '①男爵': [202, 91, 118, 142, 18],
 '③推荐艾琳': [489, 124, 117, 176, 18],
 '④希尔安排采集': [343, 612, 220, 88, 18],
 '⑤艾琳答应': [311, 751, 112, 89, 22],
 '艾琳内心独白': [1077, 111, 174, 194, 24],
}
page = {'title': '洛萨特宅邸', 'voices': {'baron': 0, 'hiel': 2, 'erin': 3}, 'size': metadata['size'], 'panels': []}
for panel in metadata['panels']:
    number = panel['panel']; origin = panel['origin']
    data = {'number': number, 'origin': origin, 'size': panel['size'], 'layers': [], 'lines': []}
    for item in panel['layers']:
        name = item['name']; key = name.removeprefix('最上层文字／')
        if key in dialogue:
            speaker, pos, text = dialogue[key]
            data['lines'].append({'speaker': speaker, 'text': text,
                'position': [pos[i] - origin[i] for i in range(2)],
                'font_size': 12, 'line_spacing': 1, 'color': '171c1b',
                'thought': key == '艾琳内心独白',
                'reading_bounds': [house_reading[key][0]-origin[0], house_reading[key][1]-origin[1], *house_reading[key][2:4]],
                'reading_font_max': house_reading[key][4]})
            continue
        if key == '②身份':
            data.setdefault('captions', []).append({'name': name, 'text': '哈克南良男爵的手下',
                'position': [313-origin[0], 496-origin[1]], 'font_size': 12, 'line_spacing': 0,
                'color': '171c1b', 'reading_bounds': [313-origin[0], 494-origin[1], 150, 34], 'reading_font_max': 16})
            continue
        filename = f'house-{number:02d}-{item["file"]}'
        shutil.copyfile(source / '独立分格' / f'{number:02d}' / item['file'], OUT / filename)
        actor = any(word in name for word in ('底色', '原稿表情', '原稿动作', '原稿线条', '原稿侧脸', '黑色帽兜', '出发人物', '惨白肤色'))
        data['layers'].append({'name': name, 'role': 'actor' if actor else 'static', 'position': [0, 0],
            'texture': 'res://title/art/prologue/' + filename})
    if number == 5:
        data['finish_after'] = 1.8
    page['panels'].append(data)
pages.append(page)
(OUT / 'pages.json').write_text(json.dumps(pages, ensure_ascii=False, indent=2))
for i in range(1, 4):
    filename = f'voice-{i:02d}-blip.wav'
    shutil.copyfile(ROOT / 'art-library/ready/shared/audio/council-dialogue-blips' / filename, OUT / filename)
print('Exported two pages / nine independent panels; original dialogue and approved character voices.')

for i in range(1, 4):
    filename = f'bright-{i:02d}.wav'
    shutil.copyfile(ROOT / 'art-work/shared/audio/comic-bright-voices' / filename, OUT / filename)
(OUT / 'character_voices.json').write_text(json.dumps({
    'baron': 'voice-01-blip.wav', 'king': 'voice-02-blip.wav', 'hiel': 'voice-03-blip.wav',
    'erin': 'bright-01.wav', 'elf': 'bright-02.wav', 'druid': 'bright-03.wav',
}, ensure_ascii=False, indent=2))
