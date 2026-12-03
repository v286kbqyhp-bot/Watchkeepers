import bpy
from pathlib import Path
p=Path(__file__).resolve().parent/'elf-kevin-archery-review.blend'
bpy.ops.wm.open_mainfile(filepath=str(p),load_ui=False)
s=bpy.data.scenes['01 Elf - Kevin female archery'];bpy.context.window.scene=s
for o in list(s.objects):
 if (o.type=='MESH' and o.hide_render) or (o.type=='EMPTY') or (o.type=='ARMATURE' and o.name not in ['Elf Quaternius fitted rig','Kevin bow - elf grip']):bpy.data.objects.remove(o,do_unlink=True)
bpy.data.orphans_purge(do_local_ids=True,do_linked_ids=False,do_recursive=True)
bpy.ops.wm.save_as_mainfile(filepath=str(p),compress=True)
print('FILE_SIZE',p.stat().st_size)
