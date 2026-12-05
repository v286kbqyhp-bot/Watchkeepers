import bpy,bmesh,math,numpy as np,json,hashlib
from pathlib import Path
from mathutils import Vector
W=Path(__file__).resolve().parent
bpy.ops.wm.open_mainfile(filepath=str(W/'white-robe-prison-pose.blend'),load_ui=False)
s=bpy.context.scene;body=bpy.data.objects['White robe - seated pose']
# Store wear as an editable mesh attribute, using original material and UVs.
mesh=body.data;attr=mesh.attributes.new('Prison garment wear','FLOAT','POINT')
for i,v in enumerate(mesh.vertices):
 x,y,z=v.co
 # Only lower garment and trailing cloth. Facial texture is left untouched.
 hem=max(0,min(1,(.39-z)/.32))
 patch=(math.sin(x*21+y*7)+math.sin(y*19-x*9)+2)/4
 attr.data[i].value=hem*(.26+.26*patch)
for slot in body.material_slots:
 mat=slot.material.copy();slot.material=mat;mat.name='Original white robe - prison dust'
 tree=mat.node_tree;bs=next(n for n in tree.nodes if n.type=='BSDF_PRINCIPLED');sock=bs.inputs['Base Color'];links=list(sock.links)
 if links:
  color=links[0].from_socket;tree.links.remove(links[0]);mix=tree.nodes.new('ShaderNodeMixRGB');mix.blend_type='MIX';mix.inputs[2].default_value=(.14,.105,.07,1)
  wear=tree.nodes.new('ShaderNodeAttribute');wear.attribute_name='Prison garment wear';tree.links.new(wear.outputs['Fac'],mix.inputs[0]);tree.links.new(color,mix.inputs[1]);tree.links.new(mix.outputs[0],sock)
# Open several narrow tears along the existing lowest cloth edge; no replacement mesh.
bm=bmesh.new();bm.from_mesh(mesh);remove=[]
for f in bm.faces:
 c=f.calc_center_median();x,y,z=c
 cuts=[(-.29,.035,.105),(.40,.028,.085),(.65,.025,.07)]
 edge=max([max(0,1-abs(x-a)/w)*h for a,w,h in cuts])
 if y<-.15 and z<.024+edge:remove.append(f)
bmesh.ops.delete(bm,geom=remove,context='FACES');bm.to_mesh(mesh);bm.free();mesh.update()
# Original studio ground is retained only as a neutral drawing-reference surface.
s.cycles.samples=48;s.render.resolution_x=1200;s.render.resolution_y=1400
s.camera.data.ortho_scale=1.78
views={'front':(.15,-5,.98),'front-left':(-3,-5,1.1),'left':(-5,0,.95),'right':(5,0,.95),'back':(.15,5,.98),'back-right':(3,5,1.1)}
records=[]
for name,pos in views.items():
 s.camera.location=pos;s.camera.rotation_euler=(Vector((.15,-.12,.63))-s.camera.location).to_track_quat('-Z','Y').to_euler()
 if name=='front':s.render.resolution_x=1200;s.render.resolution_y=1400
 else:s.render.resolution_x=600;s.render.resolution_y=700
 s.render.filepath=str(W/f'white-robe-{name}.png');bpy.ops.render.render(write_still=True);records.append({'view':name,'path':s.render.filepath})
s.camera.location=views['front'];s.camera.rotation_euler=(Vector((.15,-.12,.63))-s.camera.location).to_track_quat('-Z','Y').to_euler();s.render.resolution_x=1200;s.render.resolution_y=1400
s.frame_start=s.frame_end=1;s.frame_set(1)
for screen in bpy.data.screens:
 for a in screen.areas:
  if a.type=='VIEW_3D':a.spaces.active.region_3d.view_perspective='CAMERA';a.spaces.active.shading.type='MATERIAL';a.spaces.active.overlay.show_overlays=False
bpy.ops.wm.save_as_mainfile(filepath=str(W/'white-robe-prison-reference.blend'),compress=True)
(W/'render-record.json').write_text(json.dumps({'source':'../eirvanna-walk-body-trial.blend','source_sha256':hashlib.sha256((W.parent/'eirvanna-walk-body-trial.blend').read_bytes()).hexdigest(),'blender':bpy.app.version_string,'views':records,'removed_hem_faces':len(remove),'note':'Static drawing reference. Existing mesh/texture adapted, lower garment drape reshaped; no new hidden legs, no game integration.'},indent=2))
print('REFERENCE_READY',flush=True)
