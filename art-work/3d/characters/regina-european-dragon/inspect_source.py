import bpy,json
from pathlib import Path
R=Path('/Users/a488/Documents/ChatGPT/16days');O=R/'art-work/3d/characters/regina-european-dragon'
bpy.ops.wm.read_factory_settings(use_empty=True)
f=next((R/'art-library/sources/3d/characters/regina-european-dragon/original/source/unpacked').rglob('*.fbx'))
bpy.ops.import_scene.fbx(filepath=str(f),use_anim=True)
r={'objects':[],'actions':[]}
for ob in bpy.data.objects:
 d={'name':ob.name,'type':ob.type,'parent':ob.parent.name if ob.parent else None,'scale':list(ob.scale),'dim':list(ob.dimensions)}
 if ob.type=='ARMATURE':d['bones']=[{'name':b.name,'parent':b.parent.name if b.parent else None,'head':list(b.head_local),'tail':list(b.tail_local)} for b in ob.data.bones]
 if ob.type=='MESH':d.update(vertices=len(ob.data.vertices),materials=[m.name for m in ob.data.materials])
 r['objects'].append(d)
for a in bpy.data.actions:r['actions'].append({'name':a.name,'range':list(a.frame_range),'slots':[s.identifier for s in a.slots]})
r['images']=[{'name':i.name,'path':i.filepath,'size':list(i.size)} for i in bpy.data.images]
(O/'source-inspection.json').write_text(json.dumps(r,indent=2));bpy.ops.wm.save_as_mainfile(filepath=str(O/'source-import.blend'))
print(json.dumps({'actions':r['actions'],'objects':[{k:v for k,v in o.items() if k!='bones'} for o in r['objects']],'images':r['images']}))
