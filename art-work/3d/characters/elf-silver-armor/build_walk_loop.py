"""Retarget the existing UAL1 Walk_Loop; inspect skin before publishing preview."""
import bpy, json, hashlib, math
from pathlib import Path
from mathutils import Matrix, Vector, Quaternion
import numpy as np

O=Path(__file__).resolve().parent
P=O.parents[3]/'art-work/2d/characters/elf-silver-armor/walk-loop'
P.mkdir(parents=True,exist_ok=True)
bpy.ops.wm.open_mainfile(filepath=str(O/'character-rig-v5.blend'),load_ui=False)
s=bpy.context.scene;s.render.fps=30
src=bpy.data.objects['Quaternius original motion'];src.hide_set(False)
tgt=bpy.data.objects['Elf Quaternius fitted rig']

def smooth_skin(obj, select, iterations):
    """Remove nearest-donor spikes using connected surface neighbours, including UV seams."""
    count=len(obj.data.vertices);ng=len(obj.vertex_groups)
    weights=np.zeros((count,ng));adj=[set() for _ in range(count)]
    for v in obj.data.vertices:
        for g in v.groups:weights[v.index,g.group]=g.weight
    for e in obj.data.edges:
        a,b=e.vertices;adj[a].add(b);adj[b].add(a)
    welded={}
    for v in obj.data.vertices:welded.setdefault(tuple(round(x,5) for x in v.co),[]).append(v.index)
    for ids in welded.values():
        if len(ids)>1:
            neighbours=set().union(*(adj[i] for i in ids),ids)
            for i in ids:adj[i].update(neighbours-{i})
    chosen=[v.index for v in obj.data.vertices if select(v.co)]
    for _ in range(iterations):
        out=weights.copy()
        for i in chosen:
            if adj[i]:out[i]=weights[i]*.5+weights[list(adj[i])].mean(axis=0)*.5
        weights=out
    for i in chosen:
        weights[i]/=weights[i].sum()
        for g in obj.vertex_groups:
            value=float(weights[i,g.index])
            if value>1e-7:g.add([i],value,'REPLACE')
            else:g.remove([i])
    return len(chosen)

# Restrict fixes to gloves and boots; rigid armor and covered torso are unchanged.
skin_repairs={'glove_and_cuff_vertices':smooth_skin(bpy.data.objects['Cloth'],lambda p:abs(p.x)>.39,6),
              'boot_weights_from_corrected_base':True}
rest={b.name:b.matrix_local.copy() for b in src.data.bones}
source=bpy.data.actions['Walk_Loop'];src.animation_data.action=source;src.animation_data.action_slot=source.slots[0]
period=round(source.frame_range[1]-source.frame_range[0])
samples=[]
for f in range(period+1):
    s.frame_set(f);bpy.context.view_layer.update()
    samples.append({b.name:b.matrix.copy() for b in src.pose.bones})
tgt.animation_data_clear();tgt.location=(0,0,0)
action=bpy.data.actions.new('Elf Walk Loop');action.use_fake_user=True
tgt.animation_data_create();tgt.animation_data.action=action
arm_names={n for n in rest if n.startswith(('upperarm','lowerarm','hand','index','middle','ring','pinky','thumb'))}
prev={}
for f,pose in enumerate(samples):
    s.frame_set(f);world={};source_rot={}
    for pb in tgt.pose.bones:
        b=pb.bone;n=pb.name;M=pose[n];q=M.to_quaternion()
        # Walking does not require tightly clenched fists. Retain 35% of the
        # original finger curl, along the original joint axes, for a relaxed hand.
        if n.startswith(('index','middle','ring','pinky','thumb')):
            parent=b.parent.name
            local_rest=rest[parent].to_quaternion().inverted()@rest[n].to_quaternion()
            local_pose=pose[parent].to_quaternion().inverted()@M.to_quaternion()
            delta=local_rest.inverted()@local_pose
            q=source_rot[parent]@local_rest@Quaternion().slerp(delta,.35)
        source_rot[n]=q.copy()
        if n not in arm_names:q=q@rest[n].to_quaternion().inverted()@b.matrix_local.to_quaternion()
        if n=='root':head=M.translation.copy()
        elif n=='pelvis':head=b.head_local+(M.translation-rest[n].translation)*(.94/.9167)
        else:head=(world[b.parent.name]@b.parent.matrix_local.inverted())@b.head_local
        desired=Matrix.Translation(head)@q.to_matrix().to_4x4();world[n]=desired
        kwargs={'parent_matrix':world[b.parent.name],'parent_matrix_local':b.parent.matrix_local} if b.parent else {}
        pb.matrix_basis=b.convert_local_to_pose(desired,b.matrix_local,invert=True,**kwargs)
        pb.rotation_mode='QUATERNION'
        if n in prev:pb.rotation_quaternion.make_compatible(prev[n])
        prev[n]=pb.rotation_quaternion.copy()
        for prop in ['location','rotation_quaternion','scale']:pb.keyframe_insert(data_path=prop,frame=f)
    bpy.context.view_layer.update()
    boots=bpy.data.objects['Boat'].evaluated_get(bpy.context.evaluated_depsgraph_get())
    tgt.location.z-=min((boots.matrix_world@v.co).z for v in boots.data.vertices)
    tgt.keyframe_insert(data_path='location',frame=f)
for layer in action.layers:
    for strip in layer.strips:
        for bag in strip.channelbags:
            for curve in bag.fcurves:
                for key in curve.keyframe_points:key.interpolation='LINEAR'
                curve.modifiers.new('CYCLES')
action.asset_mark();action['source']='Quaternius UAL1 Standard / Walk_Loop'
action['fps']=30;action['period_frames']=period
src.hide_set(True)
for o in s.objects:
    if o.type=='MESH' and not o.get('source_asset'):o.hide_render=True
mount=bpy.data.objects['Independent floating staff'];mount.animation_data_clear()
mount.location=(-.50,-.12,.16);mount.rotation_euler=(0,0,0)
s.camera.location=(2,-6,2.0)
s.camera.rotation_euler=(Vector((0,0,.85))-s.camera.location).to_track_quat('-Z','Y').to_euler()
s.camera.data.ortho_scale=2.05
s.render.resolution_x=512;s.render.resolution_y=512;s.cycles.samples=12;s.cycles.use_denoising=True
s.frame_start=0;s.frame_end=period-1;s.frame_set(0)
s['status']='Walking loop: deformation inspection pending'
bpy.ops.wm.save_as_mainfile(filepath=str(O/'elf-walk-loop.blend'))

# Check actual skin edge deformation, not only whether animation import succeeded.
objects=[o for o in s.objects if o.type=='MESH' and o.get('source_asset')]
baseline={}
for o in objects:
    a=np.array([tuple(v.co) for v in o.data.vertices]);e=np.array([tuple(x.vertices) for x in o.data.edges])
    baseline[o.name]=(e,np.linalg.norm(a[e[:,0]]-a[e[:,1]],axis=1))
frames=[];poses={}
for f in range(period+1):
    s.frame_set(f);dg=bpy.context.evaluated_depsgraph_get();dg.update()
    poses[f]={b.name:(tgt.matrix_world@b.matrix).copy() for b in tgt.pose.bones}
    item={'frame':f,'meshes':{}}
    for o in objects:
        eo=o.evaluated_get(dg);a=np.array([tuple(v.co) for v in eo.data.vertices]);e,base=baseline[o.name]
        lengths=np.linalg.norm(a[e[:,0]]-a[e[:,1]],axis=1);ratio=lengths[base>1e-5]/base[base>1e-5]
        item['meshes'][o.name]={'p99':float(np.percentile(ratio,99)), 'max_extension':float(np.max(lengths-base))}
    frames.append(item)
seam=max(abs(poses[0][n][i][j]-poses[period][n][i][j]) for n in poses[0] for i in range(4) for j in range(4))
report={'fps':30,'period_frames':period,'duration_seconds':period/30,'loop_matrix_seam':seam,'frames':frames,
        'skin_repairs':skin_repairs,'walking_finger_curl_factor':.35,
        'blend_sha256':hashlib.sha256((O/'elf-walk-loop.blend').read_bytes()).hexdigest(),'status':'inspection pending'}
(P/'walk-validation.json').write_text(json.dumps(report,ensure_ascii=False,indent=2)+'\n')
for name,loc in [('front',(2,-6,2.0)),('side',(-5,-1,2.0)),('back',(2,5,2.0))]:
    s.camera.location=loc;s.camera.rotation_euler=(Vector((0,0,.85))-s.camera.location).to_track_quat('-Z','Y').to_euler()
    for f in [0,10,20,30]:
        s.frame_set(f);s.render.filepath=str(P/f'{name}-{f:02d}.png');bpy.ops.render.render(write_still=True)
print('WALK_CHECK',json.dumps({'period_frames':period,'seam':seam,'worst_edges':{o.name:max(x['meshes'][o.name]['max_extension'] for x in frames) for o in objects}}))
