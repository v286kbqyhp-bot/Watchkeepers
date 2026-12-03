import bpy,numpy as np,json
from pathlib import Path
W=Path(__file__).resolve().parent
bpy.ops.wm.open_mainfile(filepath=str(W/'binding-intake.blend'),load_ui=False)
o=bpy.data.objects['Mesh_0'];m=o.data
v=np.empty(len(m.vertices)*3,np.float32);m.vertices.foreach_get('co',v);v=v.reshape(-1,3)
for mat in m.materials:
 print('MAT',mat.name)
 for link in mat.node_tree.links: print(link.from_node.name,link.from_socket.name,'->',link.to_node.name,link.to_socket.name)
uv=np.empty(len(m.loops)*2,np.float32);m.uv_layers.active.data.foreach_get('uv',uv);uv=uv.reshape(-1,2)
ids=np.empty(len(m.loops),np.int32);m.loops.foreach_get('vertex_index',ids)
tex=m.materials[0].node_tree.nodes['Image Texture'].image;pix=np.empty(tex.size[0]*tex.size[1]*4,np.float32);tex.pixels.foreach_get(pix);pix=pix.reshape(tex.size[1],tex.size[0],4)
xy=(uv*np.array(tex.size)).astype(int);xy[:,0]=np.clip(xy[:,0],0,tex.size[0]-1);xy[:,1]=np.clip(xy[:,1],0,tex.size[1]-1)
color=np.zeros((len(v),3),np.float32);color[ids]=pix[xy[:,1],xy[:,0],:3]
edges=np.empty(len(m.edges)*2,np.int32);m.edges.foreach_get('vertices',edges)
np.savez_compressed(W/'secondary-inspection.npz',v=v,color=color,edges=edges.reshape(-1,2))
print('BOUNDS',v.min(0),v.max(0),flush=True)
