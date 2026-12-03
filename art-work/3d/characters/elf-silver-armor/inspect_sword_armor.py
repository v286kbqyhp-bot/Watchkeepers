import bpy,json,numpy as np
from pathlib import Path
from mathutils import Vector
W=Path(__file__).resolve().parent;P=W.parents[3]/'art-work/2d/characters/elf-silver-armor/sword-armor-fix';P.mkdir(parents=True,exist_ok=True)
bpy.ops.wm.open_mainfile(filepath=str(W/'elf-sword-attack-review.blend'),load_ui=False);s=bpy.context.scene;rig=bpy.data.objects['Elf Quaternius fitted rig'];out={}
for name in ['Chest','ArmChest','Cloth','Belt']:
 o=bpy.data.objects[name];parents=list(range(len(o.data.vertices)))
 def root(i):
  while parents[i]!=i:parents[i]=parents[parents[i]];i=parents[i]
  return i
 for e in o.data.edges:a,b=map(root,e.vertices);parents[a]=b
 comps={}
 for v in o.data.vertices:comps.setdefault(root(v.index),[]).append(v.index)
 stats=[]
 for ids in sorted(comps.values(),key=len,reverse=True):
  if len(ids)<8:continue
  v=np.array([o.data.vertices[i].co[:] for i in ids]);ws={}
  for i in ids:
   for g in o.data.vertices[i].groups:ws[o.vertex_groups[g.group].name]=ws.get(o.vertex_groups[g.group].name,0)+g.weight/len(ids)
  stats.append({'count':len(ids),'min':v.min(0).tolist(),'max':v.max(0).tolist(),'weights':ws})
 out[name]={'verts':len(o.data.vertices),'transform':[list(r) for r in o.matrix_world],'components':stats,'modifiers':[(m.name,m.type) for m in o.modifiers]}
(W/'sword-armor-intake.json').write_text(json.dumps(out,indent=2));print(json.dumps(out),flush=True)
s.render.resolution_x=s.render.resolution_y=800;s.render.resolution_percentage=100;s.cycles.samples=8;s.cycles.use_denoising=True
for view,loc in [('front',(0,-5,1.55)),('front45',(-4,-5,2)),('back',(0,5,1.6))]:
 s.camera.location=loc;s.camera.rotation_euler=(Vector((0,0,1.25))-s.camera.location).to_track_quat('-Z','Y').to_euler();s.camera.data.ortho_scale=1.35
 for f in [0,31,34,41,51]:
  s.frame_set(f);s.render.filepath=str(P/f'before-{view}-{f:03}.png');bpy.ops.render.render(write_still=True)
