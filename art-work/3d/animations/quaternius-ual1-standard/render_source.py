"""Render existing source animation clips at original time, without retargeting or new motion."""
import bpy,json,math
from pathlib import Path
from mathutils import Vector
R=Path(__file__).resolve().parents[4];O=Path(__file__).resolve().parent
P=R/'art-work/2d/animations/quaternius-ual1-standard';P.mkdir(parents=True,exist_ok=True)
bpy.ops.wm.open_mainfile(filepath=str(O/'source-inspection.blend'),load_ui=False)
s=bpy.context.scene;rig=next(o for o in s.objects if o.type=='ARMATURE')
for t in list(rig.animation_data.nla_tracks):rig.animation_data.nla_tracks.remove(t)
for a in bpy.data.actions:a.use_fake_user=True
s.render.engine='CYCLES';s.cycles.samples=12;s.render.resolution_x=480;s.render.resolution_y=480;s.render.resolution_percentage=100;s.render.fps=30
s.world=bpy.data.worlds.new('Animation review world');s.world.use_nodes=True;s.world.node_tree.nodes['Background'].inputs[0].default_value=(.09,.09,.09,1);s.world.node_tree.nodes['Background'].inputs[1].default_value=.8
s.view_settings.view_transform='AgX'
def aim(o,point):o.rotation_euler=(Vector(point)-o.location).to_track_quat('-Z','Y').to_euler()
for name,loc,energy in [('Key',(-3,-4,5),500),('Fill',(4,-1,3),300),('Rim',(1,3,4),400)]:
 d=bpy.data.lights.new(name,'AREA');d.energy=energy;d.shape='DISK';d.size=4;o=bpy.data.objects.new(name,d);s.collection.objects.link(o);o.location=loc;aim(o,(0,0,1))
d=bpy.data.cameras.new('Source motion camera');d.type='ORTHO';d.ortho_scale=2.6
cam=bpy.data.objects.new('Source motion camera',d);s.collection.objects.link(cam);cam.location=(3,-5,2.1);aim(cam,(0,0,.9));s.camera=cam
sequences={'walk':['Walk_Loop'],'spell':['Spell_Simple_Enter','Spell_Simple_Idle_Loop','Spell_Simple_Shoot','Spell_Simple_Exit'],'sword':['Sword_Attack']}
manifest={'source':'UAL1_Standard.glb','source_fps':30,'preview_fps':15,'rig_bones':len(rig.data.bones),'retargeted':False,'sequences':{}}
for label,names in sequences.items():
 frames=[]
 for name in names:
  a=bpy.data.actions[name];duration=round(a.frame_range[1]-a.frame_range[0]);frames.extend((name,f) for f in range(duration))
 (P/label).mkdir(exist_ok=True);manifest['sequences'][label]={'clips':names,'source_frames':len(frames),'samples':[]}
 for i,(name,f) in enumerate(frames[::2]):
  a=bpy.data.actions[name];rig.animation_data.action=a;rig.animation_data.action_slot=a.slots[0];s.frame_set(f)
  s.render.filepath=str(P/label/f'{i:03d}.png');bpy.ops.render.render(write_still=True)
  manifest['sequences'][label]['samples'].append({'index':i,'clip':name,'source_frame':f})
rig.animation_data.action=bpy.data.actions['Spell_Simple_Shoot'];rig.animation_data.action_slot=rig.animation_data.action.slots[0];s.frame_start=0;s.frame_end=15;s.frame_set(5)
for screen in bpy.data.screens:
 for area in screen.areas:
  if area.type=='VIEW_3D':
   area.spaces.active.region_3d.view_perspective='CAMERA';area.spaces.active.overlay.show_overlays=False;area.spaces.active.shading.type='MATERIAL'
bpy.ops.wm.save_as_mainfile(filepath=str(O/'source-motion-review.blend'))
(P/'manifest.json').write_text(json.dumps(manifest,ensure_ascii=False,indent=2)+'\n')
