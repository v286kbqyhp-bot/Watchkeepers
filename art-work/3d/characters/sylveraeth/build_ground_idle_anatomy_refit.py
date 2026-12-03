"""Grounded derivative of the anatomically fitted fall rig; approved files read only."""
import bpy,numpy as np,json,hashlib,math
from pathlib import Path
from mathutils import Matrix,Vector,Quaternion
W=Path(__file__).resolve().parent;BASE=W/'druid-fall-body-trial.blend';base_sha=hashlib.sha256(BASE.read_bytes()).hexdigest()
bpy.ops.wm.open_mainfile(filepath=str(BASE),load_ui=False);s=bpy.context.scene;body=bpy.data.objects[s['body']];rig=bpy.data.objects[s['rig']];bob=body.parent;root=bob.parent
s.name='Druid - Ground standing idle';s.use_fake_user=True
for o in [rig,bob,root]:o.animation_data_clear();o.location=(0,0,0)
body.location=(0,0,0);body.data.shape_keys.animation_data_clear()
for k in body.data.shape_keys.key_blocks:k.value=0
for p in rig.pose.bones:p.matrix_basis.identity()
s.frame_set(0);bpy.context.view_layer.update()
# The fall rig's former foot pivot lay inside the forefoot. Put it at the
# actual ankle above the heel before flattening the entire foot.
bpy.ops.object.select_all(action='DESELECT');rig.hide_set(False);rig.select_set(True);bpy.context.view_layer.objects.active=rig;bpy.ops.object.mode_set(mode='EDIT')
rig.data.edit_bones['thigh_l'].head=(-.055,-.26,.94)
# Refit knee pivots to the sculpt's actual knee, not lower-calf positions.
for side,knee in [('r',(-.17,-.24,.59)),('l',(-.10,-.33,.63))]:
 rig.data.edit_bones['thigh_'+side].tail=knee;rig.data.edit_bones['calf_'+side].head=knee
for side,ankle,toe in [('r',(-.105,-.065,.215),(-.085,-.022,.012)),('l',(0,-.10,.32),(.018,-.027,.12))]:
 rig.data.edit_bones['calf_'+side].tail=ankle;rig.data.edit_bones['foot_'+side].head=ankle;rig.data.edit_bones['foot_'+side].tail=toe
bpy.ops.object.mode_set(mode='OBJECT');bpy.context.view_layer.update()
rest={p.name:p.matrix.copy() for p in rig.pose.bones};rig.pose.bones['pelvis'].matrix=Matrix.Translation((0,0,-.095))@rest['pelvis'];bpy.context.view_layer.update()
def solve_leg(side,target):
 u=rig.pose.bones['thigh_'+side];l=rig.pose.bones['calf_'+side];foot=rig.pose.bones['foot_'+side];hip=rest[u.name].translation+Vector((0,0,-.095));hip.z-=.03 if side=='l' else 0;hip.z+=.012 if side=='r' else .002;oldknee=rest[l.name].translation+Vector((0,0,-.095));axis=target-hip;dist=axis.length;axis.normalize();L1=u.bone.length;L2=l.bone.length
 assert dist<L1+L2-.001,(side,dist,L1+L2)
 # Knee pole follows the anatomical forward direction, not the mirrored bend.
 pole=Vector((0,-1,0));bend=pole-axis*pole.dot(axis);bend.normalize();a=(L1*L1-L2*L2+dist*dist)/(2*dist);h=math.sqrt(max(0,L1*L1-a*a));knee=hip+axis*a+bend*h
 for p,head,tail in [(u,hip,knee),(l,knee,target)]:
  q=rest[p.name].to_quaternion();q=(q@Vector((0,1,0))).rotation_difference((tail-head).normalized())@q;p.matrix=Matrix.Translation(head)@q.to_matrix().to_4x4();bpy.context.view_layer.update()
 q=foot_rotations[side]@rest[foot.name].to_quaternion();foot.matrix=Matrix.Translation(target)@q.to_matrix().to_4x4();bpy.context.view_layer.update()
def points():
 dg=bpy.context.evaluated_depsgraph_get();dg.update();o=body.evaluated_get(dg);v=np.empty(len(o.data.vertices)*3,np.float32);o.data.vertices.foreach_get('co',v);return v.reshape(-1,3)
v=np.empty(len(body.data.vertices)*3,np.float32);body.data.vertices.foreach_get('co',v);v=v.reshape(-1,3);geometry_sha=hashlib.sha256(v.tobytes()).hexdigest()
# Rebind feet as rigid anatomical volumes below the ankle, with a short
# calf transition. The fall weighting blended across the whole extended foot,
# which curls it into a crescent when the ankle rotates into standing.
foot_weight_changes={}
def sm(a,b,x):
 t=np.clip((x-a)/(b-a),0,1);return t*t*(3-2*t)
# The sculpt has disconnected surface patches. Assign lower-leg patches to
# their actual limb to prevent the nearby opposite foot pulling them sideways.
ids=set(np.flatnonzero(v[:,2]<.42));adj={i:[] for i in ids}
for edge in body.data.edges:
 i,j=edge.vertices
 if i in ids and j in ids:adj[i].append(j);adj[j].append(i)
components=[]
while ids:
 i=ids.pop();todo=[i];comp=[]
 while todo:
  j=todo.pop();comp.append(j)
  for k in adj[j]:
   if k in ids:ids.remove(k);todo.append(k)
 center=v[comp].mean(0)
 if -.20<center[0]<.07 and center[1]<.03:components.append((comp,'r' if center[0]<-.08 else 'l'))
for side in ['r','l']:
 foot=rig.data.bones['foot_'+side];ankle=np.array(foot.head_local);direction=np.array(foot.tail_local)-ankle;direction/=np.linalg.norm(direction);along=(v-ankle)@direction;t=sm(-.065,-.005,along);selected=[i for comp,which in components if which==side for i in comp];alpha=1-sm(.35,.42,v[:,2])
 for i in selected:
  vertex=body.data.vertices[int(i)];old={body.vertex_groups[g.group].name:g.weight for g in vertex.groups};mix={n:val*(1-alpha[i]) for n,val in old.items()};mix['calf_'+side]=mix.get('calf_'+side,0)+alpha[i]*(1-t[i]);mix['foot_'+side]=mix.get('foot_'+side,0)+alpha[i]*t[i]
  for g in body.vertex_groups:g.remove([int(i)])
  for n,val in mix.items():
   if val>1e-8:body.vertex_groups[n].add([int(i)],float(val),'REPLACE')
 foot_weight_changes[side]=len(selected)
# Recover actual limb membership across duplicated UV seam vertices without
# welding or otherwise editing the mesh. Below the crotch, each leg is distinct.
parents=np.arange(len(v));cut=.94

def component_root(i):
 while parents[i]!=i:parents[i]=parents[parents[i]];i=parents[i]
 return i

def union(a,b):
 a=component_root(a);b=component_root(b)
 if a!=b:parents[b]=a
for edge in body.data.edges:
 a,b=edge.vertices
 if v[a,2]<cut and v[b,2]<cut:union(a,b)
_,duplicate_ids=np.unique(np.round(v/1e-5).astype(np.int64),axis=0,return_inverse=True);seen={}
for i,k in enumerate(duplicate_ids):
 if v[i,2]>=cut:continue
 if k in seen:union(i,seen[k])
 else:seen[k]=i
surface_components={}
for i in np.flatnonzero(v[:,2]<cut):surface_components.setdefault(component_root(i),[]).append(int(i))
leg_weight_changes={};leg_masks={}
known=np.load(W/'ground-idle-stance-fixed-masks.npz')
centers=[]
for side in ['r','l']:
 b=rig.data.bones['thigh_'+side];a=np.array(b.head_local);d=np.array(b.tail_local)-a;t=np.clip((v-a)@d/np.dot(d,d),0,1);centers.append(np.linalg.norm(v-(a+t[:,None]*d),axis=1))
label=np.argmin(np.stack(centers,axis=1),axis=1)
for si,side in enumerate(['r','l']):label[known[side]]=si

for side in ['r','l']:
 foot=rig.data.bones['foot_'+side];ankle=np.array(foot.head_local);toe=np.array(foot.tail_local)
 # Select the continuous skin component containing this foot's tip.
 nearest=min((i for i in range(len(v)) if v[i,2]<cut),key=lambda i:float(np.linalg.norm(v[i]-toe)))
 selected=np.array(surface_components[component_root(nearest)]);selected=selected[label[selected]==(['r','l'].index(side))];leg_masks[side]=selected
 assert 1000<len(selected)<10000,(side,len(selected))
 knee=rig.data.bones['calf_'+side].head_local.z
 thigh=sm(knee-.075,knee+.075,v[:,2])
 direction=toe-ankle;direction/=np.linalg.norm(direction)
 ft=sm(-.07,.035,(v-ankle)@direction)
 alpha=1-sm(.84,.94,v[:,2])
 for i in selected:
  old={body.vertex_groups[g.group].name:g.weight for g in body.data.vertices[int(i)].groups}
  # Smoothly rejoin the unchanged upper-thigh/hip binding at the crop boundary.
  mix={n:val*(1-alpha[i]) for n,val in old.items()}
  for n,val in [('thigh_'+side,thigh[i]),('calf_'+side,(1-thigh[i])*(1-ft[i])),('foot_'+side,(1-thigh[i])*ft[i])]:mix[n]=mix.get(n,0)+alpha[i]*val
  for g in body.vertex_groups:g.remove([int(i)])
  total=sum(mix.values())
  for n,val in mix.items():
   if val>1e-8:body.vertex_groups[n].add([int(i)],float(val/total),'REPLACE')
 leg_weight_changes[side]=len(selected)
np.savez(W/'ground-idle-anatomy-refit-masks.npz',**leg_masks)
footids={}
for side in ['r','l']:
 idx=body.vertex_groups['foot_'+side].index;footids[side]=np.array([p.index for p in body.data.vertices if any(g.group==idx and g.weight>.6 for g in p.groups)])
# Calibrate the complete anatomical foot frame, including roll. A direction
# alone leaves the source sculpt's axial twist in place (especially right foot).
foot_rotations={};foot_frame_report={}
for side,top in [('r',.10),('l',.21)]:
 ids=leg_masks[side];patch=v[ids];patch=patch[(patch[:,2]<top)&(patch[:,2]>top-.08)]
 centered=patch-patch.mean(0);values,axes=np.linalg.eigh(centered.T@centered)
 dorsal=axes[:,0]
 if dorsal[1]>0:dorsal=-dorsal
 ankle=np.array(rig.data.bones['foot_'+side].head_local);toe=np.array(rig.data.bones['foot_'+side].tail_local)
 forward=toe-ankle;forward-=dorsal*np.dot(forward,dorsal);forward/=np.linalg.norm(forward)
 width=np.cross(forward,dorsal);width/=np.linalg.norm(width)
 # Both feet point forward; sole width is horizontal, dorsal normal up.
 source=np.stack([width,forward,dorsal],axis=1)
 target=np.stack([np.array([-1.,0,0]),np.array([0,-1.,0]),np.array([0,0,1.])],axis=1)
 R=target@source.T
 # Level actual heel and ball-of-foot support, rather than the bone axis.
 local=(v[ids]-ankle)@R.T;along=-local[:,1]
 heelids=np.flatnonzero((along>.02)&(along<.09));ballids=np.flatnonzero((along>.125)&(along<.18))
 heel=local[heelids[np.argmin(local[heelids,2])]];ball=local[ballids[np.argmin(local[ballids,2])]]
 pitch=math.atan2(float(ball[2]-heel[2]),float(heel[1]-ball[1]))
 R=np.array(Matrix.Rotation(pitch,3,'X'))@R
 foot_rotations[side]=Matrix(R.tolist()).to_quaternion()
 foot_frame_report[side]={'dorsal_normal':dorsal.tolist(),'forward_axis':forward.tolist(),'rotation':R.tolist(),'forefoot_vertices':len(patch),'sole_pitch_degrees':math.degrees(pitch),'heel_source_vertex':int(ids[heelids[np.argmin(local[heelids,2])]]),'ball_source_vertex':int(ids[ballids[np.argmin(local[ballids,2])]])}

targets={'r':Vector((-.205,-.29,.10)),'l':Vector((-.035,-.27,.105))}
for side in targets:solve_leg(side,targets[side])
for iteration in range(3):
 p=points()
 for side in targets:
  low=float(p[footids[side],2].min());targets[side].z+=.002-low;solve_leg(side,targets[side])
# Pose-space volume correction only at ankle transitions; retain source detail.
ankle_group=body.vertex_groups.new(name='Ground ankle corrective')
for side in ['r','l']:
 z=rig.data.bones['foot_'+side].head_local.z
 strength=sm(z-.085,z-.025,v[:,2])*(1-sm(z+.08,z+.15,v[:,2]))
 for i in leg_masks[side]:
  if strength[i]>1e-5:ankle_group.add([int(i)],float(strength[i]),'REPLACE')
cs=body.modifiers.new('Ground ankle volume correction','CORRECTIVE_SMOOTH');cs.factor=.5;cs.iterations=8;cs.smooth_type='LENGTH_WEIGHTED';cs.use_pin_boundary=True;cs.rest_source='ORCO';cs.vertex_group=ankle_group.name
# Keep existing approved secondary motion with no global hover translation.
keys=body.data.shape_keys;keys.animation_data_create();keys.animation_data.action=bpy.data.actions['Druid - breathing and spring hair loop'];keys.animation_data.action_slot=keys.animation_data.action.slots[0]
rig.animation_data_create();act=bpy.data.actions.new('Druid Ground - planted standing pose');rig.animation_data.action=act;act.use_fake_user=True
for pb in rig.pose.bones:
 pb.rotation_mode='QUATERNION';pb.scale=(1,1,1)
 for prop in ['location','rotation_quaternion']:pb.keyframe_insert(data_path=prop,frame=0)
# Existing cape mask from the fitted fall rig, used only to lift any hem penetration.
# Small derivative shape offset; original Basis, face and foot geometry stay intact.
s.frame_set(0);p=points();mask=np.load(W/'fall-region-masks.npz')['cape'];ids=np.flatnonzero((p[:,2]<.003)&(mask>.1));correction=np.zeros_like(v)
if len(ids):
 key=body.shape_key_add(name='Ground standing - hem clearance');key.value=1
 for iteration in range(5):
  p=points();bad=ids[p[ids,2]<.0025]
  if not len(bad):break
  correction[bad,2]+=.003-p[bad,2];key.data.foreach_set('co',(v+correction).ravel());body.data.update()
s.frame_start=0;s.frame_end=89;s.render.fps=30;s.sync_mode='FRAME_DROP';s.timeline_markers.clear();s.timeline_markers.new('Grounded breathing / hair loop',frame=0)
s['status']='Ground standing draft pending anatomy and author review';s['grounded']=True;s['body']=body.name;s['rig']=rig.name
s.camera.location=(3.6,-7,2.5);s.camera.rotation_euler=(Vector((-.1,-.1,.9))-s.camera.location).to_track_quat('-Z','Y').to_euler();s.camera.data.ortho_scale=2.6
for screen in bpy.data.screens:
 for area in screen.areas:
  if area.type=='VIEW_3D':
   sp=area.spaces.active;sp.shading.type='SOLID';sp.shading.light='STUDIO';sp.shading.color_type='TEXTURE';sp.shading.show_shadows=False;sp.shading.show_cavity=False;sp.overlay.show_overlays=False;sp.region_3d.view_perspective='CAMERA';sp.region_3d.view_camera_zoom=15
s.frame_set(0);file=W/'druid-ground-idle-anatomy-refit-review.blend';bpy.ops.wm.save_as_mainfile(filepath=str(file),compress=True)
report={'file':file.name,'sha256':hashlib.sha256(file.read_bytes()).hexdigest(),'base':BASE.name,'base_sha256':base_sha,'raw_geometry_sha256':geometry_sha,'pose_action':act.name,'secondary_action':keys.animation_data.action.name,'range':[0,89],'fps':30,'foot_frames':foot_frame_report,'foot_targets':{k:list(v) for k,v in targets.items()},'foot_weight_changes':foot_weight_changes,'leg_weight_changes':leg_weight_changes,'foot_vertex_counts':{k:len(v) for k,v in footids.items()},'hem_corrected_vertices':int(np.count_nonzero(np.linalg.norm(correction,axis=1))),'max_hem_corrective_m':float(np.linalg.norm(correction,axis=1).max()),'status':'draft pending visual check'};(W/'ground-idle-anatomy-refit-build.json').write_text(json.dumps(report,indent=2));print(json.dumps(report),flush=True)
