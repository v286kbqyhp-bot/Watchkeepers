"""Author-requested high-register synthesized dialogue auditions, not human TTS."""
import importlib.util
import sys
from pathlib import Path
ROOT = Path(__file__).resolve().parent
spec = importlib.util.spec_from_file_location('blips', ROOT.parent / 'council-dialogue-blips/render_dialogue_blips.py')
m = importlib.util.module_from_spec(spec)
sys.modules[spec.name] = m
spec.loader.exec_module(m)
VOICES = [
    m.Voice('bright-01.wav', 680, 48, 290, .07, (1., .12, .035), .24),
    m.Voice('bright-02.wav', 820, 42, 290, -.09, (1., .07, .10), .22),
    m.Voice('bright-03.wav', 960, 38, 290, .05, (1., .14, .025), .20),
]
for voice in VOICES:
    m.write_wave(ROOT / voice.filename, m.render_blip(voice))
    audio = m.silence(180)
    for phrase in [6, 5, 7]:
        for i in range(phrase):
            part = m.render_blip(voice, m.PITCH_PATTERN[i % len(m.PITCH_PATTERN)])
            audio.extend(part)
            audio.extend(m.silence(290 - voice.duration_ms))
        audio.extend(m.silence(320))
    m.write_wave(ROOT / voice.filename.replace('.wav','-preview.wav'), audio)
print('Three sparse high-register auditions rendered.')
