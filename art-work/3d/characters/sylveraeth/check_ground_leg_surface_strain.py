import bpy,numpy as np,json
from pathlib import Path
w=Path('/Users/a488/Documents/ChatGPT/16days/art-work/3d/characters/sylveraeth')
for kind in ['stance-fixed','anatomy-refit']:
 p=w/f'druid-ground-idle-{kind}-review.blend'
 if not p.exists():continue
 bpy.ops.wm.open_mainfile(filepath=str(p));s=bpy.context.scene;s.frame_set(0);b=bpy.data.objects[s['body']];v=np.array([v.co[:] for v in b.data.vertices]);ev=b.evaluated_get(bpy.context.evaluated_depsgraph_get());a=np.array([v.co[:] for v in ev.data.vertices]);m=np.load(w/f'ground-idle-{kind}-masks.npz');edges=np.array([e.vertices[:] for e in b.data.edges]);rs=[]
 for side in ['r','l']:
  ids=set(m[side]);ee=np.array([e for e in edges if e[0] in ids and e[1] in ids]);l0=np.linalg.norm(v[ee[:,1]]-v[ee[:,0]],axis=1);l1=np.linalg.norm(a[ee[:,1]]-a[ee[:,0]],axis=1);rat=l1/np.maximum(l0,1e-9);z=v[ee].mean(1)[:,2];
  for name,lo,hi in [('knee',.48 if side=='r' else .53,.68 if side=='r' else .73),('ankle',.15 if side=='r' else .25,.32 if side=='r' else .42)]:
   mm=(z>lo)&(z<hi)&(l0>.001);print(kind,side,name,'percentiles',np.round(np.percentile(rat[mm],[0,1,5,50,95,99,100]),3).tolist())
