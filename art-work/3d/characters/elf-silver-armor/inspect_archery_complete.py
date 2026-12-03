import bpy,json,numpy as np
from pathlib import Path
from mathutils import Vector
W=Path(__file__).resolve().parent;R=W.parents[3]
bpy.ops.wm.open_mainfile(filepath=str(W/'elf-kevin-archery-review.blend'),load_ui=False)
s=bpy.data.scenes['01 Elf - Kevin female archery'];bpy.context.window.scene=s
def info(o):
 d={'name':o.name,'type':o.type,'parent':o.parent.name if o.parent else None,'matrix':list(map(list,o.matrix_world))}
 if o.type=='ARMATURE':d['bones']=[{'name':b.name,'head':list(b.head_local),'tail':list(b.tail_local),'parent':b.parent.name if b.parent else None} for b in o.data.bones]
 if o.type=='MESH':
  v=np.array([tuple(v.co) for v in o.data.vertices]);d.update(vertices=len(v),bounds=[v.min(0).tolist(),v.max(0).tolist()],groups=[g.name for g in o.vertex_groups],modifiers=[(m.name,m.type) for m in o.modifiers],shape_keys=[k.name for k in o.data.shape_keys.key_blocks] if o.data.shape_keys else [])
 return d
report={'scenes':list(bpy.data.scenes.keys()),'objects':[info(o) for o in s.objects]}
rig=bpy.data.objects['Elf Quaternius fitted rig'];bow=bpy.data.objects['Kevin bow - elf grip'];report['poses']=[]
for f in [0,6,12,18,24,35,104,105,106,107,108,109,110,112,116,128,144]:
 s.frame_set(f);bpy.context.view_layer.update()
 p={'frame':f,'bow_world':list(map(list,bow.matrix_world))}
 p['hands']={n:{'matrix':list(map(list,rig.matrix_world@rig.pose.bones[n].matrix)),'head':list(rig.matrix_world@rig.pose.bones[n].head),'tail':list(rig.matrix_world@rig.pose.bones[n].tail)} for n in ['hand_l','hand_r','index_01_r','index_02_r','index_03_r','middle_02_r','thumb_02_r']}
 report['poses'].append(p)
before=set(bpy.data.objects);bpy.ops.import_scene.fbx(filepath=str(R/'art-library/sources/3d/animations/kevin-human-archer-free/original/Models/Props/HumanArcher_Arrow.fbx'));added=set(bpy.data.objects)-before
report['arrow']=[info(o) for o in added]
for o in list(s.objects):
 if o.type=='MESH' and ('Bow' in o.name or o in added):
  np.savez_compressed(W/('inspect-'+o.name+'.npz'),v=np.array([tuple(v.co) for v in o.data.vertices]),edges=np.array([tuple(e.vertices) for e in o.data.edges]),weights=np.array([[next((g.weight for g in v.groups if g.group==i),0) for i in range(len(o.vertex_groups))] for v in o.data.vertices]))
(W/'archery-complete-inspection.json').write_text(json.dumps(report,indent=2));print(json.dumps({'objects':[(o.name,o.type) for o in s.objects],'arrow':report['arrow']},indent=2),flush=True)
