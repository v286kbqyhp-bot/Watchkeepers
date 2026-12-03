"""Bake original robe contact corrections, following approved Druid contact workflow; no cloth simulation."""
import bpy,numpy as np,json,hashlib,math
from pathlib import Path
from mathutils import Vector
W=Path(__file__).resolve().parent;masks=np.load(W/'motion-masks.npz');v=masks['rest'];z=v[:,2];y=v[:,1]
def sm(a,b,x):t=np.clip((x-a)/(b-a),0,1);return t*t*(3-2*t)
def curves(a,cycle=False):
 for l in a.layers:
  for st in l.strips:
   for bag in st.channelbags:
    for c in bag.fcurves:
     for k in c.keyframe_points:k.interpolation='LINEAR'
     if cycle:c.modifiers.new('CYCLES')
reports=[]
for kind,end in [('walk',40),('fall',90)]:
 bpy.ops.wm.open_mainfile(filepath=str(W/f'eirvanna-{kind}-body-trial.blend'),load_ui=False);s=bpy.context.scene;body=bpy.data.objects[s['body']];rig=bpy.data.objects[s['rig']]
 frames=[];metrics=[]
 for f in range(end+1):
  s.frame_set(f)
  if kind=='walk':
   # Cloth support joints use a conservative fraction of the already retargeted gait.
   for pb in rig.pose.bones:
    if pb.name.startswith(('thigh_','calf_','foot_')):
     from mathutils import Quaternion
     pb.rotation_quaternion=Quaternion().slerp(pb.rotation_quaternion,.5)
  bpy.context.view_layer.update();dg=bpy.context.evaluated_depsgraph_get();ev=body.evaluated_get(dg);p=np.empty(len(v)*3,np.float32);ev.data.vertices.foreach_get('co',p);p=p.reshape(-1,3);M=np.array(ev.matrix_world);p=p@M[:3,:3].T+M[:3,3]
  before=p.copy()
  if kind=='walk':
   pin=1-sm(.035,.18,z);p[:,2]=p[:,2]*(1-pin)+(z+.004)*pin
   p[:,2]=np.maximum(p[:,2],.004)
  else:
   # Use torso/head as support instead of allowing the empty long robe to prop up the body.
   support=(z>1.05)&((y<.04)|(z>1.52));offset=max(0,.006-float(p[support,2].min()));p[:,2]+=offset
   cloth=(1-sm(.91,1.14,z));rear=sm(.05,.17,y)*(1-sm(1.28,1.44,z));cloth=np.maximum(cloth,rear)
   # Preserve all above-ground robe volume. Only penetrated cloth is projected onto the floor.
   # Non-face contact correction; upper face remains rigid.
   free=1-sm(1.42,1.52,z);p[:,2]+=np.maximum(.006-p[:,2],0)*free
  frames.append(p.astype(np.float32));metrics.append({'frame':f,'min_z':float(p[:,2].min()),'max_correction_m':float(np.linalg.norm(p-before,axis=1).max())})
 if kind=='walk':frames[-1]=frames[0].copy()
 body.parent=None;body.matrix_world.identity()
 for mod in list(body.modifiers):body.modifiers.remove(mod)
 body.vertex_groups.clear();body.shape_key_clear();body.shape_key_add(name='Basis - source reduced review mesh')
 for f,p in enumerate(frames):
  k=body.shape_key_add(name=f'{kind} contact {f:03}');k.data.foreach_set('co',p.ravel())
  for fr,val in [(f-1,0),(f,1),(f+1,0)]:k.value=val;k.keyframe_insert(data_path='value',frame=fr)
  k.value=0
 action=body.data.shape_keys.animation_data.action;action.name='EIRVANNA '+kind+' - source motion and robe contact';curves(action)
 # Last fall pose holds; walk curves repeat only a single common period rather than each key range.
 if kind=='walk':
  for layer in action.layers:
   for st in layer.strips:
    for bag in st.channelbags:
     for c in bag.fcurves:
      for fr in [-1,41]:
       for kp in list(c.keyframe_points):
        if abs(kp.co.x-fr)<.001:c.keyframe_points.remove(kp)
      # All channels get the same explicit 0..40 support.
      path=c.data_path;idx=int(path.split('contact ')[1][:3]);vals={0:1 if idx==0 else 0,40:1 if idx==40 else 0}
      if idx==0:vals[40]=0
      for fr,val in vals.items():
       found=next((k for k in c.keyframe_points if abs(k.co.x-fr)<.001),None)
       if found:found.co.y=val
       else:c.keyframe_points.insert(fr,val)
      c.update();c.modifiers.new('CYCLES')
 else:
  last=body.data.shape_keys.key_blocks[-1]
  for k in body.data.shape_keys.key_blocks[1:]:
   k.value=1 if k==last else 0;k.keyframe_insert(data_path='value',frame=91);k.keyframe_insert(data_path='value',frame=110)
  curves(action)
 for ob in [rig,bpy.data.objects.get('eirvanna source rig')]:
  if ob:ob.hide_render=True;ob.hide_set(True)
 s['body']=body.name;s['status']='Original source motion with garment contact correction, not cloth simulation; pending review';s.frame_end=39 if kind=='walk' else 110;s.frame_set(0)
 if kind=='fall':
  fly=s.copy();fly.name='03 White robe - Lose hover and fall';fly.use_fake_user=True
  fly.collection.objects.unlink(body);fb=body.copy();fb.data=body.data.copy();fly.collection.objects.link(fb);fb.name='White robe - air fall';fa=fb.data.shape_keys.animation_data.action.copy();fb.data.shape_keys.animation_data.action=fa
  for l in fa.layers:
   for st in l.strips:
    for bag in st.channelbags:
     for c in bag.fcurves:
      for k in c.keyframe_points:k.co.x+=15;k.handle_left.x+=15;k.handle_right.x+=15
  for fr in range(126):fb.location.z=.18*(1-float(sm(0,40,fr)));fb.keyframe_insert(data_path='location',frame=fr)
  curves(fb.animation_data.action);fly['body']=fb.name;fly.frame_end=125;fly.frame_set(0)
 for screen in bpy.data.screens:
  for area in screen.areas:
   if area.type=='VIEW_3D':
    sp=area.spaces.active;sp.shading.type='SOLID';sp.shading.color_type='TEXTURE';sp.overlay.show_overlays=False;sp.region_3d.view_perspective='CAMERA'
 file=W/f'eirvanna-{kind}-review.blend';bpy.context.window.scene=s;s.frame_set(0);bpy.ops.wm.save_as_mainfile(filepath=str(file),compress=True)
 report={'file':file.name,'sha256':hashlib.sha256(file.read_bytes()).hexdigest(),'vertices':len(v),'source_action':'Quaternius '+('Walk_Loop' if kind=='walk' else 'Death01'),'method':'Source-derived reduced review mesh; source motion and baked robe contact','metrics':metrics,'status':'pending visual review'}
 (W/f'{kind}-contact-build.json').write_text(json.dumps(report,indent=2));print('SAVED',file,flush=True)
