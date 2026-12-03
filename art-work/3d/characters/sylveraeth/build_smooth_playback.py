"""30 fps cached playback of previously rendered actual animation frames."""
import bpy,json,hashlib
from pathlib import Path
W=Path(__file__).resolve().parent;R=W.parents[3];D=R/'art-work/2d/characters/sylveraeth/floating-attacks-review';bpy.ops.wm.read_factory_settings(use_empty=True);scenes=[]
for i,kind in enumerate(['staff','sword','bow'],1):
 s=bpy.context.scene if i==1 else bpy.data.scenes.new(kind);s.name=f'{i:02} Cached - {kind}';bpy.context.window.scene=s;seq=s.sequence_editor_create();frames=D/kind/'continuous';r=json.loads((frames/'receipt.json').read_text());assert len(r['frames'])==181
 strip=seq.strips.new_image(kind,str(frames/'front45-000.png'),channel=1,frame_start=0)
 for f in range(1,180):strip.elements.append(f'front45-{f:03}.png')
 s.render.fps=30;s.frame_start=0;s.frame_end=179;s.render.resolution_x=s.render.resolution_y=400;s.render.resolution_percentage=100;s.render.image_settings.media_type='VIDEO';s.render.ffmpeg.format='MPEG4';s.render.ffmpeg.codec='H264';s.render.ffmpeg.constant_rate_factor='HIGH';s.render.filepath=str(D/f'druid-{kind}-30fps.mp4');s.view_settings.view_transform='Standard';s.view_settings.look='None';s.view_settings.exposure=0;s.view_settings.gamma=1;s.render.use_sequencer=True;bpy.ops.render.render(animation=True);print('ENCODED',kind,flush=True)
 # Use the encoded movie for inexpensive, predictable native preview.
 seq.strips.remove(strip);movie=seq.strips.new_movie(kind,str(D/f'druid-{kind}-30fps.mp4'),channel=1,frame_start=0);movie.colorspace_settings.name='sRGB';s.sync_mode='FRAME_DROP';s['source_3d_sha256']=r['sha256'];s['purpose']='Cached Workbench motion review, no real-time 3D evaluation';scenes.append(s)
bpy.context.window.scene=scenes[0];s=scenes[0]
for a in bpy.context.screen.areas:
 if a.type=='VIEW_3D':a.type='SEQUENCE_EDITOR';a.spaces.active.view_type='PREVIEW'
file=W/'druid-smooth-playback.blend';bpy.ops.wm.save_as_mainfile(filepath=str(file),compress=True)
print('SAVED',str(file),flush=True)
