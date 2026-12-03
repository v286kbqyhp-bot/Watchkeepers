import bpy,json,math
from pathlib import Path
from mathutils import Vector
from mathutils.bvhtree import BVHTree
W=Path(__file__).resolve().parent
bpy.ops.wm.open_mainfile(filepath=str(W/'elf-archery-complete-review.blend'),load_ui=False);s=bpy.data.scenes['Elf - Complete archery'];bpy.context.window.scene=s
curve=bpy.data.objects['Bowstring - tips and nocking point'];arrow=bpy.data.objects['Kevin arrow - nocked then released'];targets=[bpy.data.objects[n] for n in ['Face','DarkNik Wavy Bob.001','Chest']]
hits=[]
for f in range(146):
 s.frame_set(f);bpy.context.view_layer.update();dg=bpy.context.evaluated_depsgraph_get();points=[Vector(p.co[:3]) for p in curve.data.splines[0].points]
 segs=[('upper string',points[0],points[1]),('lower string',points[1],points[2])]
 if not arrow.hide_render:segs.append(('arrow shaft',arrow.matrix_world@Vector((0,0,0)),arrow.matrix_world@Vector((0,100.1103668,0))))
 for ob in targets:
  tree=BVHTree.FromObject(ob,dg);iv=ob.matrix_world.inverted()
  for label,a,b in segs:
   a=iv@a;b=iv@b;direction=b-a
   loc,no,idx,dist=tree.ray_cast(a,direction.normalized(),direction.length)
   if loc is not None:hits.append({'frame':f,'target':ob.name,'segment':label,'hit':list(ob.matrix_world@loc),'distance_from_start':dist})
(W/'archery-contact-collisions.json').write_text(json.dumps(hits,indent=2));print(json.dumps(hits),flush=True)
