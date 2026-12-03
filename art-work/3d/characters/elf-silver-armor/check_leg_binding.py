"""Compare equal original poses, then inspect all walking/casting frames on the saved rig."""
import bpy,json,hashlib
import numpy as np
from pathlib import Path
from mathutils import Vector
O=Path(__file__).resolve().parent;P=O.parents[3]/'art-work/2d/characters/elf-silver-armor/leg-review-v5';P.mkdir(parents=True,exist_ok=True)
def pants_edges(o):
    ids=list(range(len(o.data.vertices)))
    def root(i):
        while ids[i]!=i:ids[i]=ids[ids[i]];i=ids[i]
        return i
    for e in o.data.edges:
        a,b=map(root,e.vertices);ids[a]=b
    groups={}
    for v in o.data.vertices:groups.setdefault(root(v.index),[]).append(v.index)
    pants=set(next(v for v in groups.values() if max(o.data.vertices[i].co.z for i in v)<1.01))
    e=np.array([tuple(x.vertices) for x in o.data.edges if all(i in pants for i in x.vertices)])
    return e
report={'files':{},'comparison':{},'technical_checks_only':True}
for name,frames in [('hold-cast-v4.blend',[0,32,110,135]),('cast-breathing-preview.blend',list(range(203))),('elf-walk-loop.blend',list(range(41)))]:
    bpy.ops.wm.open_mainfile(filepath=str(O/name),load_ui=False)
    s=bpy.context.scene;rig=bpy.data.objects['Elf Quaternius fitted rig'];obj=bpy.data.objects['Cloth'];e=pants_edges(obj)
    a=np.array([tuple(v.co) for v in obj.data.vertices]);base=np.linalg.norm(a[e[:,0]]-a[e[:,1]],axis=1)
    max_length_error=0;measurements=[]
    for f in frames:
        s.frame_set(f);dg=bpy.context.evaluated_depsgraph_get();dg.update()
        eo=obj.evaluated_get(dg);p=np.array([tuple(v.co) for v in eo.data.vertices]);length=np.linalg.norm(p[e[:,0]]-p[e[:,1]],axis=1)
        measurements.append({'frame':f,'pants_edge_extension_max':float(np.max(length-base)),'pants_edge_ratio_p99':float(np.percentile(length[base>1e-5]/base[base>1e-5],99))})
        for side in ['l','r']:
            for n in ['thigh_'+side,'calf_'+side]:
                b=rig.pose.bones[n];max_length_error=max(max_length_error,abs((b.tail-b.head).length-b.bone.length))
    report['files'][name]={'sha256':hashlib.sha256((O/name).read_bytes()).hexdigest(),'frames':measurements,'max_leg_bone_length_error':max_length_error}
    if name=='hold-cast-v4.blend':continue
    # Actual lower-body closeups: render all leg layers, not just bones or a silhouette.
    for o in s.objects:
        if o.type=='MESH' and not o.get('source_asset'):o.hide_render=True
    s.render.resolution_x=640;s.render.resolution_y=640;s.cycles.samples=16
    samples=[0,10,20,30] if name=='elf-walk-loop.blend' else [0,32,161,186]
    label='walk' if name=='elf-walk-loop.blend' else 'cast'
    for view,loc in [('front',(1,-5,1.1)),('side',(-5,-1,1.1)),('back',(0,5,1.1))]:
        s.camera.location=loc;s.camera.rotation_euler=(Vector((0,0,.52))-s.camera.location).to_track_quat('-Z','Y').to_euler();s.camera.data.ortho_scale=1.25
        for f in samples:
            s.frame_set(f);s.render.filepath=str(P/f'{label}-{view}-{f:03d}.png');bpy.ops.render.render(write_still=True)
for old,new in [(0,0),(32,32),(110,161),(135,186)]:
    before=next(x for x in report['files']['hold-cast-v4.blend']['frames'] if x['frame']==old)
    after=next(x for x in report['files']['cast-breathing-preview.blend']['frames'] if x['frame']==new)
    report['comparison'][str(old)]={'old':before,'new':after}
(P/'leg-check.json').write_text(json.dumps(report,ensure_ascii=False,indent=2)+'\n')
print('LEG_CHECK',json.dumps(report['comparison']))
