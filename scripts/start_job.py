"""Prepare a translation job from a pinned, authorized source. No translation API."""
import argparse
import json
from pathlib import Path
import acquire
import produce
import subtitle_queue as q

def start(url,rights,expected,cache,jobs,caption_mode,model="base.en"):
    cache=Path(cache).resolve()
    jobs=Path(jobs).resolve()
    source=acquire.acquire(url,rights,expected,cache/"source")
    media=Path(source["path"])
    # Cache by source and ASR configuration; reject incompatible transcripts.
    key=q.digest({"source":expected,"model":model,"engine":"faster-whisper-1.2.1","language":"en","vad":True,"beam":3})
    transcript=cache/"transcripts"/(key+".json")
    hit=transcript.is_file()
    if hit:
        data=q.read(transcript)
        if data.get("source_sha256")!=expected or not data.get("segments"):
            raise ValueError("Invalid cached transcript; inspect before retrying")
    else:
        produce.transcribe(media,transcript,model)
    root=produce.prepare(media,transcript,jobs,caption_mode,rights,url)
    manifest,status,_=q.inspect(root)
    pending=[x["id"] for x in status if x["status"]!="complete"]
    return {"job_id":root.name,"job_path":str(root),"source_sha256":expected,"source_cache_hit":source["cache_hit"],"transcript_cache_hit":hit,"segments":sum(c["count"] for c in manifest["chunks"]),"chunks":len(status),"pending":pending}

if __name__=="__main__":
    p=argparse.ArgumentParser()
    p.add_argument("--url",required=True)
    p.add_argument("--rights",required=True)
    p.add_argument("--sha256",required=True)
    p.add_argument("--cache",type=Path,required=True)
    p.add_argument("--jobs",type=Path,required=True)
    p.add_argument("--caption-mode",choices=["hard","none"],required=True)
    p.add_argument("--model",default="base.en")
    a=p.parse_args()
    print(json.dumps(start(a.url,a.rights,a.sha256,a.cache,a.jobs,a.caption_mode,a.model),ensure_ascii=False))
