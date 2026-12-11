"""Deterministic subtitle chunks and resumable translation validation."""
import argparse
import hashlib
import json
from pathlib import Path

def read(p):
    return json.loads(p.read_text(encoding="utf-8"))

def write(p, data):
    p.parent.mkdir(parents=True, exist_ok=True)
    tmp = p.with_suffix(".tmp")
    tmp.write_text(json.dumps(data, ensure_ascii=False, indent=2)+"\n", encoding="utf-8")
    tmp.replace(p)

def digest(data):
    return hashlib.sha256(json.dumps(data, ensure_ascii=False, sort_keys=True, separators=(",",":")).encode()).hexdigest()

def split(source, root, max_chars=1800, max_seconds=120):
    if max_chars <= 0 or max_seconds <= 0:
        raise ValueError("positive limits required")
    data = read(source)
    rows = data["segments"]
    if not rows:
        raise ValueError("empty transcript")
    seen = set()
    end = 0
    groups, current = [], []
    for r in rows:
        if r["id"] in seen or not (end <= r["start"] < r["end"]) or not r["english"].strip():
            raise ValueError("invalid source segment")
        seen.add(r["id"])
        end = r["end"]
        if len(r["english"]) > max_chars or r["end"]-r["start"] > max_seconds:
            raise ValueError("oversized single segment: resegment upstream")
        if current and (sum(len(x["english"]) for x in current)+len(r["english"]) > max_chars or r["end"]-current[0]["start"] > max_seconds):
            groups.append(current)
            current=[]
        current.append({k:r[k] for k in ("id","start","end","english")})
    if current:
        groups.append(current)
    manifest = {"source_digest":digest(rows), "source_sha256":data.get("source_sha256"), "chunks":[]}
    for i,g in enumerate(groups,1):
        key=f"{i:04}"
        payload=[{"id":r["id"],"english":r["english"]} for r in g]
        # Bind the translation to timestamps as well as source text.
        h=digest(g)
        manifest["chunks"].append({"id":key,"source_digest":h,"count":len(g)})
    mp=root/"manifest.json"
    if mp.exists() and read(mp)!=manifest:
        raise ValueError("job already exists with different source or chunk layout")
    for meta,g in zip(manifest["chunks"],groups):
        key=meta["id"]
        write(root/"source"/(key+".json"),g)
        write(root/"pending"/(key+".json"),{"source_digest":meta["source_digest"],"segments":[{"id":r["id"],"english":r["english"]} for r in g]})
    write(mp,manifest)
    return manifest

def inspect(root):
    manifest=read(root/"manifest.json")
    result=[]
    merged=[]
    for c in manifest["chunks"]:
        key=c["id"]
        src=read(root/"source"/(key+".json"))
        if digest(src)!=c["source_digest"] or len(src)!=c["count"]:
            raise ValueError("source integrity failure "+key)
        p=root/"translated"/(key+".json")
        if not p.exists():
            result.append({"id":key,"status":"pending"})
            continue
        try:
            t=read(p)
            out=t["segments"]
            if t["source_digest"]!=c["source_digest"] or [x["id"] for x in out]!=[x["id"] for x in src]:
                raise ValueError("digest or ID mismatch")
            for x in out:
                for k in ("chinese","vocabulary","grammar"):
                    if not isinstance(x[k],str) or not x[k].strip():
                        raise ValueError("missing field "+k)
            merged.extend({**r,**{k:x[k] for k in ("chinese","vocabulary","grammar")}} for r,x in zip(src,out))
            result.append({"id":key,"status":"complete"})
        except (ValueError,KeyError,TypeError,AttributeError) as e:
            result.append({"id":key,"status":"invalid","error":str(e)})
    return manifest,result,merged

def merge(root, output):
    m,s,rows=inspect(root)
    if any(x["status"]!="complete" for x in s):
        raise ValueError("incomplete or invalid translations")
    write(output,{"source_sha256":m["source_sha256"],"review_status":"draft_asr_not_audio_reviewed","segments":rows})

def main():
    p=argparse.ArgumentParser()
    sub=p.add_subparsers(dest="cmd",required=True)
    a=sub.add_parser("split"); a.add_argument("source",type=Path); a.add_argument("root",type=Path); a.add_argument("--max-chars",type=int,default=1800); a.add_argument("--max-seconds",type=int,default=120)
    a=sub.add_parser("status"); a.add_argument("root",type=Path)
    a=sub.add_parser("merge"); a.add_argument("root",type=Path); a.add_argument("output",type=Path)
    a=p.parse_args()
    if a.cmd=="split": print(json.dumps(split(a.source,a.root,a.max_chars,a.max_seconds)))
    elif a.cmd=="status": print(json.dumps(inspect(a.root)[1]))
    else: merge(a.root,a.output)
if __name__=="__main__": main()
