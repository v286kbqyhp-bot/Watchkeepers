"""Build the approved collector into a textured, animated isometric sprite.

Run with Blender --background --python this_file -- [preview|frames].
The source file is preserved; the derivative has a shorter upper pipe and crystals.
Surface maps are baked from editable Blender material nodes, not AI raster images.
"""
import bpy
import math
import json
import struct
import collections
import pathlib
import random
import sys
from mathutils import Vector
from bpy_extras.object_utils import world_to_camera_view

ROOT = pathlib.Path(__file__).resolve().parents[4]
WORK = pathlib.Path(__file__).resolve().parent
REVIEW = ROOT / 'docs/art/battle/crystal-collector/working'
FRAMES = WORK / 'frames'
TEXTURES = WORK / 'textures'
for folder in (REVIEW, FRAMES, TEXTURES):
    folder.mkdir(parents=True, exist_ok=True)
MODE = sys.argv[-1] if '--' in sys.argv else 'preview'
PIPE_SHORTENING = .65

def compact_pipe_z(z):
    # Shorten the straight riser, keeping both lower joints and the round elbow.
    straight_fraction = max(0.0, min(1.0, (z - 2.40) / .68))
    return z - PIPE_SHORTENING * straight_fraction

bpy.ops.object.select_all(action='SELECT')
bpy.ops.object.delete(use_global=False)
scene = bpy.context.scene
scene.render.engine = 'CYCLES'
scene.cycles.samples = 1
scene.render.film_transparent = True
scene.render.image_settings.file_format = 'PNG'
scene.render.image_settings.color_mode = 'RGBA'
scene.render.image_settings.color_depth = '8'
scene.view_settings.view_transform = 'Standard'
scene.view_settings.look = 'None'
scene.view_settings.exposure = 0
scene.view_settings.gamma = 1
scene.render.fps = 12
scene.frame_start = 1
scene.frame_end = 24

def material(name, dark, light, kind='metal'):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    ns, links = mat.node_tree.nodes, mat.node_tree.links
    bsdf = ns.get('Principled BSDF')
    bsdf.inputs['Roughness'].default_value = .68 if kind != 'glass' else .22
    bsdf.inputs['Metallic'].default_value = .18 if kind == 'metal' else 0
    coord = ns.new('ShaderNodeTexCoord')
    scale = ns.new('ShaderNodeVectorMath'); scale.operation = 'MULTIPLY'
    scale.inputs[1].default_value = (5, 5, .7) if kind == 'wood' else (2.5, 2.5, 2.5)
    links.new(coord.outputs['Generated'], scale.inputs[0])
    noise = ns.new('ShaderNodeTexNoise')
    noise.inputs['Scale'].default_value = 3
    noise.inputs['Detail'].default_value = 1
    noise.inputs['Roughness'].default_value = .4
    links.new(scale.outputs[0], noise.inputs['Vector'])
    ramp = ns.new('ShaderNodeValToRGB')
    ramp.color_ramp.elements[0].position = .18
    ramp.color_ramp.elements[0].color = (*dark, 1)
    ramp.color_ramp.elements[1].position = .85
    ramp.color_ramp.elements[1].color = (*light, 1)
    links.new(noise.outputs['Fac'], ramp.inputs[0])
    if kind == 'wood':
        wave = ns.new('ShaderNodeTexWave'); wave.wave_type = 'BANDS'; wave.bands_direction = 'X'
        wave.inputs['Scale'].default_value = 2.7
        wave.inputs['Distortion'].default_value = 3
        wave.inputs['Detail'].default_value = 1
        links.new(scale.outputs[0], wave.inputs['Vector'])
        mix = ns.new('ShaderNodeMixRGB'); mix.blend_type = 'MULTIPLY'; mix.inputs[0].default_value = .16
        links.new(ramp.outputs[0], mix.inputs[1]); links.new(wave.outputs['Color'], mix.inputs[2])
        color = mix.outputs[0]
    else:
        color = ramp.outputs[0]
    links.new(color, bsdf.inputs['Base Color'])
    if kind == 'glass':
        bsdf.inputs['Alpha'].default_value = .13
        bsdf.inputs['IOR'].default_value = 1.15
        mat.surface_render_method = 'BLENDED'
        mat.use_transparent_shadow = True
    if kind == 'crystal':
        links.new(color, bsdf.inputs['Emission Color'])
        bsdf.inputs['Emission Strength'].default_value = .18
        bsdf.inputs['Roughness'].default_value = .28
    mat['kind'] = kind
    mat['bake_color_node'] = color.node.name
    return mat

materials = {
    'stone': material('Moss-grey dressed stone', (.17,.20,.16), (.29,.31,.25), 'stone'),
    'wood': material('Oiled timber - long grain', (.20,.105,.044), (.40,.255,.105), 'wood'),
    'brass': material('Brushed old brass', (.28,.205,.095), (.48,.37,.19)),
    'iron': material('Dark oxidised iron', (.07,.105,.10), (.15,.21,.19)),
    'glass': material('Clear blue glass', (.30,.55,.58), (.43,.70,.72), 'glass'),
    'crystal': material('Blue crystal', (.025,.23,.34), (.10,.57,.68), 'crystal'),
    'crystal_light': material('Pale crystal facets', (.11,.40,.51), (.32,.74,.78), 'crystal'),
}

raw = (ROOT/'art-library/sources/3d/buildings/crystal-collector/source.glb').read_bytes()
length = struct.unpack_from('<I', raw, 12)[0]
gltf = json.loads(raw[20:20+length]); binary = raw[28+length:]
def accessor(index):
    a = gltf['accessors'][index]; view = gltf['bufferViews'][a['bufferView']]
    count = {'VEC3':3,'VEC2':2,'SCALAR':1}[a['type']]
    code = 'f' if a['componentType'] == 5126 else 'I'
    offset = view.get('byteOffset',0)+a.get('byteOffset',0)
    return [struct.unpack_from('<'+code*count, binary, offset+i*view.get('byteStride',4*count)) for i in range(a['count'])]

objects, gears, pistons, inventory = [], [], [], []
def make_object(name, vertices, faces, mat):
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(vertices, [], faces); mesh.update()
    obj = bpy.data.objects.new(name, mesh); scene.collection.objects.link(obj)
    obj.data.materials.append(mat); objects.append(obj)
    return obj

for mesh_id, mesh in enumerate(gltf['meshes']):
    prim = mesh['primitives'][0]
    vertices = accessor(prim['attributes']['POSITION'])
    normals = accessor(prim['attributes']['NORMAL'])
    indices = [i[0] for i in accessor(prim['indices'])]
    parents = list(range(len(vertices))); welded = {}
    def find(i):
        while parents[i] != i:
            parents[i] = parents[parents[i]]; i = parents[i]
        return i
    def union(a,b): parents[find(a)] = find(b)
    for i, v in enumerate(vertices):
        key = tuple(round(x,4) for x in v)
        if key in welded: union(i,welded[key])
        welded[key] = i
    for i in range(0,len(indices),3):
        union(indices[i],indices[i+1]); union(indices[i],indices[i+2])
    groups = collections.defaultdict(list); triangles = collections.defaultdict(list)
    for i in range(len(vertices)): groups[find(i)].append(i)
    for i in range(0,len(indices),3): triangles[find(indices[i])].append(indices[i:i+3])
    for part, ids in enumerate(groups.values()):
        key = find(ids[0]); vs = [vertices[i] for i in ids]
        lo = [min(v[k] for v in vs) for k in range(3)]; hi = [max(v[k] for v in vs) for k in range(3)]
        # Source's internal filled cylinder (not the outer glass shell).
        liquid = mesh_id == 0 and len(ids) == 576 and hi[2] < 1.4 and lo[2] > .4
        record = {'mesh':mesh_id,'component':part,'vertices':len(ids),'min':lo,'max':hi,'removed_liquid':liquid}
        inventory.append(record)
        if liquid: continue
        kind = 'brass'
        if hi[2] < .24: kind = 'stone'
        elif mesh_id == 1: kind = 'brass'
        elif len(ids) == 18 and hi[2]-lo[2]>1: kind = 'glass'
        elif hi[2]<.49 or (lo[1]>1.9 and hi[2]<.81): kind = 'wood'
        elif hi[2]-lo[2]>.5: kind = 'iron'
        mapping = {old:new for new,old in enumerate(ids)}
        coords = [(v[0]-1.13445,v[1]-.92388,v[2]) for v in vs]
        if mesh_id == 1 and part == 0:
            coords = [(x, y, compact_pipe_z(z)) for x, y, z in coords]
            record['pipe_shortening'] = PIPE_SHORTENING
        faces = [tuple(mapping[i] for i in tri) for tri in triangles[key]]
        obj = make_object(f'{kind}_{mesh_id}_{part:02}',coords,faces,materials[kind])
        obj.data.normals_split_custom_set_from_vertices([normals[i] for i in ids])
        for poly in obj.data.polygons: poly.use_smooth = True
        record['material'] = kind
        if mesh_id == 0 and lo[0]>1.3 and lo[1]>2.2 and hi[2]-lo[2]>.3:
            # Side wheel's shaft runs along source X.
            pivot = Vector((1.37-1.13445,2.485-.92388,.885))
            for v in obj.data.vertices: v.co -= pivot
            obj.location = pivot; gears.append(obj)
        if mesh_id == 1 and hi[2]-lo[2]<.001 and lo[1]>2:
            pistons.append(obj)

def crystal(name, location, width, height, seed):
    rng = random.Random(seed)
    vertices = []
    for z, radius in [(0,.75),(.70,1)]:
        for i in range(6):
            a = i*math.tau/6
            vertices.append((math.cos(a)*width*radius,math.sin(a)*width*radius,height*z))
    vertices.append((width*.19,-width*.10,height))
    faces = [tuple(reversed(range(6)))]
    for i in range(6):
        n = (i+1)%6
        faces += [(i,n,n+6,i+6),(i+6,n+6,12)]
    obj = make_object(name,vertices,faces,materials['crystal'])
    obj.data.materials.append(materials['crystal_light'])
    for i, p in enumerate(obj.data.polygons): p.material_index = 1 if i%4==0 else 0
    obj.location = location
    obj.rotation_euler = (rng.uniform(-.22,.22),rng.uniform(-.22,.22),rng.random()*math.tau)
    return obj

# Individual readable crystals in the cylinder, rather than another opaque blue fill.
for i,(x,y,z,w,h) in enumerate([
    (-.24,.05,.52,.16,.65),(.10,.16,.52,.17,.82),(.24,-.13,.52,.13,.54),
    (-.13,-.22,.53,.14,.76),(.02,-.03,.56,.15,.94),(.28,.20,.52,.10,.48),
    (-.30,-.17,.51,.10,.43)]):
    crystal(f'Stored crystal {i+1}',(x,y,z),w,h,i+10)
feed = [crystal(f'Falling crystal {i+1}',(0,0,1.8),.075,.20,50+i) for i in range(2)]
for obj in gears:
    obj.rotation_euler.x = 0; obj.keyframe_insert('rotation_euler',frame=1)
    obj.rotation_euler.x = math.tau; obj.keyframe_insert('rotation_euler',frame=25)
for obj in pistons:
    base = obj.location.z
    for frame,offset in [(1,0),(7,.12),(13,0),(19,.12),(25,0)]:
        obj.location.z = base+offset; obj.keyframe_insert('location',frame=frame)
for i,obj in enumerate(feed):
    for frame in range(1,26):
        phase = ((frame-1)/24+i*.5)%1
        obj.location = (.10*math.sin(phase*math.tau+i),-.10,1.89-phase*.85)
        size = min(1,phase*12,(1-phase)*12)
        obj.scale = (size,)*3
        obj.keyframe_insert('location',frame=frame); obj.keyframe_insert('scale',frame=frame)
    obj['animation_role'] = 'crystal entering storage, vanishes into the pile'

# Shared UV atlas: persistent actual albedo image baked from editable material graphs.
scene.frame_set(1)
bpy.ops.object.select_all(action='DESELECT')
bake_objects = [o for o in objects if o.data.materials[0]['kind'] != 'glass']
for obj in bake_objects: obj.select_set(True)
bpy.context.view_layer.objects.active = bake_objects[0]
bpy.ops.object.mode_set(mode='EDIT')
bpy.ops.mesh.select_all(action='SELECT')
bpy.ops.uv.smart_project(angle_limit=math.radians(66),island_margin=.018)
bpy.ops.object.mode_set(mode='OBJECT')
atlas = bpy.data.images.new('Collector surface albedo',width=1024,height=1024,alpha=False)
links_saved = []
for mat in materials.values():
    if mat['kind'] == 'glass': continue
    ns, links = mat.node_tree.nodes, mat.node_tree.links
    out = ns.get('Material Output'); bsdf = ns.get('Principled BSDF')
    color_socket = bsdf.inputs['Base Color'].links[0].from_socket
    emit = ns.new('ShaderNodeEmission'); links.new(color_socket,emit.inputs[0]); links.new(emit.outputs[0],out.inputs['Surface'])
    target = ns.new('ShaderNodeTexImage'); target.image = atlas; target.label = 'Baked surface map'; ns.active = target
    links_saved.append((mat,bsdf,out,emit,target))
scene.render.bake.use_clear = True
scene.render.bake.margin = 6
bpy.ops.object.bake(type='EMIT')
atlas.filepath_raw = str(TEXTURES/'collector_albedo.png'); atlas.file_format = 'PNG'; atlas.save()
for mat,bsdf,out,emit,target in links_saved:
    links = mat.node_tree.links
    links.new(bsdf.outputs[0],out.inputs['Surface'])
    mat.node_tree.nodes.remove(emit)
    links.new(target.outputs['Color'],bsdf.inputs['Base Color'])
    if mat['kind'] == 'crystal': links.new(target.outputs['Color'],bsdf.inputs['Emission Color'])
    target.interpolation = 'Linear'
atlas.pack()

# A single camera/light rig is used for both inspection and all game animation frames.
scene.render.engine = 'CYCLES'
scene.cycles.samples = 24
scene.cycles.use_denoising = True
scene.world.use_nodes = True
scene.world.node_tree.nodes['Background'].inputs[0].default_value = (.55,.62,.68,1)
scene.world.node_tree.nodes['Background'].inputs[1].default_value = .45
def area(name,loc,power,size,color):
    data=bpy.data.lights.new(name,'AREA'); data.energy=power; data.shape='DISK'; data.size=size; data.color=color
    obj=bpy.data.objects.new(name,data); scene.collection.objects.link(obj); obj.location=loc
    obj.rotation_euler=(Vector((0,.5,1.4))-obj.location).to_track_quat('-Z','Y').to_euler()
area('Large warm key',(-3,-4,7),420,4,(1,.91,.76))
area('Cool soft fill',(4,1,5),170,3,(.67,.83,1))
area('Soft rear rim',(-2,4,4),140,2,(.79,.91,1))
cam_data=bpy.data.cameras.new('Isometric'); cam=bpy.data.objects.new('Isometric',cam_data)
scene.collection.objects.link(cam); scene.camera=cam
cam_data.type='ORTHO'; cam_data.ortho_scale=5.5
target=Vector((0,.65,1.6)); cam.location=target+Vector((7,-7,math.hypot(7,7)*math.tan(math.asin(18/24))))
cam.rotation_euler=(target-cam.location).to_track_quat('-Z','Y').to_euler()
scene.render.resolution_x=80; scene.render.resolution_y=96; scene.render.resolution_percentage=100
scene.render.film_transparent=True
scene.frame_set(1)
anchor=world_to_camera_view(scene,cam,Vector((0,.55,0)))
manifest={'frame_count':24,'fps':12,'size':[80,96],'anchor':[round(anchor.x*80),round((1-anchor.y)*96)],'frames':'working','crystal_mask':'crystal-mask','pipe_shortening':PIPE_SHORTENING,'source':'Bernardo de Aquino / CC BY 4.0','removed_liquid_components':sum(i['removed_liquid'] for i in inventory)}
(WORK/'manifest.json').write_text(json.dumps(manifest,indent=2),encoding='utf-8')
(WORK/'component-inventory.json').write_text(json.dumps(inventory,indent=2),encoding='utf-8')
bpy.ops.wm.save_as_mainfile(filepath=str(WORK/'collector-working.blend'))
scene.render.resolution_x=400; scene.render.resolution_y=480
scene.render.filepath=str(REVIEW/'textured-model.png'); bpy.ops.render.render(write_still=True)
scene.render.resolution_x=80; scene.render.resolution_y=96
scene.render.filepath=str(REVIEW/'native-size.png'); bpy.ops.render.render(write_still=True)
if MODE=='frames':
    for frame in range(1,25):
        scene.frame_set(frame)
        scene.render.filepath=str(FRAMES/f'working-{frame-1:02}.png')
        bpy.ops.render.render(write_still=True)
        print(f'COLLECTOR_BEAUTY_FRAME {frame}/24', flush=True)

    # A geometry-derived mask keeps opaque front rims in front of the glow.
    # White crystals / black machine / transparent glass, using the same camera
    # and animation frames. No blue-colour key, so metal never becomes a crystal.
    mask_materials = {}
    for kind in ('solid', 'crystal', 'glass'):
        mat = bpy.data.materials.new('Runtime glow mask - ' + kind)
        mat.use_nodes = True
        ns, links = mat.node_tree.nodes, mat.node_tree.links
        ns.clear()
        out = ns.new('ShaderNodeOutputMaterial')
        emit = ns.new('ShaderNodeEmission')
        emit.inputs[0].default_value = (1,1,1,1) if kind == 'crystal' else (0,0,0,1)
        links.new(emit.outputs[0], out.inputs['Surface'])
        if kind == 'glass':
            transparent = ns.new('ShaderNodeBsdfTransparent')
            mix = ns.new('ShaderNodeMixShader'); mix.inputs[0].default_value = .13
            links.new(transparent.outputs[0], mix.inputs[1])
            links.new(emit.outputs[0], mix.inputs[2])
            links.new(mix.outputs[0], out.inputs['Surface'])
        mask_materials[kind] = mat
    for obj in objects:
        for slot in obj.material_slots:
            kind = slot.material['kind']
            slot.material = mask_materials[kind if kind in ('crystal','glass') else 'solid']
    scene.cycles.samples = 16
    scene.cycles.use_denoising = False
    scene.world.node_tree.nodes['Background'].inputs[1].default_value = 0
    for frame in range(1,25):
        scene.frame_set(frame)
        scene.render.filepath=str(FRAMES/f'crystal-mask-{frame-1:02}.png')
        bpy.ops.render.render(write_still=True)
        print(f'COLLECTOR_MASK_FRAME {frame}/24', flush=True)
print('COLLECTOR_BUILD_OK',json.dumps(manifest))
