"""Diagnostic skin-edge distortion measurements; not a visual acceptance test."""
import bpy,json,hashlib
import numpy as np
from pathlib import Path
R=Path(__file__).resolve().parents[4];W=R/'art-work/3d/characters/rafa-durand-goblin';ids=json.loads(Path(__file__).with_name('goblin-original-components.json').read_text())['indices']['2396'];report=[]
for file in ['defeat-review.blend','defeat-heat-trial.blend','defeat-direction-trial.blend','defeat-swing-trial.blend']:
 bpy.ops.wm.open_mainfile(filepath=str(W/file),load_ui=False);ob=bpy.data.objects['GOBLIN'];rig=bpy.data.objects['rafa-durand-goblin fitted rig'];n=len(ob.data.vertices)
 v=np.empty(n*3,dtype=np.float32);ob.data.vertices.foreach_get('co',v);v=v.reshape(-1,3)
 es=np.empty(len(ob.data.edges)*2,dtype=np.int32);ob.data.edges.foreach_get('vertices',es);es=es.reshape(-1,2);mask=np.zeros(n,dtype=bool);mask[ids]=True;es=es[mask[es].all(axis=1)]
 base=np.linalg.norm(v[es[:,1]]-v[es[:,0]],axis=1);es=es[base>.001];base=base[base>.001]
 item={'file':file,'sha256':hashlib.sha256((W/file).read_bytes()).hexdigest(),'frames':[],'metric_note':'Original connected skin edges longer than 1mm; ratios do not measure all visual defects.'}
 for f in [0,18,36,54,72]:
  bpy.context.scene.frame_set(f);dg=bpy.context.evaluated_depsgraph_get();ev=ob.evaluated_get(dg);p=np.empty(n*3,dtype=np.float32);ev.data.vertices.foreach_get('co',p);p=p.reshape(-1,3);ratio=np.linalg.norm(p[es[:,1]]-p[es[:,0]],axis=1)/base
  item['frames'].append({'frame':f,'edge_length_ratio_p01_p50_p99':np.percentile(ratio,[1,50,99]).tolist(),'edges_over_2x':int((ratio>2).sum()),'edges_under_half':int((ratio<.5).sum())})
 report.append(item)
(W/'structural-trial-metrics.json').write_text(json.dumps(report,indent=2));print(json.dumps(report),flush=True)
