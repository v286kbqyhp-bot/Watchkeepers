import json,struct,collections,pathlib
src=pathlib.Path('art-library/sources/3d/buildings/crystal-collector/source.glb');b=src.read_bytes();n=struct.unpack_from('<I',b,12)[0];j=json.loads(b[20:20+n]);data=bytearray(b[28+n:])
def acc(k):
 a=j['accessors'][k];v=j['bufferViews'][a['bufferView']];c={'VEC3':3,'VEC2':2,'SCALAR':1}[a['type']];f='f' if a['componentType']==5126 else 'I';off=v.get('byteOffset',0)+a.get('byteOffset',0);return [struct.unpack_from('<'+f*c,data,off+i*v.get('byteStride',4*c)) for i in range(a['count'])]
colors=[('stone',[.25,.29,.24,1]),('wood',[.32,.19,.09,1]),('brass',[.46,.35,.17,1]),('crystal_contents',[.08,.48,.65,1]),('glass',[.36,.65,.65,.19]),('iron',[.13,.19,.20,1])]
j['materials']=[{'name':name,'doubleSided':True,'pbrMetallicRoughness':{'baseColorFactor':col,'roughnessFactor':.7,'metallicFactor':.1},**({'alphaMode':'BLEND'} if col[3]<1 else {})} for name,col in colors]
for mi,m in enumerate(j['meshes']):
 p=m['primitives'][0];vs=acc(p['attributes']['POSITION']);ii=[x[0] for x in acc(p['indices'])];pa=list(range(len(vs)));w={}
 def root(x):
  while pa[x]!=x:pa[x]=pa[pa[x]];x=pa[x]
  return x
 def union(a,b):pa[root(a)]=root(b)
 for i,v in enumerate(vs):
  k=tuple(round(x,4) for x in v)
  if k in w:union(i,w[k])
  w[k]=i
 for i in range(0,len(ii),3):union(ii[i],ii[i+1]);union(ii[i],ii[i+2])
 groups=collections.defaultdict(list);tris=collections.defaultdict(list)
 for i,v in enumerate(vs):groups[root(i)].append(v)
 for i in range(0,len(ii),3):tris[root(ii[i])].extend(ii[i:i+3])
 out=[]
 for key,g in groups.items():
  lo=[min(v[k] for v in g) for k in range(3)];hi=[max(v[k] for v in g) for k in range(3)]
  mat=2
  if hi[2]<.24:mat=0
  elif mi==1:mat=2
  elif len(g)==18:mat=4
  elif len(g)==576:mat=3
  elif hi[2]<.49 or (lo[1]>1.9 and hi[2]<.81):mat=1
  elif hi[2]-lo[2]>.5:mat=5
  idx=tris[key]
  if not idx:continue
  while len(data)%4:data.append(0)
  off=len(data);data.extend(struct.pack('<'+'I'*len(idx),*idx));vi=len(j['bufferViews']);j['bufferViews'].append({'buffer':0,'byteOffset':off,'byteLength':len(idx)*4,'target':34963});ai=len(j['accessors']);j['accessors'].append({'bufferView':vi,'componentType':5125,'count':len(idx),'type':'SCALAR'});out.append({'attributes':p['attributes'],'indices':ai,'material':mat,'mode':4})
 m['primitives']=out
j['buffers']=[{'byteLength':len(data)}];js=json.dumps(j,separators=(',',':')).encode();js+=b' '*((-len(js))%4);data+=b'\0'*((-len(data))%4);result=struct.pack('<III',0x46546c67,2,28+len(js)+len(data))+struct.pack('<II',len(js),0x4e4f534a)+js+struct.pack('<II',len(data),0x004e4942)+data
pathlib.Path('art-work/3d/buildings/crystal-collector/colored.glb').write_bytes(result)
print('Colored material groups:',[len(m['primitives']) for m in j['meshes']])
