"""Repair hard skin-weight boundaries on source-derived proxies, then transfer back."""
import bpy,json,ast
import numpy as np
from pathlib import Path
R=Path(__file__).resolve().parents[4]
# Load only configuration and the garment-region helper, not the batch entry point.
p=Path(__file__).with_name('bind_characters.py');tree=ast.parse(p.read_text());nodes=[]
for n in tree.body:
 if isinstance(n,ast.Assign) and any(isinstance(t,ast.Name) and t.id=='CONFIG' for t in n.targets):nodes.append(n)
 if isinstance(n,ast.FunctionDef) and n.name=='cloth_regions':nodes.append(n)
exec(compile(ast.Module(body=nodes,type_ignores=[]),str(p),'exec'))
for name in ['sylveraeth','rafa-durand-goblin']:
 W=R/'art-work/3d/characters'/name;bpy.ops.wm.open_mainfile(filepath=str(W/'bound-review.blend'),load_ui=False);s=bpy.context.scene
 rig=bpy.data.objects[name+' fitted rig'];body=bpy.data.objects['Mesh_0' if name=='sylveraeth' else 'GOBLIN'];proxy=bpy.data.objects[name+' skin weighting proxy']
 rig.animation_data_clear();rig.location=(0,0,0)
 for pb in rig.pose.bones:pb.matrix_basis.identity()
 s.frame_set(0)
 if name=='sylveraeth':cloth_regions(proxy,CONFIG[name],rig)
 else:
  # Loose loincloth belongs to the pelvis, not independently to opposing thighs.
  ids=[v.index for v in proxy.data.vertices if abs(v.co.x)<.165 and .56<v.co.z<1.10 and v.co.y<-.035]
  for g in proxy.vertex_groups:g.remove(ids)
  proxy.vertex_groups['pelvis'].add(ids,1.,'REPLACE')
 names=[b.name for b in rig.data.bones if b.use_deform];ids={n:i for i,n in enumerate(names)};w=np.zeros((len(proxy.data.vertices),len(names)),dtype=np.float64)
 for v in proxy.data.vertices:
  for g in v.groups:
   n=proxy.vertex_groups[g.group].name
   if n in ids:w[v.index,ids[n]]=g.weight
 e=np.array([tuple(e.vertices) for e in proxy.data.edges]);degree=np.bincount(e.ravel(),minlength=len(w));degree=np.maximum(degree,1)
 positions=np.array([tuple(v.co) for v in proxy.data.vertices]);headmask=positions[:,2]>CONFIG[name]['neck']+.09
 for _ in range(22):
  sums=np.zeros_like(w);np.add.at(sums,e[:,0],w[e[:,1]]);np.add.at(sums,e[:,1],w[e[:,0]])
  w=.45*w+.55*sums/degree[:,None];w[headmask]=0;w[headmask,ids['Head']]=1
 w=np.maximum(w,0);w/=np.maximum(w.sum(axis=1,keepdims=True),1e-15)
 for g in list(proxy.vertex_groups):proxy.vertex_groups.remove(g)
 for j,n in enumerate(names):
  g=proxy.vertex_groups.new(name=n);vals=np.round(w[:,j]*1000).astype(int)
  for val in np.unique(vals):
   if val>0:g.add(np.flatnonzero(vals==val).tolist(),float(val)/1000,'REPLACE')
 bpy.ops.object.select_all(action='DESELECT');body.hide_set(False);body.select_set(True);bpy.context.view_layer.objects.active=body
 for g in list(body.vertex_groups):body.vertex_groups.remove(g)
 for n in names:body.vertex_groups.new(name=n)
 dt=body.modifiers.new('Smoothed garment weight transfer','DATA_TRANSFER');dt.object=proxy;dt.use_vert_data=True;dt.data_types_verts={'VGROUP_WEIGHTS'};dt.vert_mapping='POLYINTERP_NEAREST';dt.layers_vgroup_select_src='ALL';dt.layers_vgroup_select_dst='NAME';bpy.ops.object.modifier_apply(modifier=dt.name)
 # Restore the already-authorized flying loop only for the druid.
 if name=='sylveraeth':
  rig.animation_data_create();rig.animation_data.action=bpy.data.actions['SYLVERAETH - gentle hovering'];rig.animation_data.action_slot=rig.animation_data.action.slots[0]
 for ob in [proxy]:ob.hide_set(True);ob.hide_render=True
 if name=='rafa-durand-goblin':
  for mat in bpy.data.materials:
   if mat.node_tree:
    for node in list(mat.node_tree.nodes):
     if node.type=='TEX_IMAGE' and node.image and not node.image.packed_file and node.image.filepath and not Path(bpy.path.abspath(node.image.filepath)).is_file():mat.node_tree.nodes.remove(node)
 s.frame_set(0);bpy.ops.wm.save_as_mainfile(filepath=str(W/'bound-review.blend'),compress=True)
 (W/'weight-repair.json').write_text(json.dumps({'method':'22 iterations of normalized topological smoothing on source-derived proxy, followed by barycentric skin transfer','proxy_vertices':len(w),'source_mesh_vertices':len(body.data.vertices),'geometry_unchanged':True,'reason':'remove hard garment/body weight boundaries exposed by defeat poses','status':'retesting large motions'},indent=2))
 print('REPAIRED',name,flush=True)
