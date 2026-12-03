import bpy,json
from pathlib import Path
from mathutils import Vector
W=Path(__file__).resolve().parent;bpy.ops.wm.open_mainfile(filepath=str(W/'goblin-sword-refit-review.blend'),load_ui=False);s=bpy.context.scene;o=bpy.data.objects['GOBLIN'];r=bpy.data.objects['rafa-durand-goblin fitted rig']
def sm(t):t=max(0,min(1,t));return t*t*(3-2*t)
for v in o.data.vertices:
 x,y,z=v.co
 if not 1.21<z<1.66 or abs(x)>.225:continue
 blend=(1-sm((abs(x)-.155)/.07))*sm((z-1.21)/.1)*(1-sm((z-1.585)/.075))
 if blend<=0:continue
 d={o.vertex_groups[g.group].name:g.weight*(1-blend) for g in v.groups};d['spine_03']=d.get('spine_03',0)+blend
 for vg in o.vertex_groups:vg.remove([v.index])
 for n,w in d.items():
  if w>1e-8:o.vertex_groups[n].add([v.index],w,'REPLACE')
s.frame_set(36);s.camera.location=(-6,-4,2.3);s.camera.rotation_euler=(Vector((0,-.05,1.1))-s.camera.location).to_track_quat('-Z','Y').to_euler();s.camera.data.ortho_scale=2.1;s.render.resolution_x=s.render.resolution_y=800;s.cycles.samples=8;s.render.filepath='/tmp/goblin-ribcage.png';bpy.ops.render.render(write_still=True)
bpy.ops.wm.save_as_mainfile(filepath=str(W/'goblin-sword-ribcage-trial.blend'),compress=True)
