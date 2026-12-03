"""Rebind only the original connected skin component; keep original armor weights."""
import bpy,bmesh,json
from pathlib import Path
R=Path(__file__).resolve().parents[4];W=R/'art-work/3d/characters/rafa-durand-goblin'
bpy.ops.wm.open_mainfile(filepath=str(W/'bound-review.blend'),load_ui=False)
body=bpy.data.objects['GOBLIN'];rig=bpy.data.objects['rafa-durand-goblin fitted rig'];rig.animation_data_clear();rig.location=(0,0,0)
for b in rig.pose.bones:b.matrix_basis.identity()
ids=set(json.loads(Path(__file__).with_name('goblin-original-components.json').read_text())['indices']['2396'])
proxy=body.copy();proxy.data=body.data.copy();bpy.context.scene.collection.objects.link(proxy);proxy.name='Connected skin heat trial';proxy.parent=None
for m in list(proxy.modifiers):proxy.modifiers.remove(m)
for g in list(proxy.vertex_groups):proxy.vertex_groups.remove(g)
bm=bmesh.new();bm.from_mesh(proxy.data);bm.verts.ensure_lookup_table();layer=bm.verts.layers.int.new('original_index')
for v in bm.verts:v[layer]=v.index
bmesh.ops.delete(bm,geom=[v for v in bm.verts if v.index not in ids],context='VERTS');bm.verts.index_update();mapping=[v[layer] for v in bm.verts];bm.to_mesh(proxy.data);bm.free()
bpy.ops.object.select_all(action='DESELECT');proxy.hide_set(False);rig.hide_set(False);proxy.select_set(True);rig.select_set(True);bpy.context.view_layer.objects.active=rig
bpy.ops.object.parent_set(type='ARMATURE_AUTO')
names={g.index:g.name for g in proxy.vertex_groups};weighted=[];missing=[]
for v in proxy.data.vertices:
 gs=[(names[g.group],g.weight) for g in v.groups if names[g.group] in rig.data.bones and rig.data.bones[names[g.group]].use_deform and g.weight>0]
 if not gs:missing.append(v.index)
 weighted.append(gs)
report={'method':'Blender bone heat on original connected skin only','vertices':len(mapping),'unweighted':len(missing),'adopted':False}
if not missing:
 for g in body.vertex_groups:g.remove(list(ids))
 for i,gs in enumerate(weighted):
  total=sum(w for n,w in gs)
  for n,w in gs:
   g=body.vertex_groups.get(n) or body.vertex_groups.new(name=n);g.add([mapping[i]],w/total,'REPLACE')
 report['adopted']=True
 proxy.hide_render=True;proxy.hide_set(True);bpy.context.scene.frame_set(0)
 bpy.ops.wm.save_as_mainfile(filepath=str(W/'body-heat-trial.blend'),compress=True)
(W/'body-heat-trial.json').write_text(json.dumps(report,indent=2));print('HEAT_TRIAL',report,flush=True)
