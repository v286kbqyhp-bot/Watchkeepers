"""Restore anatomical thigh weights; let the skirt follow legs instead of pinning trousers.

Source geometry, materials and proportions are unchanged. The old V4 file is retained.
"""
import bpy, json
from pathlib import Path
from mathutils import Matrix, Vector
from mathutils.kdtree import KDTree
from mathutils.bvhtree import BVHTree
import numpy as np
O=Path(__file__).resolve().parent;R=O.parents[3]
bpy.ops.wm.open_mainfile(filepath=str(O/'hold-cast-v4.blend'),load_ui=False)
s=bpy.context.scene;tgt=bpy.data.objects['Elf Quaternius fitted rig'];cloth=bpy.data.objects['Cloth']
old=set(s.objects)
bpy.ops.import_scene.gltf(filepath=str(R/'art-library/sources/3d/animations/quaternius-ual1-standard/original/Unreal-Godot/UAL1_Standard.glb'))
new=set(s.objects)-old;source=next(o for o in new if o.type=='ARMATURE');donor=next(o for o in new if o.type=='MESH')
transforms={b.name:tgt.data.bones[b.name].matrix_local@Matrix.Scale(tgt.data.bones[b.name].length/b.length,4)@b.matrix_local.inverted() for b in source.data.bones}
kd=KDTree(len(donor.data.vertices));donor_weights=[]
allowed={'pelvis','spine_01','spine_02','spine_03','thigh_l','thigh_r','calf_l','calf_r','foot_l','foot_r','ball_l','ball_r'}
for v in donor.data.vertices:
    w={donor.vertex_groups[g.group].name:g.weight for g in v.groups if g.weight>1e-7};total=sum(w.values())
    p=sum(((transforms[n]@(donor.matrix_world@v.co))*(value/total) for n,value in w.items()),Vector((0,0,0)))
    donor_weights.append(w)
    if max(w,key=w.get) in allowed:kd.insert(p,v.index)
kd.balance()
ids=list(range(len(cloth.data.vertices)))
def root(i):
    while ids[i]!=i:ids[i]=ids[ids[i]];i=ids[i]
    return i
for e in cloth.data.edges:
    a,b=map(root,e.vertices);ids[a]=b
components={}
for v in cloth.data.vertices:components.setdefault(root(v.index),[]).append(v.index)
pants=set(next(v for v in components.values() if max(cloth.data.vertices[i].co.z for i in v)<1.01))
tunic=set(next(v for v in components.values() if min(cloth.data.vertices[i].co.x for i in v)<0<max(cloth.data.vertices[i].co.x for i in v) and max(cloth.data.vertices[i].co.z for i in v)>1.3))
def smooth(a,b,x):
    t=max(0,min(1,(x-a)/(b-a)));return t*t*(3-2*t)
changed=[]
for v in cloth.data.vertices:
    central_tunic=v.index in tunic and ((abs(v.co.x)<.23 and v.co.z<1.12) or (abs(v.co.x)<.32 and v.co.z<1.0))
    if v.index not in pants and not central_tunic:continue
    w={};total=0
    for point,index,d in kd.find_n(v.co,4):
        factor=1/max(d,.0001)**3;total+=factor
        for bone,value in donor_weights[index].items():
            if bone in allowed:w[bone]=w.get(bone,0)+value*factor
    w={n:value/total for n,value in w.items()}
    # Only the material directly covered by rigid waist/torso armor shares its transform.
    # Unlike V4, thigh fabric is never immobilized to hide skirt intersections.
    cover=smooth(.96,1.08,v.co.z)
    w={n:value*(1-cover) for n,value in w.items()};w['spine_03']=w.get('spine_03',0)+cover
    for g in cloth.vertex_groups:g.remove([v.index])
    total=sum(w.values())
    for name,value in w.items():
        if value>1e-7:
            g=cloth.vertex_groups.get(name) or cloth.vertex_groups.new(name=name);g.add([v.index],value/total,'REPLACE')
    changed.append(v.index)

def smooth_weights(obj, chosen, iterations):
    weights=np.zeros((len(obj.data.vertices),len(obj.vertex_groups)));adj=[set() for _ in obj.data.vertices]
    for v in obj.data.vertices:
        for g in v.groups:weights[v.index,g.group]=g.weight
    for e in obj.data.edges:
        a,b=e.vertices;adj[a].add(b);adj[b].add(a)
    weld={}
    for v in obj.data.vertices:weld.setdefault(tuple(round(x,5) for x in v.co),[]).append(v.index)
    for group in weld.values():
        neighbours=set().union(*(adj[i] for i in group),group)
        for i in group:adj[i].update(neighbours-{i})
    for _ in range(iterations):
        out=weights.copy()
        for i in chosen:
            if adj[i]:out[i]=.5*weights[i]+.5*weights[list(adj[i])].mean(axis=0)
        weights=out
    for i in chosen:
        weights[i]/=weights[i].sum()
        for g in obj.vertex_groups:
            value=float(weights[i,g.index])
            if value>1e-7:g.add([i],value,'REPLACE')
            else:g.remove([i])
smooth_weights(cloth,changed,6)
# Keep the outer skirt on the same deformation field as the actual trousers.
# Transfer through the closest trouser triangle, not independently from a different body.
cloth.data.calc_loop_triangles()
triangles=[tuple(t.vertices) for t in cloth.data.loop_triangles if all(i in pants for i in t.vertices)]
surface=BVHTree.FromPolygons([v.co for v in cloth.data.vertices],triangles,all_triangles=True)
skin=np.zeros((len(cloth.data.vertices),len(cloth.vertex_groups)))
for v in cloth.data.vertices:
    for g in v.groups:skin[v.index,g.group]=g.weight
skirt_count=0
for i in tunic:
    v=cloth.data.vertices[i]
    if abs(v.co.x)>=.32 or v.co.z>=1.08:continue
    point,normal,index,distance=surface.find_nearest(v.co)
    a,b,c=(cloth.data.vertices[j].co for j in triangles[index])
    v0=b-a;v1=c-a;v2=point-a
    d00=v0.dot(v0);d01=v0.dot(v1);d11=v1.dot(v1);d20=v2.dot(v0);d21=v2.dot(v1)
    den=d00*d11-d01*d01
    if abs(den)<1e-15:continue
    beta=(d11*d20-d01*d21)/den;gamma=(d00*d21-d01*d20)/den
    bary=np.maximum([1-beta-gamma,beta,gamma],0);bary/=bary.sum()
    projected=sum((skin[j]*factor for j,factor in zip(triangles[index],bary)),np.zeros(skin.shape[1]))
    blend=1-smooth(.99,1.08,v.co.z)
    w=skin[i]*(1-blend)+projected*blend;w/=w.sum()
    for g in cloth.vertex_groups:
        value=float(w[g.index])
        if value>1e-7:g.add([i],value,'REPLACE')
        else:g.remove([i])
    skirt_count+=1
boots=bpy.data.objects['Boat'];smooth_weights(boots,list(range(len(boots.data.vertices))),8)
boots['leg_weights_smoothed']=True
for obj in new:bpy.data.objects.remove(obj,do_unlink=True)
tgt.animation_data_clear();tgt.location=(0,0,0)
for b in tgt.pose.bones:b.matrix_basis=Matrix.Identity(4)
s['status']='V5 leg binding under inspection; removes V4 thigh-to-pelvis override'
s.frame_set(0)
bpy.ops.wm.save_as_mainfile(filepath=str(O/'character-rig-v5.blend'))
(O/'leg-binding-changes.json').write_text(json.dumps({'base':'hold-cast-v4.blend','output':'character-rig-v5.blend','changed_cloth_vertices':len(changed),'pants_vertices':len(pants),'skirt_weights_transferred_from_trousers':skirt_count,'mesh_geometry_changed':False,'status':'requires walking and casting visual verification'},indent=2)+'\n')
print('LEG_BINDING_RESTORED',len(changed),'cloth vertices')
