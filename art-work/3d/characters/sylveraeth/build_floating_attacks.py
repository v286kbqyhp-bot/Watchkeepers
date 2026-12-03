"""One shared Druid gesture with the three author-selected floating weapons."""
import bpy,math,json,hashlib,numpy as np
from pathlib import Path
from mathutils import Matrix,Vector,Quaternion
W=Path(__file__).resolve().parent;E=W.parent/'elf-silver-armor';data=json.loads((W/'selected-weapon-motion.json').read_text())
bpy.ops.wm.open_mainfile(filepath=str(W/'druid-common-cast-review.blend'),load_ui=False);base=bpy.context.scene
scenes={}
for kind,label in [('staff','01 Druid - Floating staff'),('sword','02 Druid - Floating sword'),('bow','03 Druid - Floating bow')]:
 s=base.copy();s.name=label;cam=base.camera.copy();cam.data=base.camera.data.copy();s.collection.objects.link(cam);s.camera=cam;scenes[kind]=s
bpy.data.scenes.remove(base)
def smooth(a,b,t):v=max(0,min(1,(t-a)/(b-a)));return v*v*(3-2*v)
def sampletime(f,points):return float(np.interp(f,[p[0] for p in points],[p[1] for p in points]))
def smatrix(rows,sf,key='matrix'):
 a=int(math.floor(sf));b=min(len(rows)-1,a+1);t=sf-a;A=Matrix(rows[a][key]);B=Matrix(rows[b][key]);la,qa,sa=A.decompose();lb,qb,sb=B.decompose();return Matrix.LocRotScale(la.lerp(lb,t),qa.slerp(qb,t),sa.lerp(sb,t))
def keymatrix(o,M,f,previous=None):
 o.rotation_mode='QUATERNION';o.matrix_world=M
 if previous:o.rotation_quaternion.make_compatible(previous)
 for prop in ['location','rotation_quaternion','scale']:o.keyframe_insert(data_path=prop,frame=f)
 return o.rotation_quaternion.copy()
def finish_action(a,name):
 if not a:return
 a.name=name
 for layer in a.layers:
  for strip in layer.strips:
   for bag in strip.channelbags:
    for c in bag.fcurves:
     for k in c.keyframe_points:k.interpolation='CONSTANT' if 'hide_' in c.data_path else 'LINEAR'
     c.modifiers.new('CYCLES')
report={'body_action':'Druid common cast - reach hold release return','common_release_frame':95,'period_frames':180,'fps':30,'weapons':{}}
for kind,s in scenes.items():
 bpy.context.window.scene=s;s.frame_set(0);d=data[kind]
 with bpy.data.libraries.load(str(E/d['file']),link=False) as (a,b):b.objects=list(d['objects'])
 objs={name:o for name,o in zip(d['objects'],b.objects)}
 for o in objs.values():
  s.collection.objects.link(o);o.hide_viewport=False;o.hide_render=False;o.hide_set(False)
  if o.animation_data:o.animation_data_clear()
  if o.data and o.data.animation_data:o.data.animation_data_clear()
 root=objs[d['root']];root.parent=None;root.matrix_parent_inverse=Matrix.Identity(4);rows=d['samples'];prev=None;records=[]
 if kind=='staff':
  for f in range(181):
   sf=sampletime(min(f,179),[(0,0),(40,40),(94,157),(95,158),(111,174),(127,190),(150,202),(180,202)])
   M=smatrix(rows,sf);M.translation+=Vector((-.12,-.44,.28));prev=keymatrix(root,M,f,prev);records.append({'frame':f,'source_frame':sf,'position':list(M.translation)})
 elif kind=='sword':
  # Preserve the selected attack's complete spatial swing, independently of the character.
  # One constant offset keeps every source vertex in front of the model.
  vv=np.array([v.co[:] for v in root.data.vertices]);max_y=max(float((vv@np.array(r['matrix'])[:3,:3].T+np.array(r['matrix'])[:3,3])[:,1].max()) for r in rows)
  pivot=Vector((4.5335,0,1.8));reference=Matrix(rows[20]['matrix'])@pivot
  for f in range(181):
   sf=sampletime(f,[(0,0),(14,14),(31,20),(69,20),(82,26),(95,32),(111,67),(139,80),(165,99),(180,100)])
   M=smatrix(rows,sf);oldcenter=M@pivot;center=Vector((-.12,-1.20,1.32))+(oldcenter-reference)*.22;M.translation=center-M.to_3x3()@pivot;prev=keymatrix(root,M,f,prev);records.append({'frame':f,'source_frame':sf,'position':list(M.translation)})
 else:
  arrow=objs['Kevin arrow - nocked then released'];string=objs['Bowstring - tips and nocking point'];curve=string.data;arrow.parent=None;string.parent=None;string.matrix_world=Matrix.Identity(4);lastarrow=None;poseprev={};shot=None;shotq=None
  aim=Vector((0,-1,0));q=aim.to_track_quat('X','Z');scale=Vector((.0065,)*3)
  for f in range(181):
   sf=sampletime(f,[(0,0),(31,0),(55,24),(94,105),(95,106),(111,122),(117,128),(141,145),(180,145)])
   a=int(sf);b=min(a+1,145);t=sf-a
   # Existing prop rig and flex/nock tracks are sampled in local coordinates.
   for pb in root.pose.bones:
    A=Matrix(rows[a]['bones'][pb.name]);B=Matrix(rows[b]['bones'][pb.name]);la,qa,sa=A.decompose();lb,qb,sb=B.decompose();pb.matrix_basis=Matrix.LocRotScale(la.lerp(lb,t),qa.slerp(qb,t),sa.lerp(sb,t));pb.rotation_mode='QUATERNION'
    if pb.name in poseprev:pb.rotation_quaternion.make_compatible(poseprev[pb.name])
    poseprev[pb.name]=pb.rotation_quaternion.copy()
    for prop in ['location','rotation_quaternion','scale']:pb.keyframe_insert(data_path=prop,frame=f)
   ready=smooth(15,31,f)*(1-smooth(117,141,f));center=Vector((-.68,-.78,1.30)).lerp(Vector((-.12,-1.16,1.40)),ready);center.z+=.012*math.sin(2*math.pi*f/90)
   M=Matrix.LocRotScale(center,q,scale);prev=keymatrix(root,M,f,prev)
   # Convert old baked world-space curve to bow-local, then to the new floating root.
   locpts=[]
   for i in range(3):
    va=Matrix(rows[a]['matrix']).inverted()@Vector(rows[a]['string'][i][:3]);vb=Matrix(rows[b]['matrix']).inverted()@Vector(rows[b]['string'][i][:3]);locpts.append(va.lerp(vb,t))
   for pt,v in zip(curve.splines[0].points,locpts):pt.co=(*(M@v),1);pt.keyframe_insert(data_path='co',frame=f)
   if f<=95 or f>=141:
    old=smatrix(rows,sf);AM=M@old.inverted()@smatrix(rows,sf,'arrow')
    # The arrow is fully nocked again at the closed loop, with no external hand dependency.
    if f==95:shot=AM.translation.copy();shotq=AM.to_quaternion();shotscale=AM.to_scale()
   else:
    AM=Matrix.LocRotScale(shot+aim*(18*(f-95)/30),shotq,shotscale)
   lastarrow=keymatrix(arrow,AM,f,lastarrow);hidden=100<=f<141;arrow.hide_render=hidden;arrow.hide_viewport=hidden
   for prop in ['hide_render','hide_viewport']:arrow.keyframe_insert(data_path=prop,frame=f)
   records.append({'frame':f,'source_frame':sf,'string_world':[list(M@v) for v in locpts],'arrow_visible':not hidden})
  finish_action(arrow.animation_data.action,'Druid floating bow - arrow release');finish_action(curve.animation_data.action,'Druid floating bow - original connecting string')
 finish_action(root.animation_data.action,'Druid floating '+kind+' - independent attack')
 report['weapons'][kind]={'source_file':d['file'],'source_sha256':d['sha256'],'objects':d['objects'],'records':records}
 s.camera.location=(3.6,-7,2.7);s.camera.rotation_euler=(Vector((-.1,-.4,1.16))-s.camera.location).to_track_quat('-Z','Y').to_euler();s.camera.data.ortho_scale=3.05;s.render.engine='BLENDER_EEVEE';s.render.resolution_x=s.render.resolution_y=800;s.frame_start=0;s.frame_end=179;s.render.fps=30;s.sync_mode='FRAME_DROP';s.frame_set(0)
 s['status']='Adaptation draft pending six-angle and continuous-frame review';s['common_release_frame']=95;s['user_direction']='Same casting body motion; weapon attacks independently in the air.'
 # All original source images must travel in the authoring file.
for image in bpy.data.images:
 if image.source=='FILE' and image.has_data and not image.packed_file:
  try:image.pack()
  except RuntimeError:pass
bpy.context.window.scene=scenes['staff'];scenes['staff'].frame_set(0)
file=W/'druid-floating-attacks-review.blend';bpy.ops.wm.save_as_mainfile(filepath=str(file),compress=True);report['sha256']=hashlib.sha256(file.read_bytes()).hexdigest();(W/'floating-attacks-build.json').write_text(json.dumps(report,indent=2))
for kind,s in scenes.items():
 bpy.context.window.scene=s
 for f in [0,65,95,100,125]:
  s.frame_set(f);s.render.filepath=str(W/f'weapon-intake-{kind}-{f:03}.png');bpy.ops.render.render(write_still=True)
