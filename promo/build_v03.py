#!/usr/bin/env python3
"""Expanded gameplay edit; preserves the approved v02 and outputs two sound mixes."""
import hashlib
import argparse
import json
import math
import os
from pathlib import Path
import subprocess

ROOT = Path(__file__).resolve().parents[1]
PROMO = ROOT / "promo"
OUT = PROMO / "output" / "v03"
FF = os.environ.get("PROMO_FFMPEG", "/Users/a488/Documents/ChatGPT/New project 2/tools/video-qa/imageio_ffmpeg/binaries/ffmpeg-macos-aarch64-v7.1")
ORDER = ["threat", "defense", "elf_bow", "sword", "druid_bow", "druid_staff", "shop", "forge", "outro"]

def run(args, name):
    with (OUT / (name + ".log")).open("w") as log:
        subprocess.run(args, cwd=ROOT, stdout=log, stderr=subprocess.STDOUT, check=True, timeout=180)

def source_audio(name):
    return next((PROMO / "audio").glob(name + ".*"))

def main():
    parser=argparse.ArgumentParser()
    parser.add_argument("--audio-only",action="store_true",help="Reuse the unchanged video clips and picture edit")
    args=parser.parse_args()
    OUT.mkdir(parents=True, exist_ok=True)
    clips, cursor, title_beat = [], 0, 0
    for name in ORDER:
        raw = PROMO / "raw" / name
        report = json.loads((raw / "events.json").read_text())
        assert not report["failed"]
        events = {e["event"]:e["frame"] for e in report["events"]}
        first, last = events["start"], events["end"] + 1
        if name in ("elf_bow", "druid_bow", "druid_staff"):
            # Preserve real wind-up and release; cut after the visible hit/push.
            last = events["impact"] + 81
        if name == "sword":
            first, last = events["player_attack"] - 12, events["impact"] + 90
        if name == "forge":
            # Land the title on a musical downbeat while using animated forge footage.
            options = []
            for beat in range(4,160,4):
                duration = round((0.01 + beat*60/110)*60) - 113 - cursor
                if 200 <= duration <= last-first:
                    options.append((abs(duration-285),duration,beat))
            assert options, "No musical landing fits the recorded forge handle"
            _, duration, title_beat = min(options)
            last = first + duration
        clip = OUT / (name + ".mp4")
        vf = f"trim=start_frame={first}:end_frame={last},setpts=PTS-STARTPTS,scale=in_range=full:out_range=tv:out_color_matrix=bt709,format=yuv420p"
        if not args.audio_only:
            run([FF,"-y","-hide_banner","-i",str(raw/"capture.avi"),"-vf",vf,"-an","-c:v","libx264","-preset","medium","-crf","18","-r","60","-color_primaries","bt709","-color_trc","bt709","-colorspace","bt709","-movflags","+faststart",str(clip)],name+"-encode")
        else:
            assert clip.is_file(),clip
        clips.append(dict(scene=name,start_frame=cursor,duration_frames=last-first,source_in=first,source_out=last,events=events))
        cursor += last-first
        print("Reused" if args.audio_only else "Encoded",name,round((last-first)/60,3),"seconds",flush=True)
    duration = cursor/60
    assert duration < 60
    (OUT/"concat.txt").write_text("\n".join("file '"+n+".mp4'" for n in ORDER)+"\n")
    if not args.audio_only:
        run([FF,"-y","-hide_banner","-f","concat","-safe","0","-i",str(OUT/"concat.txt"),"-c","copy",str(OUT/"picture.mp4")],"concat")
    else:
        assert (OUT/"picture.mp4").is_file()

    def event(scene,label):
        c=next(c for c in clips if c['scene']==scene)
        return (c['start_frame']+c['events'][label]-c['source_in'])/60

    beats=[]
    for beat,label in zip(range(title_beat-3,title_beat+1),["center","left","right","title"]):
        actual=event("outro",label+"_impact")
        expected=.01+beat*60/110
        beats.append(dict(event=label,beat=beat,seconds=actual,error_ms=round((actual-expected)*1000,3)))
    assert max(abs(b['error_ms']) for b in beats)<1000/60

    outputs=[]
    for variant in ["new-sound","classic-sound"]:
        cues=[]
        def cue(file,at,length,gain,label,start=None,attack=None,filters="anull"):
            defaults={"bcut-impact-a":(.13,.155),"bcut-impact-b":(.13,.205),"bcut-metal-large":(.13,.145),"bcut-metal-small":(.13,.14),"bcut-arrow":(.70,.78)}
            if start is None: start,attack=defaults.get(file,(0.,0.))
            if attack is None: attack=start
            if file.startswith("bcut-impact"): length=min(length,.46)
            cues.append(dict(file=file,at=round(at-(attack-start),6),duration=length,gain_db=gain,source_in=start,transient_at=round(at,6),label=label,filters=filters))
        cue("bcut-magic-portal",event("threat","emerge"),1.85,-6,"emergence")
        cue("bcut-impact-b",event("threat","impact"),.46,-5,"collector hit")
        cue("bcut-magic-fire",event("defense","impact")-.60,1.55,-9,"white mage spell")
        cue("bcut-impact-a",event("defense","impact"),.46,-8,"spell contact")
        cue("bcut-impact-b",event("sword","impact"),.46,-5,"sword contact")
        for character in ["elf_bow","druid_bow"]:
            cue("bcut-arrow",event(character,"impact"),.23,4,character+" bow release")
            cue("bcut-impact-a",event(character,"impact")+.025,.28,-12,character+" hit")
        cue("bcut-magic-fire",event("druid_staff","impact")-.6,1.55,-10,"druid spell")
        cue("bcut-impact-b",event("druid_staff","impact"),.42,-5,"goblin rock collision")
        cue("bcut-impact-a",event("shop","purchase")+5/60,.26,-12,"purchase")
        for n in range(1,4):
            if variant=="new-sound":
                cue("bcut-metal-large",event("forge",f"hammer_{n}"),.90,-4,"ringing anvil "+str(n),filters="highpass=f=400,equalizer=f=2600:t=q:w=1:g=2")
            else:
                cue("bcut-impact-b",event("forge",f"hammer_{n}"),.28,-8,"original hammer "+str(n))
        for label in ["center","left","right"]:
            at=event("outro",label+"_impact")
            cue("bcut-impact-a",at,.34,-5 if variant=="new-sound" else -3,"cover "+label)
            if variant=="new-sound":
                cue("bcut-heavy-b",at,.40,-8,"cover low impact "+label,start=4.23,attack=4.265,filters="highpass=f=35,lowpass=f=280")
        at=event("outro","title_impact")
        cue("bcut-impact-b",at,.46,-4 if variant=="new-sound" else -2,"title transient")
        if variant=="new-sound":
            cue("bcut-heavy-b",at,1.15,-7,"title low impact tail",start=4.23,attack=4.265,filters="highpass=f=35,lowpass=f=420")
        args=[FF,"-y","-hide_banner","-i",str(ROOT/"game/art/audio/battle/tiny_swords_duel.ogg")]
        for c in cues: args += ["-i",str(source_audio(c['file']))]
        filters=[f"[0:a]atrim=0:{duration},asetpts=PTS-STARTPTS,volume=-8dB,afade=t=in:d=0.18,afade=t=out:st={duration-1.1}:d=1.1[music]"]
        for i,c in enumerate(cues,1):
            fade=max(.01,c['duration']-.10)
            delay=round(c['at']*48000)
            # Delay is expressed in 48 kHz samples; the new library MP3s are 44.1 kHz.
            # Normalize BEFORE adelay so their transients cannot drift beyond the final cut.
            filters.append(f"[{i}:a]aresample=48000,atrim=start={c['source_in']}:duration={c['duration']},asetpts=PTS-STARTPTS,{c['filters']},volume={c['gain_db']}dB,afade=t=out:st={fade}:d=0.10,adelay={delay}S:all=1[s{i}]")
        mix='[music]'+''.join(f'[s{i}]' for i in range(1,len(cues)+1))
        filters.append(f"{mix}amix=inputs={len(cues)+1}:normalize=0:duration=first,alimiter=limit=0.86:level=0:latency=1,atrim=0:{duration},asetpts=N/SR/TB[mix]")
        wav=OUT/(variant+'.wav')
        args += ["-filter_complex",";".join(filters),"-map","[mix]","-ar","48000","-ac","2","-c:a","pcm_s24le",str(wav)]
        run(args,variant+"-mix")
        final=OUT/("watchkeepers-promo-v03-"+variant+".mp4")
        credit="Tiny Swords Duel — Alexandr Zhelanov — CC BY 4.0 — https://opengameart.org/content/tiny-swords-duel ; SFX: BCUT built-in library."
        run([FF,"-y","-hide_banner","-i",str(OUT/"picture.mp4"),"-i",str(wav),"-map","0:v:0","-map","1:a:0","-c:v","copy","-c:a","aac","-b:a","256k","-shortest","-metadata","title=WATCHKEEPERS · 守望者 v03","-metadata","comment="+credit,"-movflags","+faststart",str(final)],variant+"-mux")
        outputs.append(dict(variant=variant,file=str(final.relative_to(PROMO)),sha256=hashlib.sha256(final.read_bytes()).hexdigest(),cues=cues))
        print("FINAL",final,duration,"seconds",flush=True)
    manifest=dict(fps=60,width=1280,height=720,frames=cursor,duration_seconds=duration,clips=clips,bpm=110,ending_beats=beats,outputs=outputs)
    (PROMO/"timeline-v03.json").write_text(json.dumps(manifest,indent=2,ensure_ascii=False)+"\n")

if __name__ == "__main__":
    main()
