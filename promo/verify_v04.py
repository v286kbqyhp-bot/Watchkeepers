#!/usr/bin/env python3
"""Validate the encoded edit, its retained actions and its new ending."""
import array
import hashlib
import json
import math
import re
import subprocess
from pathlib import Path
from build_v04 import FF, ROOT, PROMO, OUT


def main():
    movie = OUT/"watchkeepers-promo-v04.mp4"
    timeline = json.loads((PROMO/"timeline-v04.json").read_text())
    plan = json.loads((PROMO/"music-plan-v04.json").read_text())
    scenes = [c["scene"] for c in timeline["clips"]]
    assert scenes.count("elf_bow") == 1 and "druid_bow" not in scenes
    assert scenes.count("defense") == 1 and "druid_staff" not in scenes
    checks = subprocess.run([FF,"-hide_banner","-i",str(movie),"-vf","blackdetect=d=0.05:pix_th=0.10", "-af","volumedetect","-progress","pipe:1","-f","null","-"],capture_output=True,text=True,check=True)
    (OUT/"decode-validation.log").write_text(checks.stdout+checks.stderr)
    frames = int(re.findall(r"^frame=(\d+)$",checks.stdout,re.M)[-1])
    assert frames == timeline["frames"]
    assert "black_start:" not in checks.stderr
    assert "Error" not in checks.stderr and "corrupt" not in checks.stderr.lower()
    peak = float(re.search(r"max_volume: ([-\d.]+)",checks.stderr)[1])
    mean = float(re.search(r"mean_volume: ([-\d.]+)",checks.stderr)[1])
    assert peak < 0
    assert max(abs(e["alignment_error_ms"]) for e in timeline["ending"]) <= 1000/60
    old = json.loads((PROMO/"timeline-v03.json").read_text())
    preserved = {o["variant"]:hashlib.sha256((PROMO/o["file"]).read_bytes()).hexdigest()==o["sha256"] for o in old["outputs"]}
    assert all(preserved.values())

    def pcm(path,band_limit=False):
        args = [FF,"-v","error","-i",str(path)]
        if band_limit: args += ["-af","lowpass=f=3000"]
        return array.array("f",subprocess.check_output(args+["-ar","48000","-ac","1","-f","f32le","-"]))
    final = pcm(movie)
    music = pcm(ROOT/plan["source"])
    # After the last sound effect, the encoded video must contain the original music tail.
    begin, count = round(38.65*48000),round(.30*48000)
    offset = round(plan["source_offset_seconds"]*48000)
    def correlate(a,b):
        return sum(x*y for x,y in zip(a,b))/math.sqrt(sum(x*x for x in a)*sum(x*x for x in b))
    lossless = pcm(OUT/"mix.wav")
    lossless_correlation = correlate(lossless[begin:begin+count],music[begin+offset:begin+offset+count])
    assert lossless_correlation > .999,lossless_correlation
    # AAC alters near-silent high-frequency noise. Verify the audible musical decay
    # below 3 kHz separately; this must match at zero lag, without a timing tolerance.
    filtered_final, filtered_music = pcm(movie,True),pcm(ROOT/plan["source"],True)
    correlation = correlate(filtered_final[begin:begin+count],filtered_music[begin+offset:begin+offset+count])
    assert correlation > .95,correlation
    tail = final[round((timeline["duration_seconds"]-.15)*48000):round(timeline["duration_seconds"]*48000)]
    tail_rms = math.sqrt(sum(x*x for x in tail)/len(tail))
    tail_db = 20*math.log10(max(tail_rms,1e-12))
    assert tail_db < -45,tail_db

    # Inspect new encoded cover states, including each pre-impact and landed frame.
    chosen = [2016,2031,2032,2065,2066,2095,2096,2227,2235,2243,2267,2356]
    select = "+".join(f"eq(n,{f})" for f in chosen)
    subprocess.run([FF,"-v","error","-y","-i",str(movie),"-vf",f"select='{select}',scale=640:360,tile=3x4","-frames:v","1",str(OUT/"ending-frame-review.png")],check=True)
    overview = [120,700,1050,1350,1550,1835,2096,2243]
    select = "+".join(f"eq(n,{f})" for f in overview)
    subprocess.run([FF,"-v","error","-y","-i",str(movie),"-vf",f"select='{select}',scale=640:360,tile=2x4","-frames:v","1",str(OUT/"full-edit-review.png")],check=True)
    report = dict(duration_seconds=timeline["duration_seconds"],decoded_frames=frames,full_decode=True,
                  unintended_black_intervals=0,elf_bow_shots=1,staff_group_attacks=1,
                  removed_scenes=timeline["removed_scenes"],peak_dbfs=peak,mean_dbfs=mean,
                  last_150_ms_rms_dbfs=tail_db,original_ending_lossless_correlation=lossless_correlation,
                  encoded_ending_below_3khz_correlation=correlation,ending_tail_alignment_samples=0,
                  ending=timeline["ending"],v03_outputs_unchanged=preserved,
                  file=str(movie),bytes=movie.stat().st_size,sha256=hashlib.sha256(movie.read_bytes()).hexdigest(),
                  visual_review="Pending inspection of current encoded frame sheets; subjective audiovisual feel remains for user review.")
    (PROMO/"validation-v04.json").write_text(json.dumps(report,ensure_ascii=False,indent=2)+"\n")
    print(json.dumps(report,ensure_ascii=False,indent=2))


if __name__ == "__main__":
    main()
