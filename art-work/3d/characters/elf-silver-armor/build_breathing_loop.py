"""Reuse the complete approved UAL1 casting idle instead of freezing its first pose.

Keeps V4 meshes, materials and skinning. Produces a standalone looping Action
and an example with two idle cycles between the original enter and shoot clips.
"""
import bpy, json, hashlib
from pathlib import Path
from mathutils import Matrix, Vector

O=Path(__file__).resolve().parent
P=O.parents[3]/'art-work/2d/characters/elf-silver-armor/breathing-loop-v5'
P.mkdir(parents=True,exist_ok=True)
bpy.ops.wm.open_mainfile(filepath=str(O/'character-rig-v5.blend'),load_ui=False)
s=bpy.context.scene;s.render.fps=30
src=bpy.data.objects['Quaternius original motion'];src.hide_set(False)
tgt=bpy.data.objects['Elf Quaternius fitted rig']
rest={b.name:b.matrix_local.copy() for b in src.data.bones}
arm_names={n for n in rest if n.startswith(('upperarm','lowerarm','hand','index','middle','ring','pinky','thumb'))}
cache={}
for name in ['Idle_Loop','Spell_Simple_Enter','Spell_Simple_Idle_Loop','Spell_Simple_Shoot','Spell_Simple_Exit']:
    a=bpy.data.actions[name];src.animation_data.action=a;src.animation_data.action_slot=a.slots[0]
    for f in range(round(a.frame_range[1])+1):
        s.frame_set(f);bpy.context.view_layer.update()
        cache[name,f]={b.name:b.matrix.copy() for b in src.pose.bones}

def channels(action):
    for layer in action.layers:
        for strip in layer.strips:
            for bag in strip.channelbags:
                yield from bag.fcurves

def bake(name,sequence,cyclic=False):
    tgt.animation_data_clear();tgt.location=(0,0,0)
    action=bpy.data.actions.new(name);action.use_fake_user=True
    tgt.animation_data_create();tgt.animation_data.action=action
    prev={};positions=[]
    for f,(phase,clip,sf) in enumerate(sequence):
        s.frame_set(f);world={};pose=cache[clip,sf]
        for pb in tgt.pose.bones:
            b=pb.bone;n=pb.name;M=pose[n];q=M.to_quaternion()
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
        bpy.context.view_layer.update()
        positions.append({n:list(tgt.matrix_world@tgt.pose.bones[n].head) for n in ['pelvis','spine_03','Head','hand_l','hand_r']})
    for curve in channels(action):
        for key in curve.keyframe_points:key.interpolation='LINEAR'
        if cyclic:curve.modifiers.new('CYCLES')
    action.asset_mark()
    return action,positions

loop_seq=[('hold','Spell_Simple_Idle_Loop',f) for f in range(64)]
loop,loop_positions=bake('Elf Spell Breathing Loop',loop_seq,True)
loop['period_frames']=63;loop['fps']=30;loop['duration_seconds']=2.1
loop['source']='Quaternius UAL1 Standard / Spell_Simple_Idle_Loop'
loop['notes']='Keys 0 and 63 coincide; play frames 0–62, or repeat the 0–63 Action in NLA.'
sequence=[('idle','Idle_Loop',f) for f in range(15)]
sequence += [('reach','Spell_Simple_Enter',f) for f in range(17)]
hold_start=len(sequence)
sequence += [('hold','Spell_Simple_Idle_Loop',f%63) for f in range(126)]
release_start=len(sequence)
sequence += [('release','Spell_Simple_Shoot',f) for f in range(16)]
recover_start=len(sequence)
sequence += [('recover','Spell_Simple_Exit',f) for f in range(14)]
idle_start=len(sequence)
sequence += [('idle','Idle_Loop',f) for f in range(15)]
full,full_positions=bake('Elf Cast with Two Breathing Loops',sequence)
src.hide_set(True)

# The independent staff follows the same previous path with an extended hold.
mount=bpy.data.objects['Independent floating staff'];mount.animation_data_clear()
def smooth(a,b,x):
    t=max(0,min(1,(x-a)/(b-a)));return t*t*(3-2*t)
for f,(phase,clip,sf) in enumerate(sequence):
    t=0 if f<15 else smooth(15,32,f) if f<32 else 1 if f<recover_start else 1-smooth(recover_start,idle_start,f) if f<idle_start else 0
    mount.location=Vector((-.50,-.12,.16)).lerp(Vector((-.28,-.72,.12)),t)
    mount.rotation_euler=(0,0,0)
    if phase=='release':
        import math
        mount.rotation_euler.x=math.radians(5)*math.sin(math.pi*sf/15)
    mount.keyframe_insert(data_path='location',frame=f);mount.keyframe_insert(data_path='rotation_euler',frame=f)
staff_action=mount.animation_data.action;staff_action.use_fake_user=True

# Exact body poses may share rendered loop frames in the combined preview.
reuse_error=max((Vector(full_positions[hold_start+i][n])-Vector(loop_positions[i%63][n])).length
               for i in range(126) for n in loop_positions[0])
seam=max((Vector(loop_positions[0][n])-Vector(loop_positions[63][n])).length for n in loop_positions[0])
amplitude={n:[max(p[n][a] for p in loop_positions)-min(p[n][a] for p in loop_positions) for a in range(3)] for n in loop_positions[0]}
assert seam<1e-5,('loop seam',seam)
assert reuse_error<1e-5,('loop reuse differs',reuse_error)
assert amplitude['Head'][2]>.001,'Expected source breathing motion, not a frozen frame'

s.camera.location=(2,-6,2.0)
s.camera.rotation_euler=(Vector((0,-.1,.85))-s.camera.location).to_track_quat('-Z','Y').to_euler()
s.camera.data.ortho_scale=1.95
s.render.resolution_x=480;s.render.resolution_y=480;s.cycles.samples=12;s.cycles.use_denoising=True
s['status']='V5 leg binding review with breathing loop; full visual acceptance pending'
s.frame_start=0;s.frame_end=len(sequence)-1;s.frame_set(hold_start+15)
bpy.ops.wm.save_as_mainfile(filepath=str(O/'cast-breathing-preview.blend'))
tgt.animation_data.action=loop;tgt.animation_data.action_slot=loop.slots[0]
mount.animation_data_clear();mount.location=(-.28,-.72,.12);mount.rotation_euler=(0,0,0)
s.frame_start=0;s.frame_end=62;s.frame_set(0)
bpy.ops.wm.save_as_mainfile(filepath=str(O/'spell-breathing-loop.blend'))
report={'fps':30,'period_frames':63,'duration_seconds':2.1,'example_cycles':2,'example_hold_seconds':4.2,
        'hold_start':hold_start,'release_start':release_start,'loop_seam_joint_distance':seam,
        'loop_reuse_joint_distance':reuse_error,'joint_xyz_range':amplitude,
        'full_sequence':[{'phase':phase,'clip':clip,'source_frame':sf} for phase,clip,sf in sequence],
        'files':{n:hashlib.sha256((O/n).read_bytes()).hexdigest() for n in ['cast-breathing-preview.blend','spell-breathing-loop.blend']},
        'status':'Timing reviewed separately from unresolved V4 skinning; no FX or Godot integration'}
(P/'loop-validation.json').write_text(json.dumps(report,ensure_ascii=False,indent=2)+'\n')
print('BREATHING_LOOP',json.dumps({k:report[k] for k in ['duration_seconds','example_hold_seconds','loop_seam_joint_distance','loop_reuse_joint_distance','joint_xyz_range']}))
