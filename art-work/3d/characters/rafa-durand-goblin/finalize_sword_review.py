"""Keep the existing waist mesh skinned for this short attack; reject unstable cloth simulation."""
import bpy,json,hashlib
from pathlib import Path
W=Path(__file__).resolve().parent
bpy.ops.wm.open_mainfile(filepath=str(W/'goblin-sword-body-review.blend'),load_ui=False)
s=bpy.context.scene;s['status']='Sword attack adaptation with original skinned waist panels; awaiting author review'
cloth=bpy.data.objects['Goblin original waist cloth - sword motion'];cloth['method']='Original mesh and weights, Armature preserve volume. The separate simulation trial curled and is rejected.'
s.frame_set(0);bpy.ops.wm.save_as_mainfile(filepath=str(W/'goblin-sword-review.blend'),compress=True)
r={'sha256':hashlib.sha256((W/'goblin-sword-review.blend').read_bytes()).hexdigest(),'method':'Original waist panels and original weights; preserve-volume armature','simulation_trial':'Rejected: panels crumple after repeated attacks; do not use goblin-sword-cloth-simulation.blend','external_cache_required':False}
(W/'sword-waist-final.json').write_text(json.dumps(r,indent=2));print(r,flush=True)
