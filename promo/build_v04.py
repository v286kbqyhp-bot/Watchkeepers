#!/usr/bin/env python3
"""Compact approved footage and land the cover on the soundtrack's actual ending."""
import argparse
import hashlib
import json
from pathlib import Path
import build_v03 as base

ROOT, PROMO, FF = base.ROOT, base.PROMO, base.FF
OUT = PROMO / "output/v04"
ORDER = ["threat", "defense", "elf_bow", "sword", "shop", "forge", "outro_v04"]


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--audio-only", action="store_true")
    options = parser.parse_args()
    OUT.mkdir(parents=True, exist_ok=True)
    base.OUT = OUT
    run = base.run
    plan = json.loads((PROMO/"music-plan-v04.json").read_text())
    old = json.loads((PROMO/"timeline-v03.json").read_text())
    clips, cursor = [], 0
    for name in ORDER:
        raw = PROMO/"raw"/name
        report = json.loads((raw/"events.json").read_text())
        assert not report["failed"]
        events = {e["event"]:e["frame"] for e in report["events"]}
        first, last = events["start"], events["end"]+1
        if name != "outro_v04":
            previous = next(c for c in old["clips"] if c["scene"] == name)
            first, last = previous["source_in"], previous["source_out"]
        if name == "defense":
            # Preserve cast, hit and 1.5 s of aftermath; remove the idle recovery handle.
            last = events["impact"]+90
        if name == "outro_v04":
            assert cursor == plan["outro_start_frame"]
        clip = OUT/(name+".mp4")
        if not options.audio_only:
            vf = f"trim=start_frame={first}:end_frame={last},setpts=PTS-STARTPTS,scale=in_range=full:out_range=tv:out_color_matrix=bt709,format=yuv420p"
            run([FF,"-y","-hide_banner","-i",str(raw/"capture.avi"),"-vf",vf,"-an","-c:v","libx264","-preset","medium","-crf","18","-r","60","-color_primaries","bt709","-color_trc","bt709","-colorspace","bt709","-movflags","+faststart",str(clip)],name+"-encode")
        assert clip.is_file()
        clips.append(dict(scene=name,start_frame=cursor,duration_frames=last-first,source_in=first,source_out=last,events=events))
        cursor += last-first
        print("CLIP",name,(last-first)/60,flush=True)
    assert cursor == plan["movie_frames"]
    duration = cursor/60
    assert duration < 60
    (OUT/"concat.txt").write_text("\n".join("file '"+n+".mp4'" for n in ORDER)+"\n")
    if not options.audio_only:
        run([FF,"-y","-hide_banner","-f","concat","-safe","0","-i",str(OUT/"concat.txt"),"-c","copy",str(OUT/"picture.mp4")],"concat")

    def event(scene,label):
        c = next(c for c in clips if c["scene"] == scene)
        return (c["start_frame"]+c["events"][label]-c["source_in"])/60

    ending = []
    for expected in plan["events"]:
        actual = event("outro_v04",expected["event"])
        assert round(actual*60) == expected["movie_frame"]
        ending.append(dict(event=expected["event"],movie_seconds=actual,
                           music_source_seconds=expected["source_seconds"],
                           alignment_error_ms=expected["error_ms"]))

    cues = []
    def cue(file,at,length,gain,label,start=None,attack=None,filters="anull"):
        defaults = {"bcut-impact-a":(.13,.155),"bcut-impact-b":(.13,.205),"bcut-metal-large":(.13,.145),"bcut-arrow":(.70,.78)}
        if start is None: start,attack = defaults.get(file,(0.,0.))
        if attack is None: attack = start
        cues.append(dict(file=file,at=round(at-(attack-start),6),duration=length,gain_db=gain,
                         source_in=start,transient_at=round(at,6),label=label,filters=filters))

    cue("bcut-magic-portal",event("threat","emerge"),1.85,-6,"emergence")
    cue("bcut-impact-b",event("threat","impact"),.46,-5,"collector hit")
    cue("bcut-magic-fire",event("defense","impact")-.60,1.55,-9,"white mage spell")
    cue("bcut-impact-a",event("defense","impact"),.46,-8,"spell contact")
    cue("bcut-arrow",event("elf_bow","impact"),.23,4,"single elf bow release")
    cue("bcut-impact-a",event("elf_bow","impact")+.025,.28,-12,"elf arrow hit")
    cue("bcut-impact-b",event("sword","impact"),.46,-5,"sword contact")
    cue("bcut-impact-a",event("shop","purchase")+5/60,.26,-12,"purchase")
    for n in range(1,4):
        cue("bcut-metal-large",event("forge",f"hammer_{n}"),.90,-4,"ringing anvil "+str(n),filters="highpass=f=400,equalizer=f=2600:t=q:w=1:g=2")
    for label in ["center","left","right"]:
        at = event("outro_v04",label+"_impact")
        cue("bcut-impact-a",at,.34,-8,"cover "+label)
        cue("bcut-heavy-b",at,.40,-11,"cover low impact "+label,start=4.23,attack=4.265,filters="highpass=f=35,lowpass=f=280")
    at = event("outro_v04","title_impact")
    cue("bcut-impact-b",at,.46,-7,"title transient")
    cue("bcut-heavy-b",at,1.15,-10,"title low impact tail",start=4.23,attack=4.265,filters="highpass=f=35,lowpass=f=420")

    args = [FF,"-y","-hide_banner","-i",str(ROOT/plan["source"])]
    for c in cues: args += ["-i",str(base.source_audio(c["file"]))]
    edit = plan["music_edit"]
    filters = [
        # Ogg's first decoded timestamp is 8 ms; analysis measures samples from zero.
        # Normalize the source clock before trimming so the measured attacks stay aligned.
        "[0:a]aresample=48000,asetpts=N/SR/TB,asplit=2[m0][m1]",
        f"[m0]atrim=0:{edit['first_out']},asetpts=PTS-STARTPTS[head]",
        f"[m1]atrim=start={edit['second_in']},asetpts=PTS-STARTPTS[ending]",
        f"[head][ending]acrossfade=d={edit['crossfade_seconds']}:c1=tri:c2=tri,volume=-8dB,afade=t=in:d=0.18,afade=t=out:st={duration-.15}:d=0.15,apad,atrim=0:{duration}[music]",
    ]
    for i,c in enumerate(cues,1):
        delay = round(c["at"]*48000)
        fade = max(.01,c["duration"]-.10)
        filters.append(f"[{i}:a]aresample=48000,asetpts=N/SR/TB,atrim=start={c['source_in']}:duration={c['duration']},asetpts=PTS-STARTPTS,{c['filters']},volume={c['gain_db']}dB,afade=t=out:st={fade}:d=0.10,adelay={delay}S:all=1[s{i}]")
    mix = "[music]"+"".join(f"[s{i}]" for i in range(1,len(cues)+1))
    filters.append(f"{mix}amix=inputs={len(cues)+1}:normalize=0:duration=first,alimiter=limit=0.86:level=0:latency=1,atrim=0:{duration},asetpts=N/SR/TB[mix]")
    wav = OUT/"mix.wav"
    args += ["-filter_complex",";".join(filters),"-map","[mix]","-ar","48000","-ac","2","-c:a","pcm_s24le",str(wav)]
    run(args,"audio-mix")
    final = OUT/"watchkeepers-promo-v04.mp4"
    credit = "Tiny Swords Duel — Alexandr Zhelanov — CC BY 4.0 — https://opengameart.org/content/tiny-swords-duel ; Music shortened at a bar entry; original ending retained. SFX: BCUT built-in library."
    run([FF,"-y","-hide_banner","-i",str(OUT/"picture.mp4"),"-i",str(wav),"-map","0:v:0","-map","1:a:0","-c:v","copy","-c:a","aac","-b:a","256k","-shortest","-metadata","title=WATCHKEEPERS · 守望者 v04","-metadata","comment="+credit,"-movflags","+faststart",str(final)],"final-mux")
    manifest = dict(fps=60,width=1280,height=720,frames=cursor,duration_seconds=duration,
                    clips=clips,removed_scenes=["druid_bow","druid_staff"],
                    ending=ending,music_plan="music-plan-v04.json",cues=cues,
                    file=str(final.relative_to(PROMO)),sha256=hashlib.sha256(final.read_bytes()).hexdigest())
    (PROMO/"timeline-v04.json").write_text(json.dumps(manifest,ensure_ascii=False,indent=2)+"\n")
    print("FINAL",final,duration,"seconds",flush=True)


if __name__ == "__main__":
    main()
