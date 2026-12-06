"""Bake the goblin's released bow into its existing carry pose. Source blends stay read-only."""
import hashlib

import bpy


def fit_recovery(scene, source_dir, settings):
    idle_path = source_dir / settings["file"]
    if hashlib.sha256(idle_path.read_bytes()).hexdigest() != settings["sha256"]:
        raise ValueError(f"Archer carry source changed: {idle_path}")
    body = scene.objects["rafa-durand-goblin fitted rig"]
    bow = scene.objects["Kevin bow - goblin grip"]
    string = scene.objects["Bowstring - tips and nocking point"].data.splines[0]
    with bpy.data.libraries.load(str(idle_path)) as (_, library):
        library.scenes = [settings["scene"]]
    idle = library.scenes[0]
    bpy.context.window.scene = idle
    idle.frame_set(0)
    idle_rig = next(obj for obj in idle.objects if obj.name.startswith(body.name))
    idle_pose = {bone.name: bone.matrix.copy() for bone in idle_rig.pose.bones}

    bpy.context.window.scene = scene
    # The idle source carries the bow and string from shot frame zero, relative to hand_l.
    def grip():
        return body.matrix_world @ body.pose.bones["hand_l"].matrix

    def bow_pose(frame):
        scene.frame_set(frame)
        return (grip().inverted() @ bow.matrix_world,
                [bow.matrix_world.inverted() @ p.co.to_3d() for p in string.points],
                {b.name: b.matrix_basis.copy() for b in bow.pose.bones})

    start = settings["from_frame"]
    end = settings["to_frame"]
    idle_bow, idle_string, idle_limbs = bow_pose(0)
    shot_bow, shot_string, shot_limbs = bow_pose(start)
    transforms = []
    for bone in body.pose.bones:
        parent = bone.parent
        parents = dict(parent_matrix=idle_pose[parent.name],
                       parent_matrix_local=parent.bone.matrix_local) if parent else {}
        # The shot rig has refitted shoulders. Transfer the actual carry pose to its rest bones.
        target = bone.bone.convert_local_to_pose(idle_pose[bone.name], bone.bone.matrix_local,
                                                  invert=True, **parents)
        transforms.append((bone, bone.matrix_basis.copy(), target))
    transforms.extend((b, shot_limbs[b.name], idle_limbs[b.name]) for b in bow.pose.bones)

    for frame in range(start, end + 1):
        scene.frame_set(frame)
        t = (frame - start) / (end - start)
        weight = t * t * (3 - 2 * t)
        for bone, first, last in transforms:
            bone.matrix_basis = first.lerp(last, weight)
            for channel in ("location", "rotation_quaternion", "scale"):
                bone.keyframe_insert(data_path=channel, frame=frame)
        bpy.context.view_layer.update()
        bow.matrix_world = grip() @ shot_bow.lerp(idle_bow, weight)
        for channel in ("location", "rotation_quaternion", "scale"):
            bow.keyframe_insert(data_path=channel, frame=frame)
        for point, first, last in zip(string.points, shot_string, idle_string):
            point.co = (*(bow.matrix_world @ first.lerp(last, weight)), 1)
            point.keyframe_insert(data_path="co", frame=frame)
