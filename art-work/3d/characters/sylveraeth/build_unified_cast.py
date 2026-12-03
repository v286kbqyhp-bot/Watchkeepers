"""Author-approved common casting gesture. Preserve approved hover/hair and original geometry."""
import bpy,numpy as np,math,json,hashlib
from pathlib import Path
from mathutils import Matrix,Vector,Quaternion
W=Path(__file__).resolve().parent;R=W.parents[3];bpy.ops.wm.open_mainfile(filepath=str(W/'druid-breath-hair-review.blend'),load_ui=False);s=bpy.data.scenes['01 Druid - Hover idle'];bpy.context.window.scene=s;s.name='Druid - Shared cast';s.frame_set(0);body=bpy.data.objects['Mesh_0'];bob=body.parent
# Keep the approved idle/move project intact; this is an independent authoring file.
for sc in list(bpy.data.scenes):
 if sc!=s:bpy.data.scenes.remove(sc)
with bpy.data.libraries.load(str(W.parent/'rafa-durand-goblin/goblin-defeat-review.blend'),link=False) as (a,b):b.objects=['rafa-durand-goblin source rig']
src=b.objects[0];s.collection.objects.link(src);src.name='Quaternius casting source - reference only';src.hide_set(False);src.animation_data_create()
for t in list(src.animation_data.nla_tracks):src.animation_data.nla_tracks.remove(t)
cache={}
for name in ['Idle_Loop','Spell_Simple_Enter','Spell_Simple_Idle_Loop','Spell_Simple_Shoot','Spell_Simple_Exit']:
 a=bpy.data.actions[name];src.animation_data.action=a;src.animation_data.action_slot=a.slots[0];seq=[]
 for f in range(round(a.frame_range[1])+1):
  s.frame_set(f);bpy.context.view_layer.update();seq.append({n:src.pose.bones[n.replace('_r','_l')].matrix.copy() for n in ['upperarm_r','lowerarm_r','hand_r']})
 cache[name]=seq
src.hide_render=True;src.hide_set(True)
arm=bpy.data.armatures.new('Druid casting arm - fitted to original sculpture');rig=bpy.data.objects.new('Druid shared casting rig',arm);s.collection.objects.link(rig);rig.parent=bob;rig.matrix_parent_inverse=Matrix.Identity(4);rig.matrix_basis=Matrix.Identity(4)
bpy.ops.object.select_all(action='DESELECT');rig.select_set(True);bpy.context.view_layer.objects.active=rig;bpy.ops.object.mode_set(mode='EDIT')
pts={'root':((-.12,-.06,.92),(-.12,-.06,1.15)), 'upperarm_r':((-.278,-.214,1.267),(-.305,-.267,1.105)), 'lowerarm_r':((-.305,-.267,1.105),(-.365,-.36,1.04)), 'hand_r':((-.365,-.36,1.04),(-.438,-.451,.94))}
for n,(h,t) in pts.items():b=arm.edit_bones.new(n);b.head=h;b.tail=t
for n,p in [('upperarm_r','root'),('lowerarm_r','upperarm_r'),('hand_r','lowerarm_r')]:arm.edit_bones[n].parent=arm.edit_bones[p]
bpy.ops.object.mode_set(mode='OBJECT')
v=np.empty(len(body.data.vertices)*3,np.float32);body.data.vertices.foreach_get('co',v);v=v.reshape(-1,3);rawhash=hashlib.sha256(v.tobytes()).hexdigest()
def smooth(a,b,x):t=np.clip((x-a)/(b-a),0,1);return t*t*(3-2*t)
def segment(a,b):
 a=np.array(a);d=np.array(b)-a;t=np.clip((v-a)@d/(d@d),0,1);nearest=a+t[:,None]*d;return np.linalg.norm(v-nearest,axis=1),t,nearest
D=[];T=[];N=[]
for n in ['upperarm_r','lowerarm_r','hand_r']:
 d,t,near=segment(*pts[n]);D.append(d);T.append(t);N.append(near)
d=np.min(D,axis=0);j=np.argmin(D,axis=0);nearest=np.stack(N)[j,np.arange(len(v))]
# A bounded anatomical volume excludes the adjacent cape; shoulders blend into the fixed torso.
mask=1-smooth(.047,.085,d);mask*=1-smooth(nearest[:,1]+.025,nearest[:,1]+.065,v[:,1]);mask*=smooth(.83,.92,v[:,2])*(1-smooth(1.23,1.29,v[:,2]));mask*=1-smooth(-.275,-.235,v[:,0])
mask=np.maximum(mask,(1-smooth(-.345,-.30,v[:,1]))*(1-smooth(-.28,-.25,v[:,0]))*smooth(.89,.91,v[:,2])*(1-smooth(1.06,1.10,v[:,2])));elbow=smooth(1.08,1.16,v[:,2]);wrist=1-smooth(-.39,-.335,v[:,1]);upper=mask*elbow;hand=mask*(1-elbow)*wrist;lower=mask-upper-hand
weights=np.stack([1-mask,upper,lower,hand]);names=['root','upperarm_r','lowerarm_r','hand_r']
# Quantized groups preserve equal weights across duplicated texture-seam vertices.
for name,ws in zip(names,weights):
 group=body.vertex_groups.new(name=name);q=np.rint(np.clip(ws,0,1)*1024).astype(np.int32)
 for value in np.unique(q):
  if value:group.add(np.flatnonzero(q==value).tolist(),int(value)/1024,'REPLACE')
mod=body.modifiers.new('Shared casting arm - original mesh only','ARMATURE');mod.object=rig;mod.use_deform_preserve_volume=True
rest={b.name:b.matrix_local.copy() for b in arm.bones};reference=cache['Spell_Simple_Enter'][0];timeline=[]
for f in range(181):
 if f<15 or f>=140:phase='idle';pose=reference;strength=0.
 elif f<=31:phase='reach';pose=cache['Spell_Simple_Enter'][f-15];strength=float(smooth(15,31,f))
 elif f<=94:phase='hold';pose=cache['Spell_Simple_Idle_Loop'][f-32];strength=1.
 elif f<=110:phase='release';pose=cache['Spell_Simple_Shoot'][f-95];strength=1.
 else:phase='recover';pose=cache['Spell_Simple_Exit'][min(13,f-111)];strength=1-float(smooth(119,140,f))
 timeline.append((phase,pose,strength))
rig.animation_data_create();action=bpy.data.actions.new('Druid common cast - reach hold release return');rig.animation_data.action=action;action.use_fake_user=True;prev={};records=[]
for f,(phase,pose,strength) in enumerate(timeline):
 s.frame_set(f);world={};rig.pose.bones['root'].matrix_basis.identity();world['root']=rest['root']
 for n in ['upperarm_r','lowerarm_r','hand_r']:
  b=arm.bones[n];pb=rig.pose.bones[n];base=rest[n].to_quaternion();sourceq=pose[n].to_quaternion();sourceq=cache['Spell_Simple_Enter'][-1][n].to_quaternion().slerp(sourceq,float(smooth(31,35,f))) if 32<=f<=35 else sourceq;sourceq=cache['Spell_Simple_Shoot'][-1][n].to_quaternion().slerp(sourceq,float(smooth(110,115,f))) if 111<=f<=115 else sourceq;target=sourceq@Vector((0,1,0));target.x*=-1;delta=(base@Vector((0,1,0))).rotation_difference(target);delta=Quaternion().slerp(delta,strength)
  base=rest[n].to_quaternion();direction=delta@(base@Vector((0,1,0)));q=(base@Vector((0,1,0))).rotation_difference(direction)@base
  if n=='hand_r':q=delta@base
  head=world[b.parent.name]@b.parent.matrix_local.inverted()@b.head_local;M=Matrix.Translation(head)@q.to_matrix().to_4x4();world[n]=M
  pb.matrix_basis=b.convert_local_to_pose(M,b.matrix_local,invert=True,parent_matrix=world[b.parent.name],parent_matrix_local=b.parent.matrix_local);pb.rotation_mode='QUATERNION';pb.scale=(1,1,1)
  if n in prev:pb.rotation_quaternion.make_compatible(prev[n])
  prev[n]=pb.rotation_quaternion.copy()
  for prop in ['location','rotation_quaternion']:pb.keyframe_insert(data_path=prop,frame=f)
 records.append({'frame':f,'phase':phase,'hand_head':list(world['hand_r'].translation)})
for l in action.layers:
 for st in l.strips:
  for bag in st.channelbags:
   for c in bag.fcurves:
    for k in c.keyframe_points:k.interpolation='LINEAR'
    c.modifiers.new('CYCLES')
s.frame_start=0;s.frame_end=179;s.render.fps=30;s.sync_mode='FRAME_DROP';s.timeline_markers.clear()
for label,f in [('Original hover',0),('Reach',15),('Hold',32),('Common release cue',95),('Return',111),('Hover',140)]:s.timeline_markers.new(label,frame=f)
s.camera.location=(2.8,-7,2.8);s.camera.rotation_euler=(Vector((-.1,-.15,1.1))-s.camera.location).to_track_quat('-Z','Y').to_euler();s.camera.data.ortho_scale=2.6;s.render.engine='BLENDER_EEVEE';s.render.resolution_x=s.render.resolution_y=800;s.frame_set(0)
s['status']='Druid common cast binding draft; not reviewed';s['user_direction']='All three attacks use this hand gesture; weapons float and act independently.'
file=W/'druid-common-cast-review.blend';bpy.ops.wm.save_as_mainfile(filepath=str(file),compress=True)
(W/'common-cast-build.json').write_text(json.dumps({'sha256':hashlib.sha256(file.read_bytes()).hexdigest(),'base':'druid-breath-hair-review.blend','raw_geometry_sha256':rawhash,'arm_region_vertices':int((mask>0).sum()),'body_action':action.name,'period':180,'release':95,'records':records},indent=2))
for view,loc in {'front':(0,-7,1.3),'left':(-7,0,1.3),'back':(0,7,1.3)}.items():
 s.camera.location=loc;s.camera.rotation_euler=(Vector((-.12,-.1,1.15))-s.camera.location).to_track_quat('-Z','Y').to_euler()
 for f in [0,31,65,100,124]:
  s.frame_set(f);s.render.filepath=str(W/f'cast-intake-{view}-{f:03}.png');bpy.ops.render.render(write_still=True)
