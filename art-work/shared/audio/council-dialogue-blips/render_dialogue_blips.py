"""Render reusable voice samples and their Imperial Council auditions.

Run with Python 3. The voices are synthesized from scratch. Each audition
reads the project's existing comic dialogue and contains only blips.
"""

import json
import math
import sys
import wave
from array import array
from dataclasses import dataclass
from pathlib import Path


SAMPLE_RATE = 48_000
PITCH_PATTERN = (0.25, -0.35, 0.55, -0.10, -0.50, 0.35, 0.0)
PACE_PATTERN = (1.0, 0.90, 1.05, 0.95, 1.10, 0.92, 1.06)
PUNCTUATION_PAUSES_MS = {"，": 105, "。": 160, "？": 155, "！": 155}


@dataclass(frozen=True)
class Voice:
    filename: str
    pitch_hz: float
    duration_ms: int
    spacing_ms: int
    glide: float
    harmonics: tuple[float, ...]
    peak: float
    phase_modulation: float = 0.0


VOICE_01 = Voice("voice-01-blip.wav", 510, 41, 79, 0.18, (1.0, 0.33, 0.14, 0.09), 0.36)
VOICE_02 = Voice("voice-02-blip.wav", 260, 53, 100, -0.14, (1.0, 0.08, 0.28, 0.0, 0.08), 0.44)
VOICE_03 = Voice(
    "voice-03-blip.wav", 365, 46, 87, -0.26, (1.0, 0.07, 0.15, 0.03), 0.38,
    phase_modulation=1.26,
)
VOICES = (VOICE_01, VOICE_02, VOICE_03)
COUNCIL_DIALOGUE = (
    (VOICE_01, "台词2／像素文字"),
    (VOICE_02, "台词3／像素文字"),
    (VOICE_01, "说明5／像素文字"),
)


def sample_count(milliseconds):
    return round(milliseconds * SAMPLE_RATE / 1000)


def silence(milliseconds):
    return array("h", [0]) * sample_count(milliseconds)


def render_blip(voice, semitones=0.0):
    pitch = voice.pitch_hz * 2 ** (semitones / 12)
    count = sample_count(voice.duration_ms)
    attack = sample_count(3)
    release = sample_count(11)
    phase = 0.0
    samples = []
    for index in range(count):
        time = index / SAMPLE_RATE
        phase += math.tau * pitch * (1 + voice.glide * math.exp(-time / 0.009)) / SAMPLE_RATE
        phase_offset = voice.phase_modulation * math.exp(-time / 0.024) * math.sin(2 * phase)
        envelope = min(index / attack, (count - 1 - index) / release, 1.0)
        envelope = math.sin(math.pi / 2 * envelope) ** 2 * math.exp(-time / 0.030)
        tone = sum(weight * math.sin(phase * harmonic + phase_offset)
                   for harmonic, weight in enumerate(voice.harmonics, start=1))
        samples.append(tone * envelope)
    gain = (32767 * voice.peak) / max(map(abs, samples))
    return array("h", (round(sample * gain) for sample in samples))


def render_line(voice, line, spacing_ms):
    audio = array("h")
    line = "".join(line.split())
    spoken = 0
    for index, character in enumerate(line):
        if not character.isalnum():
            audio.extend(silence(PUNCTUATION_PAUSES_MS.get(character, 0)))
            continue
        pitch = PITCH_PATTERN[spoken % len(PITCH_PATTERN)]
        following = line[index + 1:index + 2]
        if following == "？":
            pitch += 1.3
        elif following == "。":
            pitch -= 1.0
        blip = render_blip(voice, pitch)
        audio.extend(blip)
        interval_ms = spacing_ms * PACE_PATTERN[spoken % len(PACE_PATTERN)]
        audio.extend(array("h", [0]) * (sample_count(interval_ms) - len(blip)))
        spoken += 1
    return audio


def render_dialogue(turns, gap_ms=145, solo=None):
    audio = silence(130)
    for turn, (voice, line_audio) in enumerate(turns):
        if turn:
            audio.extend(silence(gap_ms))
        if solo is None or solo == voice:
            audio.extend(line_audio)
        else:
            # Preserve the sample position of every line on the isolated tracks.
            audio.extend(array("h", [0]) * len(line_audio))
    audio.extend(silence(120))
    return audio


def write_wave(path, samples):
    if sys.byteorder == "big":
        samples = samples[:]
        samples.byteswap()
    with wave.open(str(path), "wb") as output:
        output.setparams((1, 2, SAMPLE_RATE, 0, "NONE", "not compressed"))
        output.writeframes(samples.tobytes())


def main():
    source = Path(__file__).resolve()
    dialogue_path = source.parents[3] / "2d/comics/imperial-council-v2/dialogue.json"
    dialogue = json.loads(dialogue_path.read_text(encoding="utf-8"))
    lines = {item["layer"]: item["text"] for item in dialogue}
    for voice in VOICES:
        write_wave(source.with_name(voice.filename), render_blip(voice))

    turns = [
        (voice, render_line(voice, lines[layer], voice.spacing_ms))
        for voice, layer in COUNCIL_DIALOGUE
    ]
    write_wave(source.with_name("council-dialogue-preview.wav"), render_dialogue(turns))
    for voice, track_name in ((VOICE_01, "baron-dialogue.wav"), (VOICE_02, "king-dialogue.wav")):
        write_wave(source.with_name(track_name), render_dialogue(turns, solo=voice))

    comparison_line = lines["台词3／像素文字"]
    comparison = [(voice, render_line(voice, comparison_line, spacing_ms=94)) for voice in VOICES]
    write_wave(source.with_name("voice-comparison.wav"), render_dialogue(comparison, gap_ms=220))


if __name__ == "__main__":
    main()
