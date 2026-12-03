"""Source-derived cloth-covered walk/fall trials. No fabricated hidden body or foot mesh."""
import bpy,numpy as np,json,hashlib,math
from pathlib import Path
from mathutils import Matrix,Vector,Quaternion
W=Path(__file__).resolve().parent
bpy.ops.wm.open_mainfile(filepath=str(W/'bound-review.blend'),load_ui=False);s=bpy.context.scene;s.name='01 White robe - Ground walk'
body=bpy.data.objects['Mesh_0'];rig=bpy.data.objects['eirvanna fitted rig'];src=bpy.data.objects['eirvanna source rig']
for o in list(bpy.data.objects):
 if o not in [body,rig,src,s.camera] and o.type!='LIGHT':bpy.data.objects.remove(o,do_unlink=True)
rig.animation_data_clear();rig.matrix_world=Matrix.Identity(4)
for pb in rig.pose.bones:pb.matrix_basis.identity()
for m in list(body.modifiers):body.modifiers.remove(m)
body.animation_data_clear();body.parent=rig;body.matrix_basis=Matrix.Identity(4);body.matrix_parent_inverse=Matrix.Identity(4)
bpy.ops.object.select_all(action='DESELECT');body.hide_set(False);body.select_set(True);bpy.context.view_layer.objects.active=body
mod=body.modifiers.new('Preview source mesh reduction','DECIMATE');mod.ratio=.12;mod.use_collapse_triangulate=True;bpy.ops.object.modifier_apply(modifier=mod.name)
v=np.empty(len(body.data.vertices)*3,np.float32);body.data.vertices.foreach_get('co',v);v=v.reshape(-1,3);x,y,z=v.T
print('REDUCED',len(v),flush=True)
def sm(a,b,t):t=np.clip((t-a)/(b-a),0,1);return t*t*(3-2*t)
# Upper torso/face use smooth axial regions. Garment gets coherent support, not nearest arbitrary bones.
names=[b.name for b in rig.data.bones if b.name in ['root','pelvis','spine_01','spine_02','spine_03','neck_01','Head'] or b.name.startswith(('upperarm_','lowerarm_','hand_','thigh_','calf_','foot_','Cape_'))]
weights={n:np.zeros(len(v),np.float32) for n in names}
anchors=[('pelvis',.95),('spine_01',1.08),('spine_02',1.22),('spine_03',1.40),('neck_01',1.49),('Head',1.57)]
for i,(name,h) in enumerate(anchors):
 below=sm(anchors[i-1][1],h,z) if i else np.ones(len(v));above=1-sm(h,anchors[i+1][1],z) if i<len(anchors)-1 else np.ones(len(v));weights[name]=below*above
# Keep both forearms/hands attached; shoulders transition widely rather than a hard spatial cut.
def dist(n):
 b=rig.data.bones[n];a=np.array(b.head_local);d=np.array(b.tail_local)-a;t=np.clip((v-a)@d/(d@d),0,1);return np.linalg.norm(v-a-t[:,None]*d,axis=1)
for side in ['l','r']:
 ns=['upperarm_'+side,'lowerarm_'+side,'hand_'+side];ds=np.stack([dist(n) for n in ns],1)
 sign=(x-.15) if side=='l' else (.15-x)
 mask=(1-sm(.055,.10,ds.min(1)))*sm(.10,.16,sign)*(1-sm(1.34,1.43,z))*sm(.80,.88,z)
 w=1/np.maximum(ds,.02)**4;w/=w.sum(1,keepdims=True)
 for n in names:weights[n]*=1-mask
 for i,n in enumerate(ns):weights[n]+=w[:,i]*mask
# Lower front robe follows alternating thigh/calf support; rear cape remains a continuous drape.
low=1-sm(.84,1.00,z);front=1-sm(-.03,.11,y);left=sm(.08,.22,x);calf=1-sm(.25,.65,z)
for n in names:weights[n]*=1-low
for side,w in [('l',left),('r',1-left)]:
 weights['thigh_'+side]+=low*front*w*(1-calf*.65)
 weights['calf_'+side]+=low*front*w*calf*.65
weights['Cape_02']+=low*(1-front)*(1-sm(.25,.75,z));weights['Cape_01']+=low*(1-front)*sm(.25,.75,z)
# Existing cloak supports follow pelvis/spine; their rest matrices remain source fitted.
for b in rig.data.bones:b.use_deform=b.name in names and b.name!='root'
for g in list(body.vertex_groups):body.vertex_groups.remove(g)
total=sum(weights.values())
for n in names:
 weights[n]/=np.maximum(total,1e-8);g=body.vertex_groups.new(name=n);q=np.rint(weights[n]*256).astype(int)
 for val in np.unique(q):
  if val:g.add(np.flatnonzero(q==val).tolist(),int(val)/256,'REPLACE')
mod=body.modifiers.new('Robe and torso fitted source controls','ARMATURE');mod.object=rig;mod.use_deform_preserve_volume=True
# Capture original source actions before creating fitted actions.
src.hide_set(False);src.animation_data_create()
for t in list(src.animation_data.nla_tracks):src.animation_data.nla_tracks.remove(t)
samples={}
for an,limit in [('Walk_Loop',40),('Death01',72)]:
 a=bpy.data.actions[an];src.animation_data.action=a;src.animation_data.action_slot=a.slots[0];rows=[]
 for f in range(limit+1):s.frame_set(f);rows.append({p.name:p.matrix.copy() for p in src.pose.bones})
 samples[an]=rows
src.hide_set(True);src.hide_render=True
rest={b.name:b.matrix_local.copy() for b in rig.data.bones};order=[]
def visit(b):
 order.append(b.name)
 for c in b.children:visit(c)
visit(rig.data.bones['root'])
def animate(an,period):
 rows=samples[an];ref=rows[0];rig.animation_data_clear();act=bpy.data.actions.new('White robe - source '+an);act.use_fake_user=True;rig.animation_data_create();rig.animation_data.action=act;prev={}
 scale=.98/src.data.bones['pelvis'].head_local.z
 for f in range(period+1):
  sf=min(len(rows)-1,f);pose=rows[sf];s.frame_set(f);world={}
  for n in order:
   b=rig.data.bones[n];pb=rig.pose.bones[n]
   if n=='root':q=rest[n].to_quaternion();h=rest[n].translation
   elif n not in pose or n.startswith(('index','middle','ring','pinky','thumb')):
    world[n]=world[b.parent.name]@rest[b.parent.name].inverted()@rest[n];pb.matrix_basis.identity();continue
   else:
    if n=='pelvis':
     q=pose[n].to_quaternion()@ref[n].to_quaternion().inverted()@rest[n].to_quaternion();h=b.head_local+(pose[n].translation-ref[n].translation)*scale
    else:
     par=b.parent.name
     rp=ref[par].to_quaternion().inverted()@ref[n].to_quaternion();cp=pose[par].to_quaternion().inverted()@pose[n].to_quaternion();dq=cp@rp.inverted()
     amp=1.
     if an=='Walk_Loop':amp=.5 if n.startswith(('thigh','calf','foot')) else .35
     elif n.startswith(('upperarm','lowerarm','hand')):amp=.25
     dq=Quaternion().slerp(dq,amp);q=world[par].to_quaternion()@dq@(rest[par].to_quaternion().inverted()@rest[n].to_quaternion());h=world[par]@rest[par].inverted()@b.head_local
     if an=='Death01' and n.startswith(('thigh_','calf_','foot_')):
      aligned=rest[n].to_3x3().col[1].rotation_difference(ref[n].to_3x3().col[1])@rest[n].to_quaternion()
      initial=rest[n].to_quaternion().slerp(aligned,float(sm(0,24,f)))
      q=pose[n].to_quaternion()@ref[n].to_quaternion().inverted()@initial
   world[n]=Matrix.Translation(h)@q.to_matrix().to_4x4();kw={'parent_matrix':world[b.parent.name],'parent_matrix_local':rest[b.parent.name]} if b.parent else {}
   pb.matrix_basis=b.convert_local_to_pose(world[n],b.matrix_local,invert=True,**kw);pb.rotation_mode='QUATERNION';pb.scale=(1,1,1)
   if n not in ['root','pelvis']:pb.location=(0,0,0)
   if n in prev:pb.rotation_quaternion.make_compatible(prev[n])
   prev[n]=pb.rotation_quaternion.copy()
   for prop in ['location','rotation_quaternion']:pb.keyframe_insert(data_path=prop,frame=f)
  rig.location=(0,0,.004);rig.keyframe_insert(data_path='location',frame=f)
 for l in act.layers:
  for st in l.strips:
   for bag in st.channelbags:
    for c in bag.fcurves:
     for k in c.keyframe_points:k.interpolation='LINEAR'
     if an=='Walk_Loop':c.modifiers.new('CYCLES')
 return act
# Source-derived leg motion is a trial: no claim that hidden legs exist in this sculpt.
walk=animate('Walk_Loop',40)
s.frame_start=0;s.frame_end=39;s.render.fps=30;s.sync_mode='FRAME_DROP'
s['body']=body.name;s['rig']=rig.name;s['status']='Walk trial, cloth contact not yet baked'
s.camera.location=(3,-7,2.5);s.camera.rotation_euler=(Vector((.15,0,.95))-s.camera.location).to_track_quat('-Z','Y').to_euler();s.camera.data.ortho_scale=2.6
s.render.engine='BLENDER_WORKBENCH';s.render.resolution_x=s.render.resolution_y=640;s.render.resolution_percentage=100
sh=s.display.shading;sh.color_type='TEXTURE';sh.light='STUDIO';sh.show_shadows=True;sh.show_cavity=False;sh.show_specular_highlight=False
bpy.ops.mesh.primitive_plane_add(size=200);floor=bpy.context.object;floor.name='QA Ground - not game asset';mat=bpy.data.materials.new('QA Ground');mat.diffuse_color=(.15,.16,.17,1);floor.data.materials.append(mat)
for ob in [src]:ob.hide_render=True;ob.hide_set(True)
s.frame_set(0)
bpy.ops.wm.save_as_mainfile(filepath=str(W/'eirvanna-walk-body-trial.blend'),compress=True)
# Separately save ground fall with same fitted support and original source clip.
fall=animate('Death01',90);s.name='02 White robe - Ground fall';s.frame_end=110;s['status']='Fall body trial; cloth contact not yet baked';s.frame_set(0)
s.camera.location=(3,-7,3);s.camera.rotation_euler=(Vector((.15,.35,.65))-s.camera.location).to_track_quat('-Z','Y').to_euler();s.camera.data.ortho_scale=3.2
bpy.ops.wm.save_as_mainfile(filepath=str(W/'eirvanna-fall-body-trial.blend'),compress=True)
np.savez(W/'motion-masks.npz',rest=v,cloth=1-sm(.95,1.20,z),face=z>1.53)
print('MOTION TRIALS SAVED',flush=True)
