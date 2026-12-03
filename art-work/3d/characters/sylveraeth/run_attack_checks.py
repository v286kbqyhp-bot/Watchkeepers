"""Sequential checks avoid simultaneous GPU render contention on this Mac."""
import subprocess,sys
from pathlib import Path
W=Path(__file__).resolve().parent;B='/Users/a488/Library/Application Support/Steam/steamapps/common/Blender/Blender.app/Contents/MacOS/Blender'
def run(script,*args):
 label='-'.join([script,*args]);print('START',label,flush=True)
 with open('/tmp/druid-check-'+label+'.log','w') as log:subprocess.run([B,'-b','-t','3','--python-exit-code','1','--python',str(W/(script+'.py')),*( ['--',*args] if args else [])],stdout=log,stderr=subprocess.STDOUT,check=True)
 print('DONE',label,flush=True)
run('build_floating_attacks')
run('check_floating_attacks')
for kind in ['staff','sword','bow']:
 run('render_floating_attacks',kind,'continuous')
 run('render_floating_attacks',kind,'angles')
run('render_floating_attacks','staff','close')
