import bpy,numpy as np,json,hashlib,sys
from pathlib import Path
W=Path(__file__).resolve().parent;sys.path.insert(0,str(W));from secondary_fields import fields
file=W/'druid-breath-hair-review.blend';bpy.ops.wm.open_mainfile(filepath=str(file),load_ui=False)
o=bpy.data.objects['Mesh_0'];v=np.empty(len(o.data.vertices)*3,np.float32);o.data.vertices.foreach_get('co',v);v=v.reshape(-1,3)
breath,modes,hair,chest,r=fields(v);s=bpy.data.scenes['01 Druid - Hover idle'];bpy.context.window.scene=s
records={}
def geometry(f,obj=o):
 s.frame_set(f);bpy.context.view_layer.update();ev=obj.evaluated_get(bpy.context.evaluated_depsgraph_get());a=np.empty(v.size,np.float32);ev.data.vertices.foreach_get('co',a);return a.reshape(-1,3)
g0=geometry(0).copy();g1=geometry(1).copy();g89=geometry(89).copy();g90=geometry(90).copy();g91=geometry(91).copy()
assert np.max(np.abs(g0-g90))<1e-6 and np.max(np.abs(g1-g91))<1e-6
max_scalp=0;max_leg=0
for f in range(90):
 g=geometry(f);bv=o.data.shape_keys.key_blocks['Breath - ribs and shoulder lift'].value
 max_scalp=max(max_scalp,float(np.max(np.abs((g-v-breath*bv)[r<=1.25]))));max_leg=max(max_leg,float(np.max(np.abs((g-v)[v[:,2]<.94]))))
assert max_scalp<3e-7 and max_leg==0
records={'sha256':hashlib.sha256(file.read_bytes()).hexdigest(),'original_basis_sha256':hashlib.sha256(v.tobytes()).hexdigest(),'all_90_frames_checked':True,'loop_0_90_max_m':float(np.max(np.abs(g0-g90))),'loop_1_91_max_m':float(np.max(np.abs(g1-g91))),'seam_step_max_m':float(np.linalg.norm(g90-g89,axis=1).max()),'scalp_hair_relative_motion_max_m':max_scalp,'legs_local_motion_max_m':max_leg}
s=bpy.data.scenes['02 Druid - Hover idle and move'];bpy.context.window.scene=s;mov=bpy.data.objects['SYLVERAETH original pose - moving']
assert mov.data==o.data
records['idle_and_movement_share_deformation']=True
for f in [0,89,90,91,179,180,181,269,270,271,359,360]:
 g=geometry(f,mov);assert np.all(np.isfinite(g))
records['moving_preview_transitions_checked']=True
(W/'secondary-saved-readback.json').write_text(json.dumps(records,indent=2));print(json.dumps(records),flush=True)
