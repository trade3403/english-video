"""Bounded download of explicitly authorized, pinned HTTPS media. No site crawling."""
import argparse
import hashlib
import json
import os
import re
import tempfile
import time
from pathlib import Path
from urllib.parse import urlsplit
from urllib.request import Request, build_opener, HTTPRedirectHandler

def validate_url(url):
    p=urlsplit(url)
    if p.scheme!="https" or not p.hostname or p.username or p.password or p.fragment:
        raise ValueError("Use a direct HTTPS media URL without credentials or fragments")

class HTTPSRedirect(HTTPRedirectHandler):
    def redirect_request(self, req, fp, code, msg, headers, newurl):
        validate_url(newurl)
        return super().redirect_request(req,fp,code,msg,headers,newurl)

def sha(path):
    with path.open("rb") as f:
        return hashlib.file_digest(f,"sha256").hexdigest()

def atomic_json(path, data):
    with tempfile.NamedTemporaryFile(mode="w",encoding="utf-8",dir=path.parent,delete=False) as f:
        tmp=Path(f.name)
        json.dump(data,f,ensure_ascii=False,indent=2)
    try: os.replace(tmp,path)
    finally: tmp.unlink(missing_ok=True)

def acquire(url,rights,expected,cache,max_bytes=100*1024*1024,timeout=120):
    validate_url(url)
    if not rights.strip(): raise ValueError("Record the authorization before download")
    if not re.fullmatch(r"[0-9a-f]{64}",expected): raise ValueError("Expected SHA256 is required for pinned sources")
    if max_bytes<=0 or timeout<=0: raise ValueError("Positive limits required")
    cache=Path(cache)
    cache.mkdir(parents=True,exist_ok=True)
    target=cache/(expected+".media")
    hit=target.is_file() and 0<target.stat().st_size<=max_bytes and sha(target)==expected
    if not hit:
        deadline=time.monotonic()+timeout
        req=Request(url,headers={"User-Agent":"EnglishVideoIntegrationTest/1.0 (https://github.com/trade3403/english-video)","Accept-Encoding":"identity"})
        tmp=None
        try:
            with build_opener(HTTPSRedirect()).open(req,timeout=min(timeout,20)) as r:
                validate_url(r.geturl())
                content_type=r.headers.get("Content-Type","").lower()
                if "text/html" in content_type: raise ValueError("HTML is not a media file")
                declared=r.headers.get("Content-Length")
                if declared is not None and not 0<int(declared)<=max_bytes: raise ValueError("Invalid or oversized response")
                with tempfile.NamedTemporaryFile(dir=cache,prefix=".download-",delete=False) as out:
                    tmp=Path(out.name)
                    h=hashlib.sha256()
                    size=0
                    while True:
                        if time.monotonic()>deadline: raise TimeoutError("Download deadline exceeded")
                        block=r.read(65536)
                        if not block: break
                        size+=len(block)
                        if size>max_bytes: raise ValueError("Download exceeded size limit")
                        h.update(block)
                        out.write(block)
                    if not size or h.hexdigest()!=expected: raise ValueError("Source hash mismatch")
            os.replace(tmp,target)
        finally:
            if tmp is not None: tmp.unlink(missing_ok=True)
    # Keep separate provenance for different URLs or rights declarations.
    meta={"source_url":url,"rights":rights,"sha256":expected,"size":target.stat().st_size}
    key=hashlib.sha256(json.dumps(meta,sort_keys=True).encode()).hexdigest()
    atomic_json(cache/(key+".json"),meta)
    return {**meta,"path":str(target.resolve()),"cache_hit":hit}

if __name__=="__main__":
    p=argparse.ArgumentParser()
    p.add_argument("--url",required=True)
    p.add_argument("--rights",required=True)
    p.add_argument("--sha256",required=True)
    p.add_argument("--cache",type=Path,required=True)
    p.add_argument("--max-bytes",type=int,default=100*1024*1024)
    p.add_argument("--timeout",type=int,default=120)
    a=p.parse_args()
    print(json.dumps(acquire(a.url,a.rights,a.sha256,a.cache,a.max_bytes,a.timeout),ensure_ascii=False))
