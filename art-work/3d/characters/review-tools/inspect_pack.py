import bpy,json,sys
from pathlib import Path
p=Path(sys.argv[sys.argv.index('--')+1]);bpy.ops.wm.open_mainfile(filepath=str(p),load_ui=False)
out=[]
for s in bpy.data.scenes:
 bpy.context.window.scene=s;s.frame_set(0);row={'scene':s.name,'props':dict(s.items()),'objects':[]}
 for o in s.objects:
  if o.type in ['MESH','ARMATURE','EMPTY','CURVE']:
   row['objects'].append({'name':o.name,'type':o.type,'parent':o.parent.name if o.parent else None,'hidden':o.hide_render,'location':list(o.location),'action':o.animation_data.action.name if o.animation_data and o.animation_data.action else None,'bones':len(o.data.bones) if o.type=='ARMATURE' else None,'shape_keys':[(k.name,k.value) for k in o.data.shape_keys.key_blocks] if o.type=='MESH' and o.data.shape_keys else None})
 out.append(row)
Path('/tmp/'+p.stem+'-inspect.json').write_text(json.dumps(out,indent=2,default=str))
