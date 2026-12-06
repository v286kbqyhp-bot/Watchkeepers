#!/usr/bin/env python3
"""Measure the existing soundtrack's ending, rather than imposing a BPM grid."""
import array
import hashlib
import json
import math
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
FF = "/Users/a488/Documents/ChatGPT/New project 2/tools/video-qa/imageio_ffmpeg/binaries/ffmpeg-macos-aarch64-v7.1"
SOURCE = ROOT / "game/art/audio/battle/tiny_swords_duel.ogg"


def main():
    samples = array.array("f", subprocess.check_output([
        FF, "-v", "error", "-i", str(SOURCE), "-ar", "48000", "-ac", "1", "-f", "f32le", "-"
    ]))
    # 5 ms RMS windows; positive change over 10 ms isolates actual attacks.
    rms = [math.sqrt(sum(x*x for x in samples[i:i+240])/240)
           for i in range(0, len(samples)-240, 240)]
    onset = [max(0, rms[i]-rms[max(0, i-2)]) for i in range(len(rms))]
    offset = 21.81
    picture_start = 2016  # End of retained gameplay, shop and forge footage, at 60 fps.
    events = []
    for label, target in [("center_impact",55.67), ("left_impact",56.235),
                          ("right_impact",56.74), ("title_rise",58.92),
                          ("title_impact",59.195)]:
        i = max(range(round((target-.045)*200), round((target+.045)*200)), key=lambda j:onset[j])
        source_time = i/200
        frame = round((source_time-offset)*60)
        events.append(dict(event=label,source_seconds=source_time,attack_strength=onset[i],
                           movie_frame=frame,relative_frame=frame-picture_start,
                           error_ms=round((frame/60-(source_time-offset))*1000,3)))
    duration = len(samples)/48000-offset
    plan = dict(source=str(SOURCE.relative_to(ROOT)),source_sha256=hashlib.sha256(SOURCE.read_bytes()).hexdigest(),
                method="5 ms full-band RMS positive change over 10 ms; measured final phrase and natural decay",
                source_duration_seconds=len(samples)/48000,source_offset_seconds=offset,
                music_edit=dict(first_out=30.57,second_in=52.34,crossfade_seconds=.04,
                                explanation="Short pre-attack crossfade between matching bar entries; final phrase and original decay remain intact."),
                outro_start_frame=picture_start,events=events,movie_frames=math.ceil(duration*60),
                outro_last_relative_frame=math.ceil(duration*60)-picture_start-1,
                final_music_fade_seconds=.15)
    (ROOT/"promo/music-plan-v04.json").write_text(json.dumps(plan,ensure_ascii=False,indent=2)+"\n")
    print(json.dumps(plan,ensure_ascii=False,indent=2))


if __name__ == "__main__":
    main()
