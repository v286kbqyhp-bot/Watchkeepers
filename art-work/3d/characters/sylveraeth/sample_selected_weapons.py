"""Read selected, existing props and their source animation; no mesh modification."""
import bpy,json,hashlib
from pathlib import Path
W=Path(__file__).resolve().parent;E=W.parent/'elf-silver-armor';out={}
def mat(M):return [list(r) for r in M]
for kind,file,scene,root in [('staff','elf-motion-review-front-staff.blend','02 Staff attack','Independent floating staff'),('bow','elf-archery-complete-review.blend','Elf - Complete archery','Kevin bow - elf grip'),('sword','elf-sword-lower-armor-review.blend','Elf - Sword lower armor corrected','Fab Claymore - right hand review')]:
 bpy.ops.wm.open_mainfile(filepath=str(E/file),load_ui=False);s=bpy.data.scenes[scene];bpy.context.window.scene=s;o=bpy.data.objects[root];samples=[];names=[o.name]+[x.name for x in o.children_recursive]
 if kind=='bow':names+=['Kevin arrow - nocked then released','Bowstring - tips and nocking point']
 for f in range({'staff':203,'bow':146,'sword':101}[kind]):
  s.frame_set(f);bpy.context.view_layer.update();d={'matrix':mat(o.matrix_world)}
  if kind=='bow':
   d['bones']={b.name:mat(b.matrix_basis) for b in o.pose.bones};curve=bpy.data.objects['Bowstring - tips and nocking point'];d['string']=[list(p.co) for p in curve.data.splines[0].points];a=bpy.data.objects['Kevin arrow - nocked then released'];d['arrow']=mat(a.matrix_world)
  samples.append(d)
 out[kind]={'file':file,'sha256':hashlib.sha256((E/file).read_bytes()).hexdigest(),'root':root,'objects':names,'samples':samples}
 print(kind,names)
(W/'selected-weapon-motion.json').write_text(json.dumps(out))
