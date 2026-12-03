"""Breathing and root-pinned spring hair on the unchanged Sylveraeth sculpt.

Spring predictor/length projection adapted from pixiv three-vrm,
VRMSpringBoneJoint.update. MIT license and exact source snapshot in references/.
The solver drives two broad hair deformation layers, not individual strands.
"""
import bpy,numpy as np,math,json,hashlib,sys
from pathlib import Path
W=Path(__file__).resolve().parent;sys.path.insert(0,str(W))
from secondary_fields import fields
bpy.ops.wm.open_mainfile(filepath=str(W/'druid-hover-review.blend'),load_ui=False)
body=bpy.data.objects['Mesh_0'];mesh=body.data
raw=np.empty(len(mesh.vertices)*3,np.float32);mesh.vertices.foreach_get('co',raw);v=raw.reshape(-1,3)
breath,modes,hair,chest,r=fields(v)
body.shape_key_add(name='Basis - original sculpt')
def add(name,delta):
 k=body.shape_key_add(name=name);k.data.foreach_set('co',(v+delta).astype(np.float32).ravel());k.slider_min=-2;k.slider_max=2;return k
bk=add('Breath - ribs and shoulder lift',breath)
keys=[add(f'Hair {layer} - {axis}',m) for (layer,axis),m in zip([(l,a) for l in ['body','tips'] for a in 'XYZ'],modes)]
direction=np.array([.72,.65,.24]);direction/=np.linalg.norm(direction);length=.42
tracks=[];simulation=[]
for layer,(stiffness,drag) in enumerate([(1.2,.30),(.48,.18)]):
 current=direction*length;previous=current.copy();samples=[];max_length_error=0
 # Warm up 24 identical cycles; the resulting orbit is periodic.
 for step in range(90*25+1):
  t=2*math.pi*(step%90)/90
  wind=np.array([.07*math.sin(t+.4),.14*math.sin(t),.12*math.cos(t+.2)+.025*math.sin(2*t)])
  nxt=current+(current-previous)*(1-drag)+direction*stiffness/30+wind/30
  nxt=nxt/np.linalg.norm(nxt)*length
  max_length_error=max(max_length_error,abs(np.linalg.norm(nxt)-length))
  previous,current=current,nxt
  if step>=90*24:
   # Rotation vector taking the original tail toward its simulated direction.
   q=np.cross(direction,current/length);sn=np.linalg.norm(q)
   samples.append(q/max(sn,1e-12)*math.atan2(sn,np.dot(direction,current/length)))
 samples=np.array(samples)
 seam=float(np.max(np.abs(samples[0]-samples[-1])))
 samples[-1]=samples[0]
 # Keep conservative maximum rotation, while retaining the solver's lag.
 samples*=.035/np.max(np.linalg.norm(samples,axis=1))
 tracks.append(samples/.06)
 simulation.append({'layer':layer,'stiffness':stiffness,'dragForce':drag,'length_m':length,'fixed_length_error_m':max_length_error,'warmup_seam_rad':seam,'max_angle_rad':float(np.max(np.linalg.norm(samples,axis=1)))})
for f in range(91):
 bk.value=.5-.5*math.cos(2*math.pi*f/90);bk.keyframe_insert(data_path='value',frame=f)
 for j,k in enumerate(keys):k.value=float(tracks[j//3][f,j%3]);k.keyframe_insert(data_path='value',frame=f)
act=mesh.shape_keys.animation_data.action;act.name='Druid - breathing and spring hair loop';act.use_fake_user=True
for layer in act.layers:
 for strip in layer.strips:
  for bag in strip.channelbags:
   for curve in bag.fcurves:
    for k in curve.keyframe_points:k.interpolation='LINEAR'
    curve.modifiers.new('CYCLES')
# Store authoring masks as point attributes, without adding a million group calls.
for name,data in [('Hair root pin falloff',hair),('Breathing rib mask',chest)]:
 a=mesh.attributes.new(name,'FLOAT','POINT');a.data.foreach_set('value',data.astype(np.float32))
max_hair=0.;max_edge=0.;max_face=0.;edges=np.empty(len(mesh.edges)*2,np.int32);mesh.edges.foreach_get('vertices',edges);edges=edges.reshape(-1,2)
active=(hair[edges[:,0]]>0)|(hair[edges[:,1]]>0);e=edges[active];base_lengths=np.linalg.norm(v[e[:,0]]-v[e[:,1]],axis=1);edge_max=[]
for f in range(91):
 hd=sum(m*tracks[j//3][f,j%3] for j,m in enumerate(modes));max_hair=max(max_hair,float(np.linalg.norm(hd,axis=1).max()));max_face=max(max_face,float(np.linalg.norm(hd[r<=1.25],axis=1).max()))
 d=v+hd;change=np.abs(np.linalg.norm(d[e[:,0]]-d[e[:,1]],axis=1)-base_lengths);max_edge=max(max_edge,float(change.max()));edge_max.append(float(change.max()))
print('DISPLACEMENTS',max_face,max_hair,flush=True)
assert max_face==0 and max_hair<.045
assert np.max(np.abs(breath[v[:,2]<.94]))==0
for s in bpy.data.scenes:
 s['status']='Breathing + spring hair; original pose retained; pending author visual review';s.frame_set(0)
 s['hair_method']='pixiv three-vrm Verlet predictor + fixed tail length; baked broad hair shape keys; scalp pinned'
bpy.context.window.scene=bpy.data.scenes['02 Druid - Hover idle and move']
bpy.ops.wm.save_as_mainfile(filepath=str(W/'druid-breath-hair-review.blend'),compress=True)
report={'file':'druid-breath-hair-review.blend','sha256':hashlib.sha256((W/'druid-breath-hair-review.blend').read_bytes()).hexdigest(),'basis_sha256':hashlib.sha256(raw.tobytes()).hexdigest(),'vertices':len(v),'period_frames':90,'fps':30,'simulation':simulation,'max_hair_displacement_m':max_hair,'pinned_scalp_hair_displacement_m':max_face,'max_hair_edge_length_change_m':max_edge,'max_breath_displacement_m':float(np.linalg.norm(breath,axis=1).max()),'leg_motion_from_secondary':0,'shape_keys':[k.name for k in mesh.shape_keys.key_blocks],'author_approval':'pending','limitations':'Broad sculpted hair motion, not strand simulation; no cloth simulation'}
(W/'secondary-validation.json').write_text(json.dumps(report,indent=2));print('SECONDARY SAVED',json.dumps(report),flush=True)
