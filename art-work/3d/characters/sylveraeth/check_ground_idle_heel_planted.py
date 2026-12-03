"""Verify actual ground idle geometry, two loops, feet, face, and preserved source files."""
import bpy,numpy as np,json,hashlib
from pathlib import Path
W=Path(__file__).resolve().parent
base=W/'druid-fall-body-trial.blend';file=W/'druid-ground-idle-heel-planted-review.blend'
def digest(b):
 v=np.empty(len(b.data.vertices)*3,np.float32);b.data.vertices.foreach_get('co',v);li=np.empty(len(b.data.loops),np.int32);b.data.loops.foreach_get('vertex_index',li);uv=np.empty(len(b.data.uv_layers.active.data)*2,np.float32);b.data.uv_layers.active.data.foreach_get('uv',uv)
 return {'vertices':len(b.data.vertices),'polygons':len(b.data.polygons),'rest_sha256':hashlib.sha256(v.tobytes()).hexdigest(),'topology_sha256':hashlib.sha256(li.tobytes()).hexdigest(),'uv_sha256':hashlib.sha256(uv.tobytes()).hexdigest()}
bpy.ops.wm.open_mainfile(filepath=str(base),load_ui=False);original=digest(bpy.data.objects[bpy.context.scene['body']])
bpy.ops.wm.open_mainfile(filepath=str(file),load_ui=False);s=bpy.context.scene;b=bpy.data.objects[s['body']];r=bpy.data.objects[s['rig']];current=digest(b);rest=np.array([p.co[:] for p in b.data.vertices]);rr=np.linalg.norm((rest-[-.13,-.18,1.51])/[.17,.20,.18],axis=1);face=(rr<.8)&(rest[:,2]>1.44)&(rest[:,1]<-.15);a=rest[face].copy();a-=a.mean(0)
feet={}
for side in ['r','l']:
 idx=b.vertex_groups['foot_'+side].index;feet[side]=np.array([p.index for p in b.data.vertices if any(g.group==idx and g.weight>.9 for g in p.groups)])
rows=[];starts=[];prev=None;footstart={};maxperiod=0
for f in range(181):
 s.frame_set(f);dg=bpy.context.evaluated_depsgraph_get();dg.update();ev=b.evaluated_get(dg);p=np.empty(len(rest)*3,np.float32);ev.data.vertices.foreach_get('co',p);p=p.reshape(-1,3);m=np.array(ev.matrix_world);p=p@m[:3,:3].T+m[:3,3]
 if f<90:starts.append(p.copy())
 else:maxperiod=max(maxperiod,float(np.abs(p-starts[f%90]).max()))
 c=p[face].copy();c-=c.mean(0);u,_,vt=np.linalg.svd(a.T@c);residual=float(np.linalg.norm(a@(u@vt)-c,axis=1).max())
 if f==0:footstart={side:p[ids].copy() for side,ids in feet.items()}
 row={'frame':f,'floor_min_m':float(p[:,2].min()),'face_rigid_residual_m':residual,'feet_floor_m':{side:float(p[ids,2].min()) for side,ids in feet.items()},'feet_drift_m':max(float(np.abs(p[ids]-footstart[side]).max()) for side,ids in feet.items()),'bone_scale_error':max(max(abs(x-1) for x in pb.scale) for pb in r.pose.bones),'bone_length_error_m':max(abs((pb.tail-pb.head).length-pb.bone.length) for pb in r.pose.bones),'max_step_m':float(np.linalg.norm(p-prev,axis=1).max()) if prev is not None else 0}
 assert np.isfinite(p).all();rows.append(row);prev=p.copy()
report={'file':file.name,'sha256':hashlib.sha256(file.read_bytes()).hexdigest(),'base_sha256':hashlib.sha256(base.read_bytes()).hexdigest(),'original_geometry':original,'current_geometry':current,'rest_topology_uv_unchanged':original==current,'face_vertex_count':int(face.sum()),'foot_vertex_counts':{k:len(v) for k,v in feet.items()},'minimum_world_z_m':min(x['floor_min_m'] for x in rows),'max_face_rigid_error_m':max(x['face_rigid_residual_m'] for x in rows),'max_feet_drift_m':max(x['feet_drift_m'] for x in rows),'max_periodic_vertex_error_m':maxperiod,'max_bone_scale_error':max(x['bone_scale_error'] for x in rows),'max_bone_length_error_m':max(x['bone_length_error_m'] for x in rows),'frames_checked':len(rows),'rows':rows,'status':'technical readback; visual and author review separate'}
(W/'ground-idle-heel-planted-verification.json').write_text(json.dumps(report,indent=2));print(json.dumps({k:v for k,v in report.items() if k!='rows'},indent=2),flush=True)
assert original==current and report['max_feet_drift_m']<1e-5 and maxperiod<1e-4 and report['max_bone_scale_error']<1e-6 and report['max_face_rigid_error_m']<1e-4 and report['minimum_world_z_m']>-.001

# Check the actual failure: opposite-limb and pelvis leakage below the thigh.
masks=np.load(W/'ground-idle-anatomy-refit-masks.npz');weight_checks={}
for side in ['r','l']:
 ids=masks[side];ids=ids[rest[ids,2]<.71];allowed={'thigh_'+side,'calf_'+side,'foot_'+side,'Ground ankle corrective'}
 bad=max(sum(g.weight for g in b.data.vertices[int(i)].groups if b.vertex_groups[g.group].name not in allowed) for i in ids)
 weight_checks[side]={'vertices':len(ids),'max_foreign_weight':float(bad)};assert bad<1e-7
report['leg_weight_isolation']=weight_checks
(W/'ground-idle-heel-planted-verification.json').write_text(json.dumps(report,indent=2))
print('LEG_WEIGHTS',weight_checks,flush=True)

# Read actual evaluated support and forefoot roll, not merely intended bone axes.
s.frame_set(0);dg=bpy.context.evaluated_depsgraph_get();dg.update();ev=b.evaluated_get(dg);actual=np.array([a.co[:] for a in ev.data.vertices]);world=np.array(ev.matrix_world);actual=actual@world[:3,:3].T+world[:3,3];build=json.loads((W/'ground-idle-anatomy-refit-build.json').read_text());support={}
for side,top in [('r',.10),('l',.21)]:
 info=build['foot_frames'][side];heel=actual[info['heel_source_vertex']];ball=actual[info['ball_source_vertex']];ids=masks[side];ids=ids[(rest[ids,2]<top)&(rest[ids,2]>top-.08)];patch=actual[ids];patch-=patch.mean(0);_,axes=np.linalg.eigh(patch.T@patch);normal=axes[:,0];support[side]={'heel_z_m':float(heel[2]),'ball_z_m':float(ball[2]),'height_difference_m':float(abs(ball[2]-heel[2])),'forefoot_side_roll_degrees':float(np.degrees(np.arcsin(abs(normal[0]))))}
 assert support[side]['height_difference_m']<.001 and support[side]['forefoot_side_roll_degrees']<1, support[side]
report['actual_foot_support']=support
(W/'ground-idle-heel-planted-verification.json').write_text(json.dumps(report,indent=2));print('FOOT_SUPPORT',support,flush=True)

report["ground_objects"]=[{"name":o.name,"parent":o.parent.name if o.parent else None,"world_z":float(o.matrix_world.translation.z)} for o in s.objects if "ground" in o.name.lower() and o.type=="MESH"]
(W/"ground-idle-heel-planted-verification.json").write_text(json.dumps(report,indent=2))
