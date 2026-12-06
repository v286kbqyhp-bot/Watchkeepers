#!/usr/bin/env python3
"""Record and edit the isolated Godot rehearsal. Run: python3 promo/build.py [--capture]."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import subprocess

ROOT = Path(__file__).resolve().parents[1]
PROMO = ROOT / "promo"
GODOT = os.environ.get("PROMO_GODOT", "/Users/a488/Desktop/Godot.app/Contents/MacOS/Godot")
FFMPEG = os.environ.get("PROMO_FFMPEG", "/Users/a488/Documents/ChatGPT/New project 2/tools/video-qa/imageio_ffmpeg/binaries/ffmpeg-macos-aarch64-v7.1")
ORDER = ["threat", "defense", "sword", "shop", "forge", "outro"]
FPS = 60

def run(args, log):
    with open(log, "w") as f:
        subprocess.run(args, cwd=ROOT, stdout=f, stderr=subprocess.STDOUT, check=True, timeout=120)

def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--capture", action="store_true")
    args = parser.parse_args()
    out = PROMO / "output"
    out.mkdir(exist_ok=True)
    timeline = []
    total_frames = 0
    for name in ORDER:
        raw = PROMO / "raw" / name
        raw.mkdir(parents=True, exist_ok=True)
        if args.capture:
            run([GODOT, "--path", "game", "--fixed-fps", str(FPS), "--resolution", "1280x720", "--disable-vsync", "--write-movie", str(raw / "capture.avi"), "--script", "../promo/capture.gd", "--", name], raw / "capture.log")
            log = (raw / "capture.log").read_text()
            if "SCRIPT ERROR" in log or "failed=true" in log or "PROMO_COMPLETE " + name not in log:
                raise RuntimeError("Capture failed: " + name)
        report = json.loads((raw / "events.json").read_text())
        assert not report["failed"]
        events = {e["event"]: e["frame"] for e in report["events"]}
        first, last = events["start"], events["end"] + 1
        clip = out / (name + ".mp4")
        vf = f"trim=start_frame={first}:end_frame={last},setpts=PTS-STARTPTS,scale=in_range=full:out_range=tv:out_color_matrix=bt709,format=yuv420p"
        run([FFMPEG, "-y", "-hide_banner", "-i", str(raw / "capture.avi"), "-vf", vf, "-an", "-c:v", "libx264", "-preset", "slow", "-crf", "18", "-r", "60", "-color_primaries", "bt709", "-color_trc", "bt709", "-colorspace", "bt709", "-movflags", "+faststart", str(clip)], out / (name + "-encode.log"))
        timeline.append({"scene":name,"start_frame":total_frames,"duration_frames":last-first,"source_in":first,"source_out":last,"events":events})
        total_frames += last-first
        print("Encoded", name, last-first, "frames", flush=True)
    duration = total_frames / FPS
    (out / "concat.txt").write_text("\n".join("file '"+n+".mp4'" for n in ORDER) + "\n")
    run([FFMPEG,"-y","-hide_banner","-f","concat","-safe","0","-i",str(out/"concat.txt"),"-c","copy",str(out/"picture.mp4")],out/"concat.log")

    def event(name, label):
        c = next(c for c in timeline if c["scene"] == name)
        return (c["start_frame"] + c["events"][label] - c["source_in"]) / FPS

    # Original library recordings only; changes below are edit/level/fade operations.
    cues = []
    def cue(file, at, length, gain, label, start=0.0):
        # Library clips contain ~145 ms of lead-in. Align the audible attack, not the file edge.
        attack = {"bcut-impact-a":0.155,"bcut-impact-b":0.205}.get(file)
        peak_at = at
        if attack is not None:
            start = 0.13
            at -= attack-start
            length = min(length,0.46)
        cues.append(dict(file=file, at=round(at,6), length=length, gain_db=gain,label=label,source_in=start,transient_at=round(peak_at,6)))
    cue("bcut-magic-portal",event("threat","emerge"),1.85,-6,"goblin emergence")
    cue("bcut-impact-b",event("threat","impact"),0.59,-5,"collector strike")
    cue("bcut-magic-fire",event("defense","impact")-0.60,1.55,-9,"staff projectile and impact")
    cue("bcut-impact-a",event("defense","impact"),0.61,-8,"staff contact")
    cue("bcut-impact-b",event("sword","impact"),0.59,-5,"sword contact")
    cue("bcut-impact-a",event("shop","purchase")+5/FPS,0.26,-12,"purchase button")
    for n in range(1,4):
        cue("bcut-impact-b",event("forge",f"hammer_{n}"),0.28,-8,"forge hammer " + str(n))
    for label in ["center","left","right"]:
        cue("bcut-impact-a",event("outro",label+"_impact"),0.34,-3,"cover " + label)
    cue("bcut-impact-b",event("outro","title_impact"),0.59,-2,"title bounce")

    inputs = [FFMPEG,"-y","-hide_banner","-i",str(ROOT/"game/art/audio/battle/tiny_swords_duel.ogg")]
    for c in cues: inputs += ["-i",str(PROMO/"audio"/(c["file"]+".m4a"))]
    filters = [f"[0:a]atrim=0:{duration},asetpts=PTS-STARTPTS,volume=-8dB,afade=t=in:d=0.18,afade=t=out:st={duration-1.1}:d=1.1[music]"]
    for i,c in enumerate(cues,1):
        delay=round(c["at"]*48000)
        fade=max(0.01,c["length"]-0.09)
        filters.append(f"[{i}:a]atrim=start={c['source_in']}:duration={c['length']},asetpts=PTS-STARTPTS,volume={c['gain_db']}dB,afade=t=out:st={fade}:d=0.09,adelay={delay}S:all=1[s{i}]")
    mix="[music]"+"".join(f"[s{i}]" for i in range(1,len(cues)+1))
    filters.append(f"{mix}amix=inputs={len(cues)+1}:normalize=0:duration=first,alimiter=limit=0.89125:level=0:latency=1,atrim=0:{duration}[mix]")
    inputs += ["-filter_complex",";".join(filters),"-map","[mix]","-ar","48000","-ac","2","-c:a","pcm_s24le",str(out/"mix.wav")]
    run(inputs,out/"mix.log")
    final=out/"watchkeepers-promo-v02-beats.mp4"
    credit="Tiny Swords Duel — Alexandr Zhelanov — CC BY 4.0. https://opengameart.org/content/tiny-swords-duel ; Editorial SFX: BCUT built-in library."
    run([FFMPEG,"-y","-hide_banner","-i",str(out/"picture.mp4"),"-i",str(out/"mix.wav"),"-map","0:v:0","-map","1:a:0","-c:v","copy","-c:a","aac","-b:a","256k","-shortest","-metadata","title=WATCHKEEPERS · 守望者 宣传片 v02 卡点版","-metadata","comment="+credit,"-movflags","+faststart",str(final)],out/"mux.log")
    manifest={"fps":FPS,"width":1280,"height":720,"frames":total_frames,"duration_seconds":duration,"clips":timeline,"sound_cues":cues,"sha256":hashlib.sha256(final.read_bytes()).hexdigest()}
    (PROMO/"timeline.json").write_text(json.dumps(manifest,indent=2,ensure_ascii=False)+"\n")
    beats=[]
    for index,label in enumerate(["center","left","right","title"],61):
        actual=event("outro",label+"_impact")
        expected=0.01+index*60/110
        beats.append(dict(beat=index,event=label,expected_seconds=expected,impact_seconds=actual,error_ms=round((actual-expected)*1000,3)))
    assert max(abs(b['error_ms']) for b in beats)<1000/FPS, beats
    (PROMO/"beat-sync.json").write_text(json.dumps({"bpm":110,"phase_seconds":0.01,"checks":beats,"audio_attacks_aligned":True},indent=2)+"\n")
    print("FINAL", final, duration, "seconds", final.stat().st_size, "bytes",flush=True)

if __name__ == "__main__":
    main()
