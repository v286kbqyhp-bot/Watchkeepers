import bpy,json,hashlib,numpy as np,math
from pathlib import Path
from mathutils import Vector
W=Path(__file__).resolve().parent;file=W/'druid-floating-attacks-review.blend';bpy.ops.wm.open_mainfile(filepath=str(file),load_ui=False);s=bpy.data.scenes['01 Druid - Floating staff'];bpy.context.window.scene=s;body=bpy.data.objects['Mesh_0'];rig=bpy.data.objects['Druid shared casting rig'];mod=next(m for m in body.modifiers if m.type=='ARMATURE');dg=bpy.context.evaluated_depsgraph_get()
def coords(o,evaluated=False):
 m=o.evaluated_get(bpy.context.evaluated_depsgraph_get()).data if evaluated else o.data;a=np.empty(len(m.vertices)*3,np.float32);m.vertices.foreach_get('co',a);return a.reshape(-1,3)
v=coords(body);geomhash=hashlib.sha256(v.tobytes()).hexdigest();assert geomhash==json.loads((W/'common-cast-build.json').read_text())['raw_geometry_sha256']
rootidx=body.vertex_groups['root'].index;fixed=np.array([any(g.group==rootidx and g.weight>.99999 for g in p.groups) for p in body.data.vertices]);outside=0.;limb=0.;scale=0.;poses=[];lengths={b.name:b.length for b in rig.data.bones}
for f in range(181):
 s.frame_set(f);bpy.context.view_layer.update();poses.append({p.name:p.matrix.copy() for p in rig.pose.bones})
 for p in rig.pose.bones:limb=max(limb,abs((p.tail-p.head).length-lengths[p.name]));scale=max(scale,max(abs(x-1) for x in p.scale))
 if f in [0,31,65,95,100,124,180]:
  a=coords(body,True);mod.show_viewport=False;bpy.context.view_layer.update();b=coords(body,True);mod.show_viewport=True;bpy.context.view_layer.update();outside=max(outside,float(np.abs(a[fixed]-b[fixed]).max()))
seam=max(float(np.abs(np.array(poses[0][n])-np.array(poses[-1][n])).max()) for n in poses[0]);steps={str(f):max(min((a:=poses[f-1][n].to_quaternion().rotation_difference(poses[f][n].to_quaternion()).angle),2*math.pi-a) for n in poses[0]) for f in [15,31,32,94,95,110,111,124,125,180]}
# Same actual body and rig objects are linked into all scenes: no divergent pose copies.
shared=all(sc.objects.get(body.name)==body and sc.objects.get(rig.name)==rig for sc in bpy.data.scenes);assert shared
weaponseams={};bounds={};string_errors=[]
for kind in ['staff','sword','bow']:
 sc=next(sc for sc in bpy.data.scenes if sc.name.endswith('Floating '+kind));bpy.context.window.scene=sc
 names={'staff':'Independent floating staff','sword':'Fab Claymore - right hand review','bow':'Kevin bow - elf grip'};o=sc.objects[names[kind]];mats=[];max_y=-1e9
 for f in range(181):
  sc.frame_set(f);bpy.context.view_layer.update();mats.append(np.array(o.matrix_world))
  if kind=='sword':
   q=coords(o);m=np.array(o.matrix_world);max_y=max(max_y,float((q@m[:3,:3].T+m[:3,3])[:,1].max()))
  if kind=='bow':
   curve=sc.objects['Bowstring - tips and nocking point'];nock=o.matrix_world@o.pose.bones['B-nockPoint'].head;mid=Vector(curve.data.splines[0].points[1].co[:3]);string_errors.append((mid-nock).length)
 weaponseams[kind]=float(np.abs(mats[0]-mats[-1]).max())
 if kind=='sword':bounds[kind]={'maximum_y_over_all_frames':max_y}
assert outside<1e-5 and limb<1e-5 and scale<1e-5 and seam<1e-5
report={'sha256':hashlib.sha256(file.read_bytes()).hexdigest(),'raw_geometry_sha256':geomhash,'shared_body_and_action_all_scenes':shared,'fixed_region_vertices':int(fixed.sum()),'fixed_region_max_difference_from_approved_secondary_motion_m':outside,'bone_length_error_m':limb,'bone_scale_error':scale,'body_loop_seam':seam,'transition_rotation_steps_rad':steps,'weapon_loop_seams':weaponseams,'weapon_bounds':bounds,'bow_string_nock_max_error_m':max(string_errors),'status':'Numerical checks only; visual inspection and author review separate.'}
(W/'floating-attacks-readback.json').write_text(json.dumps(report,indent=2));print(json.dumps(report,indent=2))
