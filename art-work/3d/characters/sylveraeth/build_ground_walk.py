"""Selected CC0 Walk_Loop on the corrected ground rest; preserve bone lengths."""
import bpy,numpy as np,math,json,hashlib
from pathlib import Path
from mathutils import Matrix,Vector,Quaternion
W=Path(__file__).resolve().parent;BASE=W/'druid-ground-motion-base.blend'
bpy.ops.wm.open_mainfile(filepath=str(BASE),load_ui=False);s=bpy.context.scene;s.name='Druid - Ground walk';body=bpy.data.objects[s['body']];rig=bpy.data.objects[s['rig']];src=bpy.data.objects['Quaternius casting source - reference only'];root=body.parent.parent
src.hide_set(False);src.animation_data_create()
for t in list(src.animation_data.nla_tracks):src.animation_data.nla_tracks.remove(t)
a=bpy.data.actions['Walk_Loop'];src.animation_data.action=a;src.animation_data.action_slot=a.slots[0];seq=[]
for f in range(41):s.frame_set(f);seq.append({p.name:p.matrix.copy() for p in src.pose.bones})
src.hide_set(True);src.hide_render=True
rest={b.name:b.matrix_local.copy() for b in rig.data.bones};sr={b.name:b.matrix_local.copy() for b in src.data.bones};order=[]
def visit(b):
 order.append(b.name)
 for c in b.children:visit(c)
visit(rig.data.bones['root']);rig.animation_data_clear();rig.animation_data_create();act=bpy.data.actions.new('Druid Ground walk - Quaternius Walk_Loop');act.use_fake_user=True;rig.animation_data.action=act
hips=np.array([p['pelvis'].translation[:] for p in seq[:40]]);mean=Vector(hips.mean(0));ratio=(rest['pelvis'].translation.z-rest['foot_r'].translation.z)/(sr['pelvis'].translation.z-sr['foot_r'].translation.z)
meanq={}
for n in seq[0]:
 ref=seq[0][n].to_quaternion();qs=[]
 for row in seq[:40]:q=row[n].to_quaternion();q.make_compatible(ref);qs.append(q[:])
 meanq[n]=Quaternion(np.mean(qs,axis=0)).normalized()
v=np.empty(len(body.data.vertices)*3,np.float32);body.data.vertices.foreach_get('co',v);v=v.reshape(-1,3)
footids={}
for side in ['l','r']:
 gi=body.vertex_groups['foot_'+side].index;footids[side]=np.array([p.index for p in body.data.vertices if any(g.group==gi and g.weight>.7 for g in p.groups)])
assert all(len(x)>20 for x in footids.values())
previous={};rows=[];root.animation_data_clear()
ankle_refs={side:np.array([row['foot_'+side].translation[:] for row in seq[:40]]) for side in ['l','r']}
for f in range(41):
 s.frame_set(f);source=seq[f%40];world={};leg_world={}
 for n in order:
  b=rig.data.bones[n];p=rig.pose.bones[n];p.rotation_mode='QUATERNION'
  if n=='root':world[n]=rest[n];p.matrix_basis.identity()
  else:
   pn=b.parent.name;h=world[pn]@rest[pn].inverted()@b.head_local
   if n=='pelvis':q=source[n].to_quaternion()@meanq[n].inverted()@rest[n].to_quaternion();h=b.head_local+(source[n].translation-mean)*ratio
   elif n.startswith(('thigh_','calf_','foot_')):
    side=n[-1]
    if n.startswith('thigh_'):
     hip=h.copy();coords=ankle_refs[side];origin=Vector(coords.mean(0));origin.z=float(coords[:,2].min())
     ankle=rest['foot_'+side].translation+(source['foot_'+side].translation-origin)*ratio
     axis=ankle-hip;length=axis.length;L1=rig.data.bones['thigh_'+side].length;L2=rig.data.bones['calf_'+side].length
     if length>(L1+L2)*.995:axis.normalize();ankle=hip+axis*((L1+L2)*.995);length=(ankle-hip).length
     axis=(ankle-hip).normalized();pole=Vector((0,-1,0));bend=(pole-axis*pole.dot(axis)).normalized();along=(L1*L1-L2*L2+length*length)/(2*length);height=math.sqrt(max(0,L1*L1-along*along));knee=hip+axis*along+bend*height
     for bn,bh,bt in [('thigh_'+side,hip,knee),('calf_'+side,knee,ankle)]:
      rq=rest[bn].to_quaternion();rq=(rq@Vector((0,1,0))).rotation_difference((bt-bh).normalized())@rq;leg_world[bn]=(bh,rq)
     footq=source['foot_'+side].to_quaternion()@sr['foot_'+side].to_quaternion().inverted()@rest['foot_'+side].to_quaternion();leg_world['foot_'+side]=(ankle,footq)
    h,q=leg_world[n]
   elif n in source:
    sp=src.data.bones[n].parent.name;l0=meanq[sp].inverted()@meanq[n];lf=source[sp].to_quaternion().inverted()@source[n].to_quaternion();dq=meanq[sp]@(lf@l0.inverted())@meanq[sp].inverted()
    q=world[pn].to_quaternion()@rest[pn].to_quaternion().inverted()@dq@rest[n].to_quaternion()
   else:q=world[pn].to_quaternion()@rest[pn].to_quaternion().inverted()@rest[n].to_quaternion()
   world[n]=Matrix.Translation(h)@q.to_matrix().to_4x4();p.matrix_basis=b.convert_local_to_pose(world[n],b.matrix_local,invert=True,parent_matrix=world[pn],parent_matrix_local=rest[pn])
  p.scale=(1,1,1)
  if n!='pelvis':p.location=(0,0,0)
  if n in previous:p.rotation_quaternion.make_compatible(previous[n])
  previous[n]=p.rotation_quaternion.copy()
  for prop in ['location','rotation_quaternion']:p.keyframe_insert(data_path=prop,frame=f)
 root.location.z=0;bpy.context.view_layer.update();dg=bpy.context.evaluated_depsgraph_get();ev=body.evaluated_get(dg);a=np.empty(len(v)*3,np.float32);ev.data.vertices.foreach_get('co',a);a=a.reshape(-1,3);M=np.array(ev.matrix_world);a=a@M[:3,:3].T+M[:3,3]
 low=min(float(a[ids,2].min()) for ids in footids.values());root.location.z=.003-low;root.keyframe_insert(data_path='location',frame=f)
 rows.append({'frame':f,'root_z':root.location.z,'feet_min_before_placement':{side:float(a[ids,2].min()) for side,ids in footids.items()}})
for a in [act,root.animation_data.action]:
 for l in a.layers:
  for st in l.strips:
   for bag in st.channelbags:
    for c in bag.fcurves:
     for k in c.keyframe_points:k.interpolation='LINEAR'
     c.modifiers.new('CYCLES')
root.animation_data.action.name='Druid Ground walk - foot contact placement'
s.frame_start=0;s.frame_end=359;s.render.fps=30;s.sync_mode='FRAME_DROP';s['review_frames']=[0,5,10,15,20,25,30,35,39];s['review_continuous_range']=[0,39];s['review_center']=(-.1,-.1,.85);s['review_scale']=2.6;s['status']='Walking draft pending anatomical review';s.frame_set(0)
out=W/'druid-ground-walk-trial.blend';bpy.ops.wm.save_as_mainfile(filepath=str(out),compress=True)
(W/'ground-walk-build.json').write_text(json.dumps({'file':out.name,'sha256':hashlib.sha256(out.read_bytes()).hexdigest(),'base_sha256':hashlib.sha256(BASE.read_bytes()).hexdigest(),'source':'Quaternius UAL1 Walk_Loop, CC0','walk_period':40,'secondary_period':90,'combined_period':360,'leg_length_ratio':ratio,'rows':rows,'status':'unreviewed trial'},indent=2))
