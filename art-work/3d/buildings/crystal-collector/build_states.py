"""Derive damaged and destroyed collectors from the approved working .blend.

Uses the same camera, textures, scale and foot anchor. The working model and
source GLB are never overwritten. Run with Blender --background --python ... .
"""
import bpy
import bmesh
import math
import json
import sys
import numpy as np
from pathlib import Path
from mathutils import Vector, Matrix, Euler
from bpy_extras.object_utils import world_to_camera_view

WORK = Path(__file__).resolve().parent
ROOT = WORK.parents[3]
FRAMES = WORK / 'frames'
REVIEW = ROOT / 'docs/art/battle/crystal-collector/states'
REVIEW.mkdir(parents=True, exist_ok=True)


def solid_material(name, color, kind='solid'):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    mat['kind'] = kind
    bsdf = mat.node_tree.nodes.get('Principled BSDF')
    bsdf.inputs['Base Color'].default_value = (*color, 1)
    bsdf.inputs['Roughness'].default_value = .8
    return mat


def line(name, points, radius, material):
    curve = bpy.data.curves.new(name, 'CURVE')
    curve.dimensions = '3D'
    curve.bevel_depth = radius
    curve.bevel_resolution = 0
    spline = curve.splines.new('POLY')
    spline.points.add(len(points)-1)
    for point, coord in zip(spline.points, points):
        point.co = (*coord, 1)
    obj = bpy.data.objects.new(name, curve)
    bpy.context.scene.collection.objects.link(obj)
    obj.data.materials.append(material)
    return obj


def reset_normals(obj):
    obj.data.update()
    obj.data.normals_split_custom_set([(0,0,0)] * len(obj.data.loops))


def place_piece(obj, xy, floor_z, rotation=(0,0,0), scale=1.0):
    obj.animation_data_clear()
    coords = [obj.matrix_world @ v.co for v in obj.data.vertices]
    center = sum(coords, Vector()) / len(coords)
    turn = rotation if isinstance(rotation, Matrix) else Euler(rotation).to_matrix()
    coords = [turn @ ((v-center)*scale) for v in coords]
    low = min(v.z for v in coords)
    obj.matrix_world = Matrix.Identity(4)
    for vertex, point in zip(obj.data.vertices, coords):
        vertex.co = point + Vector((xy[0],xy[1],floor_z-low))
    obj.hide_render = False
    reset_normals(obj)


# Authored fracture positions in the working model's local coordinate system.
LEAKS = {'pipe': (-.07, 1.34, 2.40), 'glass': (.521*math.cos(-.72), .521*math.sin(-.72), 1.34)}


def damage():
    objects = bpy.data.objects
    dark = solid_material('Pipe crack recessed bronze',(.09,.075,.045))
    edge = solid_material('Glass fractured edge',(.38,.57,.58))
    # Intact silhouette, a short jagged split on the outward-facing pipe wall.
    pipe_crack = [(-.055,1.335,2.59),(-.025,1.32,2.49),(-.09,1.35,2.40),
                  (-.035,1.325,2.29),(-.10,1.36,2.18)]
    line('Split in pipe',pipe_crack,.022,dark)
    line('Pipe split branch',[pipe_crack[2],(-.16,1.385,2.43),(-.21,1.40,2.38)],.014,dark)
    # Fine branching fracture follows the actual cylindrical glass surface.
    def glass_point(angle,z):
        return (.521*math.cos(angle),.521*math.sin(angle),z)
    crack = [(-.80,.70),(-.70,.90),(-.83,1.12),(-.72,1.34),(-.87,1.48),(-.77,1.78)]
    line('Glass main fracture',[glass_point(a,z) for a,z in crack],.019,edge)
    line('Glass branch left',[glass_point(-.72,1.34),glass_point(-1.02,1.42),glass_point(-1.18,1.63)],.012,edge)
    line('Glass branch right',[glass_point(-.83,1.12),glass_point(-.47,1.19),glass_point(-.30,1.09)],.012,edge)
    # One loosened collar segment; the tank stays upright as requested.
    part = objects['brass_0_10']
    for vertex in part.data.vertices:
        vertex.co.z -= .075
        vertex.co.y -= .045
    # The original wheel now hesitates twice per revolution.
    for name in ('brass_0_23','brass_0_24'):
        wheel = objects[name]
        wheel.animation_data_clear()
        for frame,angle in [(1,0),(5,.9),(8,.9),(12,2.7),(16,2.7),(20,4.7),(25,math.tau)]:
            wheel.rotation_euler.x = angle
            wheel.keyframe_insert('rotation_euler',frame=frame)
    objects['Falling crystal 2'].hide_render = True
    piston = objects['brass_1_01']
    piston.animation_data_clear()
    for frame,offset in [(1,0),(7,.055),(11,0),(16,0),(21,.07),(25,0)]:
        piston.location.z = offset
        piston.keyframe_insert('location',frame=frame)
    return LEAKS


def destroy():
    objects = bpy.data.objects
    for obj in objects:
        if obj.type in ('MESH','CURVE'):
            obj.animation_data_clear()
            obj.hide_render = True
    # Familiar foot and broken pump stump keep the wreck identifiable.
    for name in ('stone_0_17','wood_0_03','wood_0_18','brass_0_00','stone_0_22','wood_0_14'):
        objects[name].hide_render = False
    stump = objects['wood_0_14']
    for vertex in stump.data.vertices:
        vertex.co.z = .23 + (vertex.co.z-.23)*.45
    reset_normals(stump)
    base = objects['wood_0_03']
    for vertex in base.data.vertices:
        if vertex.co.x > .28 and vertex.co.y < -.22:
            vertex.co.x += .12
            vertex.co.z += .065
    reset_normals(base)
    # Recover the actual upper elbow as one fallen piece, not a flattened sprite.
    pipe = objects['brass_1_00']
    bm = bmesh.new(); bm.from_mesh(pipe.data)
    bmesh.ops.bisect_plane(bm,geom=list(bm.verts)+list(bm.edges)+list(bm.faces),
        dist=.00001,plane_co=(0,0,2.28),plane_no=(0,0,1),clear_inner=True)
    bm.to_mesh(pipe.data); bm.free()
    points = np.array([tuple(vertex.co) for vertex in pipe.data.vertices])
    _, axes = np.linalg.eigh(np.cov(points.T))
    normal = Vector(axes[:,0].tolist())
    flat = Matrix.Rotation(.45,3,'Z') @ normal.rotation_difference(Vector((0,0,1))).to_matrix()
    place_piece(pipe,(-.30,.87),.20,flat,.85)
    place_piece(objects['brass_0_15'],(.42,.40),.22,(.16,.36,-.15),.88)
    for name,xy,angle in [('brass_0_04',(.80,-.12),.7),
                           ('brass_0_07',(-.70,-.22),-.6),
                           ('brass_0_10',(.18,1.46),1.1)]:
        place_piece(objects[name],xy,.13,(.35,.3,angle),.90)
    place_piece(objects['brass_0_23'],(.55,1.40),.13,(0,math.pi/2,.2),.85)
    # Spilled crystals stay blue, but their emission is switched off.
    for i,(xy,floor_z,angle,scale) in enumerate([
            ((-.15,-.10),.47,0,.48),((.15,.10),.46,.4,.42),
            ((.49,-.40),.13,1.4,.48),((-.60,-.33),.13,1.2,.43)]):
        crystal = objects[f'Stored crystal {i+1}']
        place_piece(crystal,xy,floor_z,(angle,.2,i),scale)
    for mat in bpy.data.materials:
        if mat.get('kind') == 'crystal':
            ns,links = mat.node_tree.nodes,mat.node_tree.links
            bsdf = ns.get('Principled BSDF')
            bsdf.inputs['Emission Strength'].default_value = 0
            source = bsdf.inputs['Base Color'].links[0].from_socket
            dim = ns.new('ShaderNodeMixRGB'); dim.blend_type='MULTIPLY'
            dim.inputs[0].default_value=1; dim.inputs[2].default_value=(.55,.66,.72,1)
            links.new(source,dim.inputs[1]); links.new(dim.outputs[0],bsdf.inputs['Base Color'])


def use_mask_materials():
    masks = {}
    for kind in ('solid','crystal','glass'):
        mat=bpy.data.materials.new('Mask '+kind); mat.use_nodes=True
        ns,links=mat.node_tree.nodes,mat.node_tree.links; ns.clear()
        out=ns.new('ShaderNodeOutputMaterial'); emit=ns.new('ShaderNodeEmission')
        emit.inputs[0].default_value=(1,1,1,1) if kind=='crystal' else (0,0,0,1)
        links.new(emit.outputs[0],out.inputs['Surface'])
        if kind=='glass':
            transparent=ns.new('ShaderNodeBsdfTransparent'); mix=ns.new('ShaderNodeMixShader')
            mix.inputs[0].default_value=.13
            links.new(transparent.outputs[0],mix.inputs[1]); links.new(emit.outputs[0],mix.inputs[2])
            links.new(mix.outputs[0],out.inputs['Surface'])
        masks[kind]=mat
    for obj in bpy.context.scene.objects:
        if obj.type not in ('MESH','CURVE'): continue
        for slot in obj.material_slots:
            kind=slot.material.get('kind','solid')
            slot.material=masks[kind if kind in ('crystal','glass') else 'solid']



def project_pixels(scene, point):
    ndc = world_to_camera_view(scene, scene.camera, Vector(point))
    return [round(ndc.x * 80, 2), round((1.0 - ndc.y) * 96, 2)]


def render_state(state, frames_dir, derive=False):
    source = 'working' if derive else state
    bpy.ops.wm.open_mainfile(filepath=str(WORK/f'collector-{source}.blend'))
    scene = bpy.context.scene
    scene.frame_set(1)
    if derive:
        if state == 'damaged':
            damage()
        else:
            destroy()
        scene.frame_set(1)
    # The same orthographic lens, azimuth and target as the original working model.
    target = Vector((0, .65, 1.6))
    camera = scene.camera
    offset = camera.location - target
    horizontal = Vector((offset.x, offset.y, 0)).normalized()
    elevation = math.asin(18 / 24)
    camera.location = target + offset.length * (horizontal * math.cos(elevation) + Vector((0, 0, math.sin(elevation))))
    camera.rotation_euler = (target - camera.location).to_track_quat('-Z', 'Y').to_euler()
    bpy.context.view_layer.update()
    scene.render.resolution_x, scene.render.resolution_y = 80, 96
    scene.render.resolution_percentage = 100
    meta = {'frame_count': 1 if state == 'destroyed' else 24, 'size': [80, 96],
            'anchor': [round(v) for v in project_pixels(scene, (0, .55, 0))]}
    if state == 'damaged':
        meta['steam_pixels'] = {name: project_pixels(scene, point) for name, point in LEAKS.items()}
    if derive:
        bpy.ops.wm.save_as_mainfile(filepath=str(WORK/f'collector-{state}.blend'))
        scene.render.resolution_x, scene.render.resolution_y = 400, 480
        scene.render.filepath = str(REVIEW/f'{state}-model.png')
        bpy.ops.render.render(write_still=True)
        scene.render.resolution_x, scene.render.resolution_y = 80, 96
    for mask in (False, True):
        layer = state
        if mask:
            use_mask_materials()
            scene.cycles.samples = 16
            scene.cycles.use_denoising = False
            scene.world.node_tree.nodes['Background'].inputs[1].default_value = 0
            layer = 'crystal-mask' if state == 'working' else state + '-mask'
        for i in range(meta['frame_count']):
            scene.frame_set(i + 1)
            scene.render.filepath = str(frames_dir/f'{layer}-{i:02}.png')
            bpy.ops.render.render(write_still=True)
    print('COLLECTOR_STATE_DONE', state, flush=True)
    return meta


if __name__ == '__main__':
    args = sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
    if args and args[0] == '--render-existing':
        output = Path(args[1])
        output.mkdir(parents=True, exist_ok=True)
        metadata = {state: render_state(state, output) for state in ('working','damaged','destroyed')}
        manifest = output / 'projection.json'
    else:
        metadata = {state: render_state(state, FRAMES, derive=True) for state in ('damaged','destroyed')}
        manifest = WORK / 'states-manifest.json'
    manifest.write_text(json.dumps(metadata, indent=2), encoding='utf-8')
    print('COLLECTOR_STATES_OK', json.dumps(metadata), flush=True)
