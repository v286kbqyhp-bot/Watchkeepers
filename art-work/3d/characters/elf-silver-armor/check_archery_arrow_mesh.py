import bpy,json
from pathlib import Path
from mathutils.bvhtree import BVHTree
W=Path(__file__).resolve().parent
bpy.ops.wm.open_mainfile(filepath=str(W/'elf-archery-complete-review.blend'),load_ui=False);s=bpy.data.scenes['Elf - Complete archery'];bpy.context.window.scene=s
arrow=bpy.data.objects['Kevin arrow - nocked then released'];out=[]
def tree(ob,dg):
 e=ob.evaluated_get(dg);return BVHTree.FromPolygons([e.matrix_world@v.co for v in e.data.vertices],[list(p.vertices) for p in e.data.polygons])
for f in [0,6,12,35,65,104,105,105.25,105.5,105.75,106,106.25,106.5,107]:
 s.frame_set(int(f),subframe=f-int(f));dg=bpy.context.evaluated_depsgraph_get();dg.update();a=tree(arrow,dg)
 for n in ['Face','DarkNik Wavy Bob.001','Human_BowMesh']:
  hits=a.overlap(tree(bpy.data.objects[n],dg))
  if hits:out.append({'frame':f,'object':n,'triangle_pairs':len(hits)})
print(json.dumps(out));(W/'archery-arrow-mesh-contact.json').write_text(json.dumps(out,indent=2))
