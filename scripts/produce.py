"""Local production CLI. Media stays outside Git; subtitles can be synced separately."""
import argparse
import hashlib
import importlib.util
import json
import subprocess
from pathlib import Path
import shutil
import math
import overlay_v5

spec=importlib.util.spec_from_file_location("subtitle_queue",Path(__file__).with_name("queue.py"))
queue=importlib.util.module_from_spec(spec)
spec.loader.exec_module(queue)

def sha(path):
    with path.open("rb") as f:
        return hashlib.file_digest(f,"sha256").hexdigest()

def probe(path):
    return json.loads(subprocess.check_output(["ffprobe","-v","error","-show_streams","-show_format","-of","json",str(path)]))

def prepare(media, transcript, jobs, caption_mode, rights, source_url):
    if not rights.strip() or not source_url.strip():
        raise ValueError("record source and authorization before preparing")
    media=media.resolve()
    digest=sha(media)
    info=probe(media)
    duration=float(info["format"]["duration"])
    if not math.isfinite(duration) or duration<=0: raise ValueError("invalid duration")
    assert any(s["codec_type"]=="video" for s in info["streams"])
    assert any(s["codec_type"]=="audio" for s in info["streams"])
    data=queue.read(transcript)
    rows=[{k:r[k] for k in ("id","start","end","english")} for r in data["segments"]]
    assert rows and all(0<=r["start"]<r["end"]<=duration+0.1 for r in rows)
    if data.get("source_sha256")!=digest:
        raise ValueError("transcript source hash missing or mismatched")
    meta={"source_sha256":digest,"duration":duration,"caption_mode":caption_mode,"rights":rights,"source_url":source_url}
    job_id=queue.digest({"meta":meta,"segments":rows})[:24]
    root=jobs/job_id
    root.mkdir(parents=True,exist_ok=True)
    if (root/"job.json").exists() and queue.read(root/"job.json")!=meta:
        raise ValueError("job metadata mismatch")
    queue.write(root/"transcript.json",{"source_sha256":digest,"segments":rows})
    queue.split(root/"transcript.json",root)
    queue.write(root/"job.json",meta)
    return root

def finish(root,media):
    root=root.resolve(); media=media.resolve()
    meta=queue.read(root/"job.json")
    if sha(media)!=meta["source_sha256"]: raise ValueError("wrong source media")
    out=root/"output"; out.mkdir(exist_ok=True)
    queue.merge(root,out/"teaching.json")
    overlay_v5.render(media,out/"teaching.json",out,meta["duration"],meta["caption_mode"]=="hard")
    # Keep the approved layout; preserve aspect ratio for non-16:9 source.
    vf="scale=1920:1080:force_original_aspect_ratio=decrease:force_divisible_by=2,pad=1920:1080:(ow-iw)/2:(oh-ih)/2,setsar=1,ass=teaching.ass"
    temp=out/"candidate.mp4"
    subprocess.run(["ffmpeg","-nostdin","-v","error","-xerror","-y","-i",str(media),"-vf",vf,"-map","0:v:0","-map","0:a:0","-c:v","libx264","-preset","veryfast","-crf","21","-pix_fmt","yuv420p","-c:a","aac","-b:a","128k","-movflags","+faststart",str(temp)],cwd=out,check=True)
    p=probe(temp)
    v=next(s for s in p["streams"] if s["codec_type"]=="video")
    assert (v["width"],v["height"],v["codec_name"])==(1920,1080,"h264")
    assert any(s["codec_type"]=="audio" for s in p["streams"])
    assert abs(float(p["format"]["duration"])-meta["duration"])<0.5
    subprocess.run(["ffmpeg","-nostdin","-v","error","-xerror","-i",str(temp),"-f","null","-"],check=True)
    final=out/"teaching.mp4"; temp.replace(final)
    queue.write(out/"verification.json",{"sha256":sha(final),"size":final.stat().st_size,"duration":float(p["format"]["duration"]),"review_status":"draft","job_id":root.name})
    return final

def transcribe(media, output, model_name):
    from faster_whisper import WhisperModel
    model=WhisperModel(model_name,device="cpu",compute_type="int8")
    segments,info=model.transcribe(str(media),language="en",vad_filter=True,beam_size=3)
    rows=[]
    for s in segments:
        if s.text.strip():
            rows.append({"id":len(rows)+1,"start":round(s.start,3),"end":round(s.end,3),"english":s.text.strip()})
    queue.write(output,{"source_sha256":sha(media),"segments":rows})

def main():
    p=argparse.ArgumentParser()
    sub=p.add_subparsers(dest="cmd",required=True)
    a=sub.add_parser("transcribe"); a.add_argument("media",type=Path); a.add_argument("output",type=Path); a.add_argument("--model",default="base.en")
    a=sub.add_parser("prepare"); a.add_argument("media",type=Path); a.add_argument("transcript",type=Path); a.add_argument("--jobs",type=Path,default=Path("jobs")); a.add_argument("--caption-mode",choices=["hard","none"],required=True); a.add_argument("--rights",required=True); a.add_argument("--source-url",required=True)
    a=sub.add_parser("status"); a.add_argument("jobs",type=Path)
    a=sub.add_parser("finish"); a.add_argument("job",type=Path); a.add_argument("media",type=Path)
    a=p.parse_args()
    if a.cmd=="transcribe": transcribe(a.media,a.output,a.model)
    elif a.cmd=="prepare": print(prepare(a.media,a.transcript,a.jobs,a.caption_mode,a.rights,a.source_url))
    elif a.cmd=="finish": print(finish(a.job,a.media))
    else:
        for root in sorted(a.jobs.glob("*/manifest.json")):
            print(json.dumps({"job":root.parent.name,"chunks":queue.inspect(root.parent)[1]}))
if __name__=="__main__": main()
