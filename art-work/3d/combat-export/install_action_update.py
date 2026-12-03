"""Install fully exported batches; no running game may consume partial batches."""
from pathlib import Path
import copy, json, shutil, hashlib
R=Path(__file__).resolve().parents[3]
target=R/'game/battle/art/units/combat'
jobs=json.loads((Path(__file__).parent/'action-update-20261203.json').read_text())['clips']
manifest=json.loads((target/'clips.json').read_text())
staged={};sources={}
for name in ['elf','druid','dragon','extra']:
    folder=Path('/tmp/16days-actions-'+name)
    batch=json.loads((folder/'clips.json').read_text())
    for who,clips in batch['characters'].items():
        for key,clip in clips.items():staged[(who,key)]=(folder,clip)
    sources.update(batch['sources'])
for entry in jobs:
    who,key,folder,file,*_=entry['job']
    assert (who,key) in staged,(who,key)
    assert sources[who+'/'+key]['sha256']==entry['sha256'],(who,key,'version')
    assert hashlib.sha256((R/'art-work/3d/characters'/folder/file).read_bytes()).hexdigest()==entry['sha256']
    for view in staged[(who,key)][1]['views'].values():assert (staged[(who,key)][0]/view['texture']).is_file()
# Existing approved hovering druid clips remain the same atlases, now explicitly named.
for key in ['staff','bow','hit','defeat']:
    manifest['characters']['druid']['air_'+key]=copy.deepcopy(manifest['characters']['druid'][key])
    manifest['sources']['druid/air_'+key]=copy.deepcopy(manifest['sources']['druid/'+key])
for (who,key),(folder,clip) in staged.items():
    for view in clip['views'].values():shutil.copyfile(folder/view['texture'],target/view['texture'])
    manifest['characters'].setdefault(who,{})[key]=clip
    manifest['sources'][who+'/'+key]=sources[who+'/'+key]
manifest['characters']['dragon']['air_idle']=copy.deepcopy(manifest['characters']['dragon']['idle'])
manifest['sources']['dragon/air_idle']=copy.deepcopy(manifest['sources']['dragon/idle'])
(target/'clips.json').write_text(json.dumps(manifest,ensure_ascii=False,indent=2))
out=R/'docs/art/battle/action-coverage-20261203';out.mkdir(parents=True,exist_ok=True)
(out/'source-receipt.json').write_text(json.dumps({'jobs':jobs,'clips_installed':len(staged),'source_files_unchanged':True},ensure_ascii=False,indent=2))
print('Installed action clips:',len(staged))
