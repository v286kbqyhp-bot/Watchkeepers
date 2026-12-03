"""Reuse previously verified 10% mesh preview, transplant exact newest sword track."""
import bpy,json,hashlib,numpy as np
from pathlib import Path
W=Path(__file__).resolve().parent
src=W/'druid-air-sword-fast-downslash-review.blend';low=W/'druid-reduced-preview.blend'
hashes={p.name:hashlib.sha256(p.read_bytes()).hexdigest() for p in [src,low]}
def meshhash(o):return hashlib.sha256(np.array([v.co[:] for v in o.data.vertices],dtype=np.float32).tobytes()).hexdigest()
def bodyhash(o):
 e=o.evaluated_get(bpy.context.evaluated_depsgraph_get());v=np.empty(len(e.data.vertices)*3,np.float32);e.data.vertices.foreach_get('co',v);return hashlib.sha256(v.tobytes()+np.array(e.matrix_world,dtype=np.float32).tobytes()).hexdigest()
bpy.ops.wm.open_mainfile(filepath=str(src),load_ui=False);s=bpy.context.scene;o=next(o for o in s.objects if o.name.startswith('Fab Claymore'));geo=meshhash(o);track=[]
for f in range(181):s.frame_set(f);track.append(o.matrix_world.copy())
bpy.ops.wm.open_mainfile(filepath=str(low),load_ui=False);s=bpy.data.scenes['02 Druid - Floating sword'];bpy.context.window.scene=s
for sc in list(bpy.data.scenes):
 if sc!=s:bpy.data.scenes.remove(sc)
body=s.objects['Mesh_0'];o=next(o for o in s.objects if o.name.startswith('Fab Claymore'));assert meshhash(o)==geo
baseline={}
for f in range(181):s.frame_set(f);baseline[f]=bodyhash(body)
o.animation_data_clear();o.parent=None;o.rotation_mode='QUATERNION';previous=None
for f,M in enumerate(track):
 s.frame_set(f);o.matrix_world=M
 if previous:o.rotation_quaternion.make_compatible(previous)
 previous=o.rotation_quaternion.copy()
 for path in ['location','rotation_quaternion','scale']:o.keyframe_insert(data_path=path,frame=f)
for l in o.animation_data.action.layers:
 for st in l.strips:
  for bag in st.channelbags:
   for c in bag.fcurves:
    for k in c.keyframe_points:k.interpolation='LINEAR'
    c.modifiers.new('CYCLES')
s.name='Druid - Low memory fast sword';s.frame_start=0;s.frame_end=179;s.render.fps=30;s.sync_mode='FRAME_DROP';s.timeline_markers.clear()
for label,f in [('Ready',0),('Forward hold',31),('Fast chop',82),('Impact -45 degrees',87),('Slow recovery',93),('Ready',145)]:s.timeline_markers.new(label,frame=f)
s['source_sword_sha256']=hashes[src.name];s['preview_mesh_source_sha256']=hashes[low.name];s['status']='Low memory author review, pending approval'
s['review_frames']=[0,31,82,84,87,93,115,145];s['review_center']=(-.1,-.45,1.1);s['review_scale']=3.2
s.frame_set(0);bpy.ops.outliner.orphans_purge(do_recursive=True)
output=W/'druid-air-sword-fast-low-memory-review.blend';bpy.ops.wm.save_as_mainfile(filepath=str(output),compress=True)
bpy.ops.wm.open_mainfile(filepath=str(output),load_ui=False);s=bpy.context.scene;body=s.objects['Mesh_0'];o=next(o for o in s.objects if o.name.startswith('Fab Claymore'));error=0
for f in range(181):
 s.frame_set(f);assert bodyhash(body)==baseline[f],f;error=max(error,float(np.max(np.abs(np.array(o.matrix_world)-np.array(track[f])))))
assert error<1e-6
for p in [src,low]:assert hashlib.sha256(p.read_bytes()).hexdigest()==hashes[p.name]
report={'file':output.name,'sha256':hashlib.sha256(output.read_bytes()).hexdigest(),'sources':hashes,'body_matches_existing_reduced_preview_all_181_frames':True,'sword_world_matrix_error_vs_latest':error,'body_vertices':len(body.data.vertices),'body_faces':len(body.data.polygons),'shape_keys':len(body.data.shape_keys.key_blocks),'file_bytes':output.stat().st_size,'images':[{'name':im.name,'size':list(im.size)} for im in bpy.data.images if im.has_data],'status':'Saved readback verified, awaiting native performance check and author review'}
(W/'fast-sword-low-memory-check.json').write_text(json.dumps(report,indent=2));print(json.dumps(report,indent=2))
