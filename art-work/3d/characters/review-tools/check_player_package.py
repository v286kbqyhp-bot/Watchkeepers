import bpy,json,hashlib,sys,numpy as np
from pathlib import Path
root=Path(__file__).resolve().parent.parent
out=root/(sys.argv[sys.argv.index('--')+1] if '--' in sys.argv else 'review-20261201');m=json.loads((out/'manifest.json').read_text())
file=Path(m['file']);assert hashlib.sha256(file.read_bytes()).hexdigest()==m['sha256']
bpy.ops.wm.open_mainfile(filepath=str(file),load_ui=False)
actual={}
for r in m['scenes']:
 s=bpy.data.scenes[r['scene']];bpy.context.window.scene=s
 assert hashlib.sha256(Path(r['source']).read_bytes()).hexdigest()==r['source_sha256']
 row={}
 for f in sorted({s.frame_start,(s.frame_start+s.frame_end)//2,s.frame_end}):
  s.frame_set(f);dg=bpy.context.evaluated_depsgraph_get();h=hashlib.sha256()
  for o in sorted(s.objects,key=lambda x:x.name):
   if o.type!='MESH' or o.hide_render:continue
   ev=o.evaluated_get(dg);v=np.empty(len(ev.data.vertices)*3,np.float32);ev.data.vertices.foreach_get('co',v);h.update(o.name.encode());h.update(v.tobytes());h.update(np.array(ev.matrix_world,np.float32).tobytes())
  row[str(f)]=h.hexdigest()
 actual[s.name]=row
assert actual==m['geometry_receipt'],'Saved geometry differs from package before save'
missing=[i for i in bpy.data.images if i.source=='FILE' and not i.packed_file and i.filepath and not Path(bpy.path.abspath(i.filepath)).exists()]
used=[];unused=[]
for im in missing:
 links=[]
 for mat in bpy.data.materials:
  if not mat.use_nodes:continue
  for n in mat.node_tree.nodes:
   if n.type=='TEX_IMAGE' and n.image==im:
    links.append({'material':mat.name,'node':n.name,'linked_outputs':sum(len(s.links) for s in n.outputs)})
 row={'image':im.name,'file':im.filepath,'material_nodes':links,'users':im.users}
 (used if any(x['linked_outputs'] for x in links) else unused).append(row)
report={'sha256':m['sha256'],'scene_count':len(actual),'saved_evaluated_geometry_matches':True,'all_source_hashes_match':True,'missing_connected_images':used,'missing_unconnected_images':unused,'status':'Package readback verified; author visual review pending' if not used else 'Connected texture investigation required'}
(out/'package-verification.json').write_text(json.dumps(report,indent=2));print(json.dumps(report),flush=True)
assert not used,used
