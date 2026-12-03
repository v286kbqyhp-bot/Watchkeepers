import bpy,json,math
from pathlib import Path
from mathutils import Vector,Matrix
R=Path(__file__).resolve().parents[4]
items={'sylveraeth':R/'art-library/sources/3d/characters/sylveraeth/original/source/SYLVERAETH  The Autumn Soulkeeper.glb','eirvanna':R/'art-library/sources/3d/characters/eirvanna/original/source/EIRVANNA  The Ivory Frost Oracle.glb','rafa-durand-goblin':R/'art-library/sources/3d/characters/rafa-durand-goblin/original/source/GOBLIN rigging_REST_POSE.fbx'}
for name,path in items.items():
 bpy.ops.wm.open_mainfile(filepath=str(R/'art-work/3d/characters/elf-silver-armor/elf-hit-review.blend'),load_ui=False)
 s=bpy.context.scene;s.name=name+' binding inspection'
 for ob in list(bpy.data.objects):
  if ob.type not in {'CAMERA','LIGHT'}:bpy.data.objects.remove(ob,do_unlink=True)
 before=set(bpy.data.objects)
 if path.suffix=='.fbx':bpy.ops.import_scene.fbx(filepath=str(path))
 else:bpy.ops.import_scene.gltf(filepath=str(path))
 obs=list(set(bpy.data.objects)-before);meshes=[o for o in obs if o.type=='MESH']
 # Apply import basis into derived mesh, retain exact original shapes/materials.
 for ob in meshes:
  ob.data.transform(ob.matrix_world);ob.parent=None;ob.matrix_world=Matrix.Identity(4)
 points=[ob.matrix_world@Vector(c) for ob in meshes for c in ob.bound_box]
 lo=Vector(tuple(min(v[i] for v in points) for i in range(3)));hi=Vector(tuple(max(v[i] for v in points) for i in range(3)))
 factor=1.85/(hi.z-lo.z);T=Matrix.Scale(factor,4)@Matrix.Translation(Vector((-(lo.x+hi.x)/2,-(lo.y+hi.y)/2,-lo.z)))
 for ob in meshes:ob.data.transform(T);ob['source_asset']=name
 report={'source':str(path.relative_to(R)),'original_bounds':[list(lo),list(hi)],'normalization_scale':factor,'objects':[{'name':o.name,'type':o.type,'vertices':len(o.data.vertices) if o.type=='MESH' else None,'bones':len(o.data.bones) if o.type=='ARMATURE' else None,'materials':[m.name for m in o.data.materials] if o.type=='MESH' else None} for o in obs]}
 out=R/'art-work/2d/characters'/name/'binding';out.mkdir(parents=True,exist_ok=True)
 work=R/'art-work/3d/characters'/name;work.mkdir(parents=True,exist_ok=True)
 s.frame_start=0;s.frame_end=60;s.frame_set(0);s.render.resolution_x=640;s.render.resolution_y=640;s.cycles.samples=12;s.cycles.use_denoising=True
 for label,loc in [('front',(0,-6,1.0)),('side',(-6,0,1.0)),('back',(0,6,1.0))]:
  s.camera.location=loc;s.camera.rotation_euler=(Vector((0,0,.95))-s.camera.location).to_track_quat('-Z','Y').to_euler();s.camera.data.ortho_scale=2.25
  s.render.filepath=str(out/(label+'-source.png'));bpy.ops.render.render(write_still=True)
 for img in bpy.data.images:
  if img.source=='FILE' and not img.packed_file and Path(bpy.path.abspath(img.filepath)).is_file():img.pack()
 bpy.data.orphans_purge(do_local_ids=True,do_linked_ids=False,do_recursive=True)
 bpy.ops.wm.save_as_mainfile(filepath=str(work/'binding-intake.blend'),compress=True)
 (work/'binding-inspection.json').write_text(json.dumps(report,ensure_ascii=False,indent=2)+'\n')
 print('INSPECTED',name,json.dumps(report),flush=True)
