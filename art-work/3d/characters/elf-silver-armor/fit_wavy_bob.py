"""Fit user-selected DarkNik bob to existing head; preserve source mesh/shader and body actions."""
import bpy,math,json,hashlib
from pathlib import Path
from mathutils import Matrix,Vector
O=Path(__file__).resolve().parent;ROOT=O.parents[3]
SRC=ROOT/'art-library/sources/3d/hair/darknik-wavy-bob/original'
OUT=ROOT/'art-work/2d/characters/elf-silver-armor/wavy-bob';OUT.mkdir(parents=True,exist_ok=True)
bpy.ops.wm.open_mainfile(filepath=str(O/'elf-motion-review-front-staff.blend'),load_ui=False)
with bpy.data.libraries.load(str(SRC/'HairV.blend'),link=False) as (a,b):b.objects=['Hair']
hair=b.objects[0];hair.name='DarkNik Wavy Bob'
# Source mannequin and our head both face -Y. Match scalp height and width, keep silhouette.
fit=Matrix.Translation((0,0,1.603))@Matrix.Scale(.085,4)
hair.data=hair.data.copy();hair.data.transform(fit@hair.matrix_basis);hair.matrix_world=Matrix.Identity(4)
# Give the elf's rear scalp clearance without stretching the frontal bangs.
for v in hair.data.vertices:
 v.co.y += .005 + .18*max(0,v.co.y)
 # Front fringe clearance: keep the forehead below, not through, the hair cards.
 if v.co.y < 0:
  v.co.y -= .012 * min(1.0, -v.co.y/.045)
 v.co.x *= 1.035
# Original source object has mirrored transform; correct winding after baking it.
import bmesh
bm=bmesh.new();bm.from_mesh(hair.data);bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces));bm.to_mesh(hair.data);bm.free()
hair['source_asset']='darknik-wavy-bob';hair['review_status']='First selected hairstyle fitting draft'
texfix=[]
for m in hair.data.materials:
 m.name='DarkNik Hair - original shader'
 for n in m.node_tree.nodes:
  if n.type=='TEX_IMAGE' and n.image:
   old=Path(n.image.filepath.replace('\\','/')).name
   name=old.replace('_2.png','.png')
   p=SRC/'textures'/name
   if not p.exists():raise FileNotFoundError(p)
   n.image.filepath=str(p);n.image.reload();texfix.append([old,name])
 # Restore the selected red preview variant: _2 maps are absent from the package.
 # Keep the author's transparency/gloss/diffuse/tangent shader; feed its color input
 # from the supplied diffuse map, instead of the purple diagnostic specular map.
 nt=m.node_tree;group=next(n for n in nt.nodes if n.type=='GROUP')
 diff=next(n for n in nt.nodes if n.type=='TEX_IMAGE' and 'Diffuse' in n.image.name)
 tint=nt.nodes.new('ShaderNodeHueSaturation');tint.name='Selected red preview variant'
 tint.inputs['Hue'].default_value=.43;tint.inputs['Saturation'].default_value=1.6;tint.inputs['Value'].default_value=.6
 nt.links.new(diff.outputs['Color'],tint.inputs['Color'])
 for socket in group.inputs:
  if socket.name=='Color2':nt.links.new(tint.outputs['Color'],socket)
 for n in nt.nodes:
  if n.type=='TEX_IMAGE' and ('Normal' in n.image.name or 'Alpha' in n.image.name):n.image.colorspace_settings.name='Non-Color'
 for n in group.node_tree.nodes:
  if n.type=='NORMAL_MAP':n.inputs['Strength'].default_value=1
 # Original shader/alpha links retained, not replaced with opaque material.
 m.surface_render_method='DITHERED'
for si,s in enumerate(list(bpy.data.scenes)):
 if not s.name.startswith(('01 Walk','02 Staff')):continue
 if bpy.context.window:bpy.context.window.scene=s
 rig=next(o for o in s.objects if o.type=='ARMATURE' and o.name.startswith('Elf Quaternius fitted rig'))
 oldhair=next(o for o in s.objects if o.type=='MESH' and o.name.split('.')[0]=='Hair')
 oldhair.hide_render=True;oldhair.hide_set(True);oldhair['review_hidden_reason']='Replaced only in this hair review file; source retained'
 h=hair if si==0 else hair.copy()
 s.collection.objects.link(h)
 h.parent=rig;h.matrix_parent_inverse=Matrix.Identity(4)
 h.location=(0,0,0)
 for mod in list(h.modifiers):h.modifiers.remove(mod)
 h.vertex_groups.clear();g=h.vertex_groups.new(name='Head');g.add(list(range(len(h.data.vertices))),1,'REPLACE')
 mod=h.modifiers.new('Follow existing Head bone','ARMATURE');mod.object=rig
 s['review_show_staff']=s.name.startswith('02')
 s['hair_review']='DarkNik wavy bob first fitting. Original red ponytail hidden, body/staff unchanged.'
s=bpy.data.scenes['02 Staff attack'];bpy.context.window.scene=s
s.frame_set(0);bpy.context.view_layer.update()
# Close-up default view for judging hair and ears; full character remains editable.
target=Vector((0,-.01,1.45));s.camera.location=(2,-4,1.92);s.camera.rotation_euler=(target-s.camera.location).to_track_quat('-Z','Y').to_euler();s.camera.data.ortho_scale=.72
for screen in bpy.data.screens:
 for a in screen.areas:
  if a.type=='VIEW_3D':
   v=a.spaces.active;v.shading.type='MATERIAL';v.overlay.show_overlays=False;v.region_3d.view_perspective='ORTHO';v.region_3d.view_rotation=s.camera.rotation_euler.to_quaternion();v.region_3d.view_location=target;v.region_3d.view_distance=1.05
s.render.resolution_x=768;s.render.resolution_y=768;s.render.resolution_percentage=100;s.cycles.samples=24;s.cycles.use_denoising=True
s.render.film_transparent=False
for i in bpy.data.images:
 if i.source=='FILE' and i.filepath and i.has_data:
  try:i.filepath=bpy.path.relpath(bpy.path.abspath(i.filepath),start=str(O))
  except:pass
bpy.ops.wm.save_as_mainfile(filepath=str(O/'elf-wavy-bob-review.blend'))
report={'file':'elf-wavy-bob-review.blend','source':'DarkNik HairV.blend','fit_scale':.085,'fit_offset':[0,0,1.603],'rear_scalp_clearance':{'offset_y':.005,'positive_y_scale':1.18,'front_clearance':.012,'width_scale':1.035},'textures':texfix,'body_animation_modified':False,'hair_motion':'100 percent Head bone; no independent dynamics','status':'fitting review, not approved'}
(OUT/'fitting.json').write_text(json.dumps(report,ensure_ascii=False,indent=2)+'\n')
for view,loc in [('front',(0,-4,1.58)),('threequarter',(2,-4,1.82)),('side',(-4,-.1,1.65)),('back',(0,4,1.65)),('back-top',(0,4,4.5))]:
 s.frame_set(0);s.camera.location=loc;s.camera.rotation_euler=(target-s.camera.location).to_track_quat('-Z','Y').to_euler();s.render.filepath=str(OUT/(view+'.png'));bpy.ops.render.render(write_still=True)
