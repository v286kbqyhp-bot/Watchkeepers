"""Inspect the existing retarget and repair covered torso skin without changing assets.

V3 is a binding diagnostic, not an approved final animation. Source V2 is retained.
"""
import bpy, json, hashlib, sys
from pathlib import Path
from mathutils import Vector
import numpy as np

O = Path(__file__).resolve().parent
R = O.parents[3]
P = R / 'art-work/2d/characters/elf-silver-armor/skin-review-v3'
P.mkdir(parents=True, exist_ok=True)
bpy.ops.wm.open_mainfile(filepath=str(O / 'hold-cast-v2.blend'), load_ui=False)
s = bpy.context.scene
rig = bpy.data.objects['Elf Quaternius fitted rig']
cloth = bpy.data.objects['Cloth']

def smooth(a, b, x):
    t = max(0, min(1, (x-a)/(b-a)))
    return t*t*(3-2*t)

# Connected components distinguish sleeves/tunic from separate gloves and trousers.
parents = list(range(len(cloth.data.vertices)))
def root(i):
    while parents[i] != i:
        parents[i] = parents[parents[i]]
        i = parents[i]
    return i
for e in cloth.data.edges:
    a,b = map(root, e.vertices)
    parents[a] = b
components = {}
for v in cloth.data.vertices:
    components.setdefault(root(v.index), []).append(v.index)
tunic = next(ids for ids in components.values()
             if min(cloth.data.vertices[i].co.x for i in ids) < 0
             < max(cloth.data.vertices[i].co.x for i in ids)
             and max(cloth.data.vertices[i].co.z for i in ids) > 1.3)
changed = 0
for i in tunic:
    v = cloth.data.vertices[i]
    # Cloth covered by the rigid cuirass must share its transform. Blend toward
    # the sleeve outside the torso; preserve original geometry and sleeve motion.
    blend = (1-smooth(.14, .22, abs(v.co.x))) * smooth(1.08, 1.12, v.co.z)
    if blend <= 0:
        continue
    old = {cloth.vertex_groups[g.group].name:g.weight for g in v.groups}
    w = {n:value*(1-blend) for n,value in old.items()}
    w['spine_03'] = w.get('spine_03', 0) + blend
    for group in cloth.vertex_groups:
        group.remove([i])
    total = sum(w.values())
    for name, value in w.items():
        if value > 1e-7:
            vg = cloth.vertex_groups.get(name) or cloth.vertex_groups.new(name=name)
            vg.add([i], value/total, 'REPLACE')
    changed += 1

# No FX added while the body is under review. Keep independent staff editable.
gem = bpy.data.objects['05 | FLOATING CUT GEM']
nt = gem.data.materials[0].node_tree
nt.animation_data_clear()
nt.nodes['Principled BSDF'].inputs['Emission Strength'].default_value = 1.3
s['status'] = 'V3 binding diagnostic; animation and visual acceptance pending'
s.render.resolution_x = 512
s.render.resolution_y = 512
s.render.resolution_percentage = 100
s.cycles.samples = 16
s.cycles.use_denoising = True
s.frame_set(60)
bpy.ops.wm.save_as_mainfile(filepath=str(O / 'skin-review-v3.blend'))

# Measure actual deformation and source clip boundaries to guide inspection.
objects = [o for o in s.objects if o.type == 'MESH' and o.get('source_asset')]
baselines = {}
for obj in objects:
    coords = np.array([tuple(v.co) for v in obj.data.vertices])
    edges = np.array([tuple(e.vertices) for e in obj.data.edges])
    lengths = np.linalg.norm(coords[edges[:,0]]-coords[edges[:,1]],axis=1)
    baselines[obj.name] = (edges,lengths)
report = {'changed_tunic_vertices':changed,'frames':[], 'status':'diagnostic, not visual approval'}
previous = None
for f in range(152):
    s.frame_set(f)
    dg = bpy.context.evaluated_depsgraph_get()
    dg.update()
    heads = {b.name: b.head.copy() for b in rig.pose.bones}
    item = {'frame':f,'max_joint_step':max((heads[n]-previous[n]).length for n in heads) if previous else 0}
    previous = heads
    if f in [0,15,24,31,32,60,106,107,110,122,123,136,137,151]:
        item['mesh_edge_ratio'] = {}
        for obj in objects:
            eo = obj.evaluated_get(dg)
            coords = np.array([tuple(v.co) for v in eo.data.vertices])
            edges,base = baselines[obj.name]
            current = np.linalg.norm(coords[edges[:,0]]-coords[edges[:,1]],axis=1)
            ratio = current[base>1e-5]/base[base>1e-5]
            item['mesh_edge_ratio'][obj.name] = {'p01':float(np.percentile(ratio,1)), 'p99':float(np.percentile(ratio,99)), 'max':float(np.max(ratio))}
    report['frames'].append(item)
report['blend_sha256'] = hashlib.sha256((O/'skin-review-v3.blend').read_bytes()).hexdigest()
(P/'binding-audit.json').write_text(json.dumps(report,ensure_ascii=False,indent=2)+'\n')

# Inspect the held pose from front, side and back before a continuous render.
for name,loc in [('front',(2,-6,2.0)),('back',(2,5,2.3)),('side',(-5,-1,2.0))]:
    s.frame_set(60)
    s.camera.location = loc
    s.camera.rotation_euler = (Vector((-.05,-.1,.85))-s.camera.location).to_track_quat('-Z','Y').to_euler()
    s.render.filepath = str(P/f'hold-{name}.png')
    bpy.ops.render.render(write_still=True)
print('SKIN_REVIEW', changed, 'tunic vertices; inspect renders and binding-audit.json')
