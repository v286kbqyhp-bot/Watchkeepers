"""Author-directed floating sword: vertical ready, forward downslash, -45 finish.
Preserves existing character geometry/actions and original files.
"""
import bpy, math, json, hashlib, sys
import numpy as np
from pathlib import Path
from mathutils import Vector,Matrix
W=Path(__file__).resolve().parent
kind=sys.argv[sys.argv.index('--')+1]
source=W/'eirvanna-actions-volume-fixed-review.blend'
bpy.ops.wm.open_mainfile(filepath=str(source),load_ui=False)
s=next(s for s in bpy.data.scenes if s.name.endswith(('Floating sword' if kind=='air' else 'Ground sword')));bpy.context.window.scene=s
for other in list(bpy.data.scenes):
 if other!=s:bpy.data.scenes.remove(other)
s.frame_set(0);root=next(o for o in s.objects if o.name.startswith('Fab Claymore'))
body=[o for o in s.objects if o.type=='MESH' and o!=root and not o.name.startswith('QA')]
def geometry():
 h=hashlib.sha256()
 for o in body:
  e=o.evaluated_get(bpy.context.evaluated_depsgraph_get());v=np.empty(len(e.data.vertices)*3,np.float32);e.data.vertices.foreach_get('co',v);h.update(v.tobytes());h.update(np.array(e.matrix_world,dtype=np.float32).tobytes())
 return h.hexdigest()
expected={}
for f in range(181):s.frame_set(f);expected[f]=geometry()
s.frame_set(0);offset=root.parent.matrix_world.translation.copy() if root.parent else Vector((0,0,0));scale=root.matrix_world.to_scale().copy();raw=hashlib.sha256(np.array([v.co[:] for v in root.data.vertices],dtype=np.float32).tobytes()).hexdigest()
root.parent=None;root.matrix_parent_inverse=Matrix.Identity(4);root.animation_data_clear();root.rotation_mode='QUATERNION'
pivot=Vector((-38,0,1.8))
# angle measured above forward horizontal, world forward = -Y.
points=[(0,90,(-.50,-.78,1.12)),(15,90,(-.50,-.78,1.12)),(31,75,(-.12,-1.05,1.30)),(69,75,(-.12,-1.05,1.30)),(82,75,(-.12,-1.05,1.30)),(87,-45,(-.12,-1.38,1.18)),(93,-45,(-.12,-1.38,1.18)),(145,90,(-.50,-.78,1.12)),(180,90,(-.50,-.78,1.12))]
def pose(f):
 for a,b in zip(points,points[1:]):
  if a[0]<=f<=b[0]:
   t=(f-a[0])/(b[0]-a[0]);t=t*t*(3-2*t);return a[1]+(b[1]-a[1])*t,Vector(a[2]).lerp(Vector(b[2]),t)+offset
 raise ValueError(f)
prev=None
for f in range(181):
 s.frame_set(f);ang,grip=pose(f);x=Vector((0,-math.cos(math.radians(ang)),math.sin(math.radians(ang))));y=Vector((0,math.sin(math.radians(ang)),math.cos(math.radians(ang))));z=x.cross(y);R=Matrix((x,y,z)).transposed().to_4x4();root.matrix_world=Matrix.Translation(grip)@R@Matrix.Diagonal((*scale,1))@Matrix.Translation(-pivot)
 if prev:root.rotation_quaternion.make_compatible(prev)
 prev=root.rotation_quaternion.copy()
 for prop in ['location','rotation_quaternion','scale']:root.keyframe_insert(data_path=prop,frame=f)
a=root.animation_data.action;a.name='White robe sword - vertical ready forward downslash 45 degree finish'
for l in a.layers:
 for st in l.strips:
  for bag in st.channelbags:
   for c in bag.fcurves:
    for k in c.keyframe_points:k.interpolation='LINEAR'
    c.modifiers.new('CYCLES')
s.name='White robe - '+('Flying' if kind=='air' else 'Ground')+' sword downslash';s.frame_start=0;s.frame_end=179;s.render.fps=30
s.timeline_markers.clear()
for name,f in [('Vertical ready 90',0),('Forward reach',31),('Fast downslash starts',82),('Forward down 45 impact',87),('Slow recovery starts',93),('Recovered',145)]:s.timeline_markers.new(name,frame=f)
s['review_frames']=[0,31,80,82,84,87,93,115,145,179];s['review_continuous_range']=[0,179];s['review_center']=(-.1,-.45,1.1);s['review_scale']=3.2;s['status']='Author corrected floating sword; pending review'
s.camera.location=(3.6,-7,2.7);s.camera.rotation_euler=(Vector(s['review_center'])-s.camera.location).to_track_quat('-Z','Y').to_euler();s.camera.data.ortho_scale=3.2
records=[];mats=[];v=np.array([v.co[:] for v in root.data.vertices]);angle_error=0.;edge_plane_error=0.;body_match=True;minz=999.;maxy=-999.
for f in range(181):
 s.frame_set(f);bpy.context.view_layer.update();body_match &= geometry()==expected[f];M=root.matrix_world.copy();mats.append(np.array(M));d=(M.to_3x3()@Vector((1,0,0))).normalized();angle=math.degrees(math.atan2(d.z,-d.y));edge_plane_error=max(edge_plane_error,abs((M.to_3x3()@Vector((0,1,0))).normalized().x));wanted,grip=pose(f);angle_error=max(angle_error,abs(angle-wanted));world=v@np.array(M)[:3,:3].T+np.array(M)[:3,3];minz=min(minz,float(world[:,2].min()));maxy=max(maxy,float(world[:,1].max()))
 if f in s['review_frames']:records.append({'frame':f,'angle_deg':angle,'grip_world':list(M@pivot),'minimum_z':float(world[:,2].min())})
assert body_match,'Character changed'
assert angle_error<.001 and edge_plane_error<1e-6 and minz>0 and maxy<-.5
assert np.max(abs(mats[0]-mats[-1]))<1e-6
s.render.engine='BLENDER_WORKBENCH';s.display.shading.color_type='TEXTURE';s.display.shading.show_shadows=False
for im in bpy.data.images:
 if im.size[0]>1024:im.scale(1024,1024)
 if im.size[0]>0:im.pack()
bpy.ops.outliner.orphans_purge(do_recursive=True)
s.frame_set(0);out=W/f'eirvanna-{kind}-sword-fast-downslash-review.blend';bpy.ops.wm.save_as_mainfile(filepath=str(out),compress=True)
report={'source':source.name,'source_sha256':hashlib.sha256(source.read_bytes()).hexdigest(),'file':out.name,'sha256':hashlib.sha256(out.read_bytes()).hexdigest(),'body_geometry_world_unchanged_all_181_frames':body_match,'sword_mesh_sha256':raw,'scale':list(scale),'angle_error_deg':angle_error,'blade_width_axis_out_of_vertical_cut_plane':edge_plane_error,'minimum_sword_z':minz,'maximum_sword_y':maxy,'loop_matrix_error':float(np.max(abs(mats[0]-mats[-1]))),'key_frames':records,'status':'Numerically checked, visual review pending'}
(W/f'{kind}-sword-fast-downslash-check.json').write_text(json.dumps(report,indent=2));print(json.dumps(report,indent=2))
