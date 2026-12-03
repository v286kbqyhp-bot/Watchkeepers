import bpy,json
from pathlib import Path
r=Path('/Users/a488/Documents/ChatGPT/16days/art-work/3d/characters')
res=[]
for who,file in [('rafa-durand-goblin','goblin-sword-structure-fixed-review.blend'),('rafa-durand-goblin','goblin-defeat-review.blend'),('elf-silver-armor','elf-defeat-review.blend'),('sylveraeth','druid-floating-attacks-review.blend'),('sylveraeth','druid-fall-review.blend')]:
 bpy.ops.wm.open_mainfile(filepath=str(r/who/file),load_ui=False)
 res.append({'who':who,'file':file,'scenes':[{'name':s.name,'range':[s.frame_start,s.frame_end],'markers':[(m.name,m.frame) for m in s.timeline_markers]} for s in bpy.data.scenes]})
Path('/tmp/16days-extra-assets.json').write_text(json.dumps(res))
