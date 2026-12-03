import bpy,numpy as np,json,hashlib,sys
from pathlib import Path
W=Path(__file__).resolve().parent;kind=sys.argv[sys.argv.index('--')+1];build=json.loads((W/f'relaxed-air-{kind}-build.json').read_text());source=W/build['source'];file=W/build['file'];frames=range(build['range'][1]+1)
names={'sword':('Fab Claymore - right hand review','hand_r'),'bow':('Kevin bow - elf grip','hand_l'),'staff':('Independent floating staff','hand_r'),'hit':(None,'hand_r'),'fall':(None,'hand_r')};propname,hand=names[kind]
def raw(o):
 a=np.empty(len(o.data.vertices)*3,np.float32);o.data.vertices.foreach_get('co',a);return a.reshape(-1,3)
def signature(o):
 h=hashlib.sha256(raw(o).tobytes())
 for v in o.data.vertices:
  for g in v.groups:h.update(f'{o.vertex_groups[g.group].name}:{g.weight:.9g};'.encode())
 for uv in o.data.uv_layers:
  a=np.empty(len(uv.data)*2,np.float32);uv.data.foreach_get('uv',a);h.update(a.tobytes())
 return h.hexdigest()
def ev(o):
 obj=o.evaluated_get(bpy.context.evaluated_depsgraph_get());a=raw(obj);M=np.array(obj.matrix_world);return a@M[:3,:3].T+M[:3,3]
bpy.ops.wm.open_mainfile(filepath=str(source),load_ui=False)
s=bpy.context.scene;bpy.context.window.scene=s;r=bpy.data.objects['Elf Quaternius fitted rig'];meshes=[o for o in s.objects if o.type=='MESH' and o.parent==r and not o.hide_render];signatures={o.name:signature(o) for o in meshes};refs=[]
for f in frames:
 s.frame_set(f);head=r.matrix_world@r.pose.bones['Head'].matrix;hm=np.array(head.inverted());face=ev(bpy.data.objects['Face']);face=face@hm[:3,:3].T+hm[:3,3]
 refs.append({'face':face,'prop':np.array((r.matrix_world@r.pose.bones[hand].matrix).inverted()@bpy.data.objects[propname].matrix_world) if propname else None,'head':head.copy(),'fall_vertices':{o.name:ev(o) for o in meshes} if kind=='fall' and f>=24 else None})
bpy.ops.wm.open_mainfile(filepath=str(file),load_ui=False);s=bpy.context.scene;r=bpy.data.objects['Elf Quaternius fitted rig'];assert all(signature(bpy.data.objects[n])==h for n,h in signatures.items());faceerr=griperr=boneerr=scaleerr=0.;start=None;fallhold=None;lower=[];endingerr=0.;footmin=100.
for f in frames:
 s.frame_set(f);head=r.matrix_world@r.pose.bones['Head'].matrix;hm=np.array(head.inverted());face=ev(bpy.data.objects['Face']);face=face@hm[:3,:3].T+hm[:3,3];faceerr=max(faceerr,float(np.abs(face-refs[f]['face']).max()))
 if propname:
  M=np.array((r.matrix_world@r.pose.bones[hand].matrix).inverted()@bpy.data.objects[propname].matrix_world);griperr=max(griperr,float(np.abs(M-refs[f]['prop']).max()))
 boneerr=max(boneerr,max(abs((p.tail-p.head).length-p.bone.length) for p in r.pose.bones));scaleerr=max(scaleerr,max(abs(x-1) for p in r.pose.bones for x in p.scale))
 if kind=='fall' and f>=24:
  endingerr=max(endingerr,max(float(np.abs(ev(bpy.data.objects[n])-v).max()) for n,v in refs[f]['fall_vertices'].items()))
 footmin=min(footmin,float(ev(bpy.data.objects['Boat'])[:,2].min()))
 if kind!='fall':lower.append(np.array([list(r.pose.bones[n].rotation_quaternion) for n in r.pose.bones.keys() if n.startswith(('thigh_','calf_','foot_','ball_'))]))
lowererr=float(np.max(np.abs(np.array(lower)-lower[0]))) if lower else None
result={'file':file.name,'sha256':hashlib.sha256(file.read_bytes()).hexdigest(),'source_sha256':hashlib.sha256(source.read_bytes()).hexdigest(),'frames':len(refs),'geometry_weights_uv_unchanged':True,'face_relative_to_head_error_m':faceerr,'hand_weapon_relative_matrix_error':griperr,'bone_length_error_m':boneerr,'bone_scale_error':scaleerr,'suspended_leg_rotation_error':lowererr,'original_fall_ending_error_m':endingerr,'minimum_boot_height_m':footmin,'status':'numeric readback; visual review separate'}
(W/f'relaxed-air-{kind}-verification.json').write_text(json.dumps(result,indent=2));print(json.dumps(result),flush=True)
assert faceerr<2e-5 and griperr<2e-5 and boneerr<2e-5 and scaleerr<1e-6
if lowererr is not None:assert lowererr<1e-6

assert endingerr<2e-5
if kind!="fall":assert footmin>.07
