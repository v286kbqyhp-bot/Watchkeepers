"""Use repository hammer on each approved sword track; no body-action edits."""
import bpy,json,hashlib,sys,numpy as np
from pathlib import Path
from mathutils import Matrix,Vector
W=Path(__file__).resolve().parent;R=W.parents[3];C=R/'art-work/3d/characters';kind=sys.argv[sys.argv.index('--')+1]
files={
 'elf-ground':C/'elf-silver-armor/elf-sword-lower-armor-review.blend',
 'elf-air':C/'elf-silver-armor/elf-relaxed-air-sword-review.blend',
 'druid-ground':C/'sylveraeth/druid-ground-sword-fast-downslash-review.blend',
 'druid-air':C/'sylveraeth/druid-air-sword-fast-low-memory-review.blend',
 'eirvanna-ground':C/'eirvanna/eirvanna-ground-sword-fast-downslash-review.blend',
 'eirvanna-air':C/'eirvanna/eirvanna-air-sword-fast-downslash-review.blend'}
source=files[kind];bpy.ops.wm.open_mainfile(filepath=str(source),load_ui=False);s=bpy.context.scene
for sc in list(bpy.data.scenes):
 if sc!=s:bpy.data.scenes.remove(sc)
sword=next(o for o in s.objects if o.name.startswith('Fab Claymore'));body=[o for o in s.objects if o.type=='MESH' and o!=sword and not o.name.startswith('QA')]
def geohash():
 h=hashlib.sha256();dg=bpy.context.evaluated_depsgraph_get()
 for o in body:
  e=o.evaluated_get(dg);v=np.empty(len(e.data.vertices)*3,np.float32);e.data.vertices.foreach_get('co',v);h.update(v.tobytes());h.update(np.array(e.matrix_world,np.float32).tobytes())
 return h.hexdigest()
frames=list(range(s.frame_start,s.frame_end+2));checks=[frames[0],frames[len(frames)//2],frames[-1]];expected={};track=[]
for f in frames:
 s.frame_set(f);track.append(sword.matrix_world.copy())
 if f in checks:expected[f]=geohash()
raw=R/'art-library/sources/3d/weapons/hammer_02/historic_medieval_weapon_hammer_metal_worn_02_uh1gddpfa_mid.glb';before=set(bpy.data.objects);bpy.ops.import_scene.gltf(filepath=str(raw));added=set(bpy.data.objects)-before;hammer=next(o for o in added if o.type=='MESH');hammer.name='Fab hammer 02 - '+kind;hammer.parent=None;hammer.rotation_mode='QUATERNION'
# Both scanned assets use centimeter local meshes. Align shaft and strike plane at grip.
sp=Vector((-36.5 if kind.startswith('elf') else -38,0,1.8));hp=Vector((0,0,-26));A=Matrix(((0,0,1,0),(1,0,0,0),(0,1,0,0),(0,0,0,1)));offset=Matrix.Translation(sp)@A@Matrix.Translation(-hp);prev=None;maxerr=0
for f,M in zip(frames,track):
 s.frame_set(f);hammer.matrix_world=M@offset
 if prev:hammer.rotation_quaternion.make_compatible(prev)
 prev=hammer.rotation_quaternion.copy()
 for path in ['location','rotation_quaternion','scale']:hammer.keyframe_insert(path,frame=f)
 maxerr=max(maxerr,((hammer.matrix_world@hp)-(M@sp)).length)
sword.hide_render=True;sword.hide_set(True)
for layer in hammer.animation_data.action.layers:
 for strip in layer.strips:
  for bag in strip.channelbags:
   for fc in bag.fcurves:
    for k in fc.keyframe_points:k.interpolation='LINEAR'
hammer.animation_data.action.name=kind+' hammer - exact sword grip track'
for f in checks:s.frame_set(f);assert geohash()==expected[f],f
for im in bpy.data.images:
 if im.size[0]>1024:im.scale(1024,1024)
 if im.size[0]>0:im.pack()
for m in hammer.data.materials:
 if m.use_nodes:
  bs=next((n for n in m.node_tree.nodes if n.type=='BSDF_PRINCIPLED'),None)
  if bs and bs.inputs['Base Color'].links:m.node_tree.nodes.active=bs.inputs['Base Color'].links[0].from_node
s.name=kind.replace('elf','Elf')+' - Hammer attack';s.render.engine='BLENDER_WORKBENCH';s.display.shading.color_type='TEXTURE';s.display.shading.show_shadows=False;s.sync_mode='FRAME_DROP';s['status']='Existing hammer and sword motion adaptation; pending visual QA and author review';s.frame_set(s.frame_start)
if kind.startswith('elf'):
 s.render.engine='BLENDER_EEVEE'
 for area in bpy.context.screen.areas:
  if area.type=='VIEW_3D':area.spaces.active.shading.type='MATERIAL';area.spaces.active.shading.use_scene_lights=False;area.spaces.active.shading.use_scene_world=False
bpy.ops.outliner.orphans_purge(do_recursive=True);file=W/(kind+'-hammer-low-memory-review.blend');bpy.ops.wm.save_as_mainfile(filepath=str(file),compress=True)
(W/(kind+'-build.json')).write_text(json.dumps({'file':file.name,'sha256':hashlib.sha256(file.read_bytes()).hexdigest(),'source':str(source.relative_to(R)),'source_sha256':hashlib.sha256(source.read_bytes()).hexdigest(),'hammer_source':str(raw.relative_to(R)),'hammer_source_sha256':hashlib.sha256(raw.read_bytes()).hexdigest(),'max_grip_track_error_m':maxerr,'body_evaluated_geometry_unchanged_frames':checks,'fps':s.render.fps,'range':[s.frame_start,s.frame_end],'status':'pending QA and native review'},indent=2))
