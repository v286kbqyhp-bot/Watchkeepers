"""Fit retained CC0 humanoid bones to selected source meshes; bind via derived low-res proxy.
No source archives are edited. Cloth groups and diagnostic poses remain editable.
"""
import bpy,bmesh,json,math,hashlib
import numpy as np
from pathlib import Path
from mathutils import Matrix,Vector
R=Path(__file__).resolve().parents[4]
CONFIG={
 'sylveraeth':{'center':(-.12,-.06),'hip':.92,'chest':1.28,'neck':1.40,'head':1.48,'headtop':1.67,
 'l':[(.035,-.07,1.31),(.07,-.12,1.12),(.10,-.19,.98),(.11,-.23,.91),(-.035,-.09,.92),(.015,-.18,.58),(.035,-.07,.23),(.035,-.17,.16)],
 'r':[(-.29,-.07,1.31),(-.37,-.12,1.13),(-.43,-.17,.99),(-.44,-.22,.91),(-.20,-.04,.92),(-.18,-.01,.49),(-.11,-.02,.12),(-.11,-.13,.04)]},
 'eirvanna':{'center':(.15,-.06),'hip':.98,'chest':1.37,'neck':1.50,'head':1.57,'headtop':1.78,
 'l':[(.30,-.10,1.40),(.36,-.10,1.18),(.39,-.12,.99),(.39,-.16,.89),(.23,-.06,.98),(.23,-.06,.53),(.23,-.06,.12),(.23,-.19,.07)],
 'r':[(.00,-.10,1.40),(-.02,-.10,1.18),(.04,-.13,.99),(.05,-.17,.89),(.07,-.06,.98),(.07,-.06,.53),(.07,-.06,.12),(.07,-.19,.07)]},
 'rafa-durand-goblin':{'center':(0,-.015),'hip':1.07,'chest':1.46,'neck':1.55,'head':1.63,'headtop':1.77,
 'l':[(.16,-.02,1.46),(.235,-.015,1.25),(.26,-.03,1.09),(.265,-.07,.99),(.10,0,1.07),(.115,-.025,.68),(.12,.025,.25),(.12,-.10,.21)],
 'r':[(-.16,-.02,1.46),(-.235,-.015,1.25),(-.26,-.03,1.09),(-.265,-.07,.99),(-.10,0,1.07),(-.115,-.025,.68),(-.12,.025,.25),(-.12,-.10,.21)]}}

def activate(o):
 bpy.ops.object.select_all(action='DESELECT');o.hide_set(False);o.select_set(True);bpy.context.view_layer.objects.active=o

def skin_fallback(ob,rig):
 bones=[b for b in rig.data.bones if b.use_deform];v=np.empty(len(ob.data.vertices)*3,dtype=np.float32);ob.data.vertices.foreach_get('co',v);v=v.reshape(-1,3)
 ds=[]
 for b in bones:
  a=np.array(b.head_local);d=np.array(b.tail_local)-a;t=np.clip(((v-a)@d)/np.dot(d,d),0,1);ds.append(np.linalg.norm(v-(a+t[:,None]*d),axis=1))
 ds=np.asarray(ds).T;ix=np.argsort(ds,axis=1)[:,:3];dist=np.take_along_axis(ds,ix,axis=1);w=1/np.maximum(dist,.015)**4;w/=w.sum(axis=1,keepdims=True)
 for group in list(ob.vertex_groups):ob.vertex_groups.remove(group)
 groups=[ob.vertex_groups.new(name=b.name) for b in bones]
 for i in range(len(v)):
  for j in range(3):groups[ix[i,j]].add([i],float(w[i,j]),'REPLACE')

def cloth_regions(ob,cfg,rig):
 """Back cape and lower robe follow garment support bones, never opposite legs."""
 v=np.empty(len(ob.data.vertices)*3,dtype=np.float32);ob.data.vertices.foreach_get('co',v);v=v.reshape(-1,3)
 x,y,z=v.T;cx,cy=cfg['center']
 head=z>cfg['neck']+.035
 neck=(z>cfg['neck']-.04)&~head
 # Broad rear garment, away from the front limbs; lower robe excludes exposed druid legs.
 if ob.get('source_asset')=='eirvanna':cape=((y>cy+.055)&(z<cfg['neck']-.035))|((z<cfg['hip']-.08))
 else:cape=((y>cy+.08)&(z<cfg['neck']-.03))|((np.abs(x-cx)>.24)&(z<1.12)&(y>cy+.01))
 cape &= ~head
 # Head and hair retain their existing shape, with a short neck transition.
 for mask,bone in [(head,'Head'),(cape,'Cape_01')]:
  ids=np.flatnonzero(mask).tolist()
  if not ids:continue
  for g in ob.vertex_groups:g.remove(ids)
  g=ob.vertex_groups.get(bone) or ob.vertex_groups.new(name=bone);g.add(ids,1.,'REPLACE')
 # Weight lower garment across the existing-derived cape support chain.
 ids=np.flatnonzero(cape);zs=z[ids]
 anchors=np.array([cfg['chest']-.06,cfg['hip']-.12,.35])
 ws=1/np.maximum(np.abs(zs[:,None]-anchors[None,:]),.10)**2;ws/=ws.sum(axis=1,keepdims=True)
 groups=[ob.vertex_groups.get(n) or ob.vertex_groups.new(name=n) for n in ['Cape_01','Cape_02','Cape_03']]
 for k,g in enumerate(groups):
  vals=np.round(ws[:,k]*100).astype(int)
  for val in np.unique(vals):
   sel=ids[vals==val].tolist()
   if val:g.add(sel,float(val)/100,'REPLACE')
   else:g.remove(sel)
 pin=ob.vertex_groups.new(name='Cloth Simulation Region')
 pin.add(ids.tolist(),1.,'REPLACE')
 return {'head_vertices':int(head.sum()),'cape_vertices':int(cape.sum())}

for name,cfg in CONFIG.items():
 if name=='eirvanna':continue  # User paused this character on 2026-11-30.
 W=R/'art-work/3d/characters'/name;OUT=R/'art-work/2d/characters'/name/'binding'
 bpy.ops.wm.open_mainfile(filepath=str(W/'binding-intake.blend'),load_ui=False)
 s=bpy.context.scene;meshes=[o for o in s.objects if o.type=='MESH'];body=next(o for o in meshes if o.name!='SWORD')
 # Repair the supplied FBX texture connections using only its downloaded maps.
 if name=='rafa-durand-goblin':
  texdir=R/'art-library/sources/3d/characters'/name/'original/textures'
  for ob in meshes:
   for m in ob.data.materials:
    part='SWORD' if ob.name=='SWORD' else 'CHEST' if 'Chest' in m.name else 'LEGS' if 'LEGS' in m.name else 'BODY'
    m.use_nodes=True;nt=m.node_tree;bs=next(n for n in nt.nodes if n.type=='BSDF_PRINCIPLED')
    for channel,socket in [('albedo','Base Color'),('roughness','Roughness'),('metalness','Metallic'),('normal','Normal')]:
     path=texdir/f'{part}_{channel}.png'
     if not path.exists():continue
     image=bpy.data.images.load(str(path),check_existing=True);image.colorspace_settings.name='sRGB' if channel=='albedo' else 'Non-Color';node=nt.nodes.new('ShaderNodeTexImage');node.image=image
     if channel=='normal':
      normal=nt.nodes.new('ShaderNodeNormalMap');nt.links.new(node.outputs['Color'],normal.inputs['Color']);nt.links.new(normal.outputs['Normal'],bs.inputs[socket])
     else:nt.links.new(node.outputs['Color'],bs.inputs[socket])
 # Load Quaternius original rig and mannequin. The mannequin serves only as a hidden source reference.
 before=set(bpy.data.objects);bpy.ops.import_scene.gltf(filepath=str(R/'art-library/sources/3d/animations/quaternius-ual1-standard/original/Unreal-Godot/UAL1_Standard.glb'))
 added=set(bpy.data.objects)-before;source=next(o for o in added if o.type=='ARMATURE');source.name=name+' source rig'
 for a in bpy.data.actions:
  if a.name.startswith(('Hit_','Death','Idle')):a.use_fake_user=True
 rig=source.copy();rig.data=source.data.copy();rig.animation_data_clear();s.collection.objects.link(rig);rig.name=name+' fitted rig';rig.matrix_world=Matrix.Identity(4)
 cx,cy=cfg['center'];hip=cfg['hip'];chest=cfg['chest'];neck=cfg['neck'];head=cfg['head']
 coords={'root':((0,0,0),(0,.2,0)),'pelvis':((cx,cy,hip),(cx,cy,hip+.10)),'spine_01':((cx,cy,hip+.10),(cx,cy,(hip+chest)/2)),'spine_02':((cx,cy,(hip+chest)/2),(cx,cy,chest-.07)),'spine_03':((cx,cy,chest-.07),(cx,cy,neck-.05)),'neck_01':((cx,cy,neck-.05),(cx,cy,head)),'Head':((cx,cy,head),(cx,cy,cfg['headtop']))}
 for side in ['l','r']:
  shoulder,elbow,wrist,hand,thigh,knee,ankle,toe=map(Vector,cfg[side])
  coords.update({f'clavicle_{side}':((cx,cy,chest),shoulder),f'upperarm_{side}':(shoulder,elbow),f'lowerarm_{side}':(elbow,wrist),f'hand_{side}':(wrist,hand),f'thigh_{side}':(thigh,knee),f'calf_{side}':(knee,ankle),f'foot_{side}':(ankle,toe),f'ball_{side}':(toe,toe+Vector((0,-.05,0)))})
 old={b.name:(b.matrix_local.copy(),b.head_local.copy(),b.tail_local.copy()) for b in rig.data.bones}
 activate(rig);bpy.ops.object.mode_set(mode='EDIT')
 for b in rig.data.edit_bones:
  b.use_connect=False
  if b.name in coords:
   h,t=map(Vector,coords[b.name]);oh,ot=old[b.name][1:];delta=t-h;oldvec=ot-oh
   transform=Matrix.Translation(h)@oldvec.rotation_difference(delta).to_matrix().to_4x4()@Matrix.Scale(delta.length/oldvec.length,4)@Matrix.Translation(-oh);b.transform(transform)
  else:
   side=b.name[-1];handname='hand_'+side
   if handname in coords:
    oh,ot=old[handname][1:];h,t=map(Vector,coords[handname]);dv=t-h;ov=ot-oh
    b.transform(Matrix.Translation(h)@ov.rotation_difference(dv).to_matrix().to_4x4()@Matrix.Scale(dv.length/ov.length,4)@Matrix.Translation(-oh))
  b.use_deform=b.name in coords and b.name!='root'
 if name!='rafa-durand-goblin':
  for i,(zh,zt) in enumerate([(chest-.03,hip),(hip,.6),(.6,.2)]):
   b=rig.data.edit_bones.new(f'Cape_0{i+1}');b.head=(cx,cy+.13,zh);b.tail=(cx,cy+.16,zt);b.parent=rig.data.edit_bones['spine_03' if i==0 else f'Cape_0{i}'];b.use_deform=False
 bpy.ops.object.mode_set(mode='OBJECT')
 for pb in rig.pose.bones:pb.matrix_basis=Matrix.Identity(4)
 # Decimated copy for heat weighting only; never rendered or substituted for source artwork.
 proxy=body.copy();proxy.data=body.data.copy();s.collection.objects.link(proxy);proxy.name=name+' skin weighting proxy';activate(proxy)
 dec=proxy.modifiers.new('Source-derived weighting proxy','DECIMATE');dec.ratio=min(1,16000/len(proxy.data.polygons));bpy.ops.object.modifier_apply(modifier=dec.name)
 bm=bmesh.new();bm.from_mesh(proxy.data);bmesh.ops.remove_doubles(bm,verts=list(bm.verts),dist=.0005);bm.to_mesh(proxy.data);bm.free()
 for group in list(proxy.vertex_groups):proxy.vertex_groups.remove(group)
 proxy.select_set(True);rig.select_set(True);bpy.context.view_layer.objects.active=rig
 method='Blender bone heat on source-derived proxy'
 try:bpy.ops.object.parent_set(type='ARMATURE_AUTO')
 except RuntimeError:method='Distance-weighted source-derived proxy (heat failed)';skin_fallback(proxy,rig)
 assigned=sum(bool(v.groups) for v in proxy.data.vertices)
 if assigned<len(proxy.data.vertices)*.98:method='Distance-weighted source-derived proxy (heat incomplete)';skin_fallback(proxy,rig)
 activate(body)
 for group in list(body.vertex_groups):body.vertex_groups.remove(group)
 for group in proxy.vertex_groups:body.vertex_groups.new(name=group.name)
 dt=body.modifiers.new('Transfer verified proxy skin','DATA_TRANSFER');dt.object=proxy;dt.use_vert_data=True;dt.data_types_verts={'VGROUP_WEIGHTS'};dt.vert_mapping='POLYINTERP_NEAREST';dt.layers_vgroup_select_src='ALL';dt.layers_vgroup_select_dst='NAME';bpy.ops.object.modifier_apply(modifier=dt.name)
 regions={}
 if name!='rafa-durand-goblin':
  for b in rig.data.bones:
   if b.name.startswith('Cape_'):b.use_deform=True
  regions=cloth_regions(body,cfg,rig)
 else:
  ids=[v.index for v in body.data.vertices if v.co.z>neck+.025]
  for group in body.vertex_groups:group.remove(ids)
  body.vertex_groups['Head'].add(ids,1,'REPLACE')
 body.parent=rig;body.matrix_parent_inverse=Matrix.Identity(4);mod=body.modifiers.new('Character skin - fitted bones','ARMATURE');mod.object=rig;mod.use_deform_preserve_volume=True
 for ob in meshes:
  if ob==body:continue
  ob.parent=rig;ob.matrix_parent_inverse=Matrix.Identity(4);ob.vertex_groups.clear();g=ob.vertex_groups.new(name='hand_r');g.add(list(range(len(ob.data.vertices))),1,'REPLACE');m=ob.modifiers.new('Rigid original weapon attachment','ARMATURE');m.object=rig
 for ob in added:ob.hide_render=True;ob.hide_set(True)
 proxy.hide_render=True;proxy.hide_set(True);proxy['purpose']='non-rendering source-derived weighting proxy'
 source.hide_render=True;source.hide_set(True)
 # Binding test, not a newly authored game attack. Small motions expose discontinuous weights.
 rig.animation_data_create();act=bpy.data.actions.new(name+' binding range check');rig.animation_data.action=act
 for frame,values in [(0,{}),(20,{'Head':(0,0,.12),'spine_03':(.04,0,0),'upperarm_l':(.10,0,0)}),(40,{'Head':(0,0,-.12),'spine_03':(-.04,0,0),'upperarm_r':(-.10,0,0)}),(60,{})]:
  s.frame_set(frame)
  for pb in rig.pose.bones:
   pb.rotation_mode='XYZ';pb.rotation_euler=values.get(pb.name,(0,0,0));pb.keyframe_insert(data_path='rotation_euler',frame=frame)
 if name=='sylveraeth':
  # User-authorized whole-character hovering, not a gait or cloth animation.
  float_act=bpy.data.actions.new('SYLVERAETH - gentle hovering');float_act.use_fake_user=True;rig.animation_data.action=float_act
  for f in range(91):
   rig.location=(0,0,.025*math.sin(2*math.pi*f/90));rig.keyframe_insert(data_path='location',frame=f)
  for pb in rig.pose.bones:pb.rotation_euler=(0,0,0)
  s.frame_end=89;float_act['period_seconds']=3.;float_act['amplitude_m']=.025
 else:s.frame_end=60
 s.render.fps=30;s.render.fps_base=1;s.frame_start=0;s.frame_set(0)
 s.camera.location=(2,-6,1.8);s.camera.rotation_euler=(Vector((0,0,.95))-s.camera.location).to_track_quat('-Z','Y').to_euler();s.camera.data.ortho_scale=2.25
 for screen in bpy.data.screens:
  for area in screen.areas:
   if area.type=='VIEW_3D':area.spaces.active.shading.type='MATERIAL';area.spaces.active.overlay.show_overlays=False;area.spaces.active.region_3d.view_perspective='CAMERA'
 for img in bpy.data.images:
  if img.source=='FILE' and not img.packed_file and Path(bpy.path.abspath(img.filepath)).is_file():img.pack()
 raw=np.empty(len(body.data.vertices)*3,dtype=np.float32);body.data.vertices.foreach_get('co',raw)
 bpy.context.view_layer.update();ev=body.evaluated_get(bpy.context.evaluated_depsgraph_get());deformed=np.empty(len(ev.data.vertices)*3,dtype=np.float32);ev.data.vertices.foreach_get('co',deformed)
 error=float(np.max(np.abs(raw-deformed)))
 report={'model':name,'method':method,'source_mesh_vertices':len(body.data.vertices),'weight_proxy_vertices':len(proxy.data.vertices),'rig_bones':len(rig.data.bones),'deform_bones':sum(b.use_deform for b in rig.data.bones),'rest_mesh_error_m':error,'unweighted_vertices':sum(not any(rig.data.bones.get(body.vertex_groups[g.group].name) and rig.data.bones[body.vertex_groups[g.group].name].use_deform and g.weight>0 for g in v.groups) for v in body.data.vertices),'regions':regions,'bone_positions':coords,'status':'binding draft; range checks and cloth simulation pending','finger_binding':'rig fingers retained but no independent finger skin weighting','hidden_legs':'white robe lower legs are inferred controls; original source has no verified separate body underneath' if name=='eirvanna' else None}
 assert error<1e-4, error
 (W/'binding-report.json').write_text(json.dumps(report,ensure_ascii=False,indent=2,default=list)+'\n')
 activate(rig);bpy.ops.wm.save_as_mainfile(filepath=str(W/'bound-review.blend'),compress=True)
 for f in [0,20,40]:
  s.frame_set(f);s.render.filepath=str(OUT/f'bound-{f:03}.png');bpy.ops.render.render(write_still=True)
 print('BOUND',name,'method',method,'unweighted',report['unweighted_vertices'],'rest_error',error,flush=True)
