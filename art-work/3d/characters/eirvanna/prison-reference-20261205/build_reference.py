import bpy, math, json, numpy as np
from pathlib import Path
from mathutils import Vector,Matrix,Quaternion
W=Path(__file__).resolve().parent
bpy.ops.wm.open_mainfile(filepath=str(W.parent/'eirvanna-walk-body-trial.blend'),load_ui=False)
s=bpy.context.scene; s.name='White robe - prison seated reference'
body=bpy.data.objects['Mesh_0']; rig=bpy.data.objects['eirvanna fitted rig']
rig.animation_data_clear();rig.location=(0,0,0)
for b in rig.pose.bones:b.matrix_basis.identity()
body.animation_data_clear()
s.frame_set(0)
# Pose existing armature; preserve original head, facial mesh and costume design.
rest={b.name:b.matrix_local.copy() for b in rig.data.bones}
rot={'pelvis':(0,0,0),'spine_01':(8,0,0),'spine_02':(9,0,0),'spine_03':(7,0,0),'neck_01':(-6,0,0),'Head':(-5,0,-4)}
world={}
for b in rig.data.bones:
 pb=rig.pose.bones[b.name]
 par=b.parent
 inherited=world[par.name]@rest[par.name].inverted()@rest[b.name] if par else rest[b.name].copy()
 if b.name=='pelvis':inherited.translation+=Vector((0,0,-.60))
 if b.name in rot:
  q=Quaternion((1,0,0),math.radians(rot[b.name][0]))
  inherited=Matrix.Translation(inherited.translation)@q.to_matrix().to_4x4()@inherited.to_quaternion().to_matrix().to_4x4()
 world[b.name]=inherited
 kw={'parent_matrix':world[par.name],'parent_matrix_local':rest[par.name]} if par else {}
 pb.matrix_basis=b.convert_local_to_pose(inherited,b.matrix_local,invert=True,**kw)
bpy.context.view_layer.update()
# Use source geometry for the draped seated skirt. Face and upper body stay rig-driven.
ev=body.evaluated_get(bpy.context.evaluated_depsgraph_get());mesh=bpy.data.meshes.new_from_object(ev)
orig=np.empty(len(body.data.vertices)*3,np.float32);body.data.vertices.foreach_get('co',orig);orig=orig.reshape(-1,3)
p=np.empty(len(mesh.vertices)*3,np.float32);mesh.vertices.foreach_get('co',p);p=p.reshape(-1,3)
def sm(a,b,x):t=np.clip((x-a)/(b-a),0,1);return t*t*(3-2*t)
z=orig[:,2];t=np.clip(z/.95,0,1)
# Folded robe pools around the seated hips instead of crushing all cloth to one plane.
cloth=orig.copy(); cloth[:,0]=.15+(orig[:,0]-.15)*(1.35-.35*t)
cloth[:,1]=orig[:,1]-.30*(1-t)+.08*np.sin(t*math.pi)
cloth[:,2]=.018+.34*t + (orig[:,1]+.06)*.05*(1-t)
cloth[:,2]=np.maximum(cloth[:,2],.012)
w=(1-sm(.79,1.02,z))[:,None];p=p*(1-w)+cloth*w
mesh.vertices.foreach_set('co',p.flatten());mesh.update()
body.modifiers.clear();body.data=mesh;body.parent=None;body.matrix_world=Matrix.Identity(4)
# Editable source-derived seated shape, kept in its own .blend.
body.name='White robe - seated pose';rig.hide_render=True;rig.hide_set(True)
for ob in s.objects:
 if ob.type=='ARMATURE':ob.hide_render=True;ob.hide_set(True)
cam=s.camera;cam.location=(.15,-5,1.0);target=Vector((.15,-.12,.65));cam.rotation_euler=(target-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.type='ORTHO';cam.data.ortho_scale=1.65
s.render.engine='CYCLES';s.cycles.samples=24;s.cycles.use_denoising=True
s.render.resolution_x=900;s.render.resolution_y=1000;s.render.resolution_percentage=100
s.world.color=(.18,.18,.18)
for ob in s.objects:
 if ob.type=='LIGHT':ob.data.energy={'Key':180,'Fill':75,'Rim':120}.get(ob.name,100)
s.view_settings.view_transform='AgX';s.render.image_settings.file_format='PNG';s.render.filepath=str(W/'pose-front-draft.png')
bpy.ops.wm.save_as_mainfile(filepath=str(W/'white-robe-prison-pose.blend'),compress=True)
bpy.ops.render.render(write_still=True)
print('POSE_DRAFT_READY',flush=True)
