import bpy,numpy as np,json
from pathlib import Path
W=Path(__file__).resolve().parent;bpy.ops.wm.open_mainfile(filepath=str(W/'druid-ground-idle-anatomy-refit-fast-review.blend'),load_ui=False);s=bpy.context.scene;s.frame_set(0);b=bpy.data.objects[s['body']];r=bpy.data.objects[s['rig']];ev=b.evaluated_get(bpy.context.evaluated_depsgraph_get());p=np.array([v.co[:] for v in ev.data.vertices]);rest=np.array([v.co[:] for v in b.data.vertices]);m=np.load(W/'ground-idle-anatomy-refit-masks.npz');np.savez(W/'ground-foot-support-before.npz',pose=p,rest=rest,r=m['r'],l=m['l'])
report={}
for side in ['r','l']:
 a=p[m[side]];a=a[a[:,2]<.15];print(side,'bone ankle',list(r.pose.bones['foot_'+side].head),'bounds',a.min(0),a.max(0),flush=True);rows=[]
 for y in np.arange(a[:,1].min(),a[:,1].max(),.02):
  q=a[(a[:,1]>=y)&(a[:,1]<y+.02)]
  if len(q):rows.append({'y':round(float(y),3),'count':len(q),'min_z':round(float(q[:,2].min()),4),'max_z':round(float(q[:,2].max()),4),'min_x':round(float(q[:,0].min()),4),'max_x':round(float(q[:,0].max()),4)})
 report[side]=rows
print(json.dumps(report,indent=2),flush=True);(W/'ground-foot-support-before.json').write_text(json.dumps(report,indent=2))
