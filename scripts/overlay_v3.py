"""V4 fixed upper-right teaching text; no background or adaptive hiding."""
import argparse
import hashlib
import json
import textwrap
from pathlib import Path

# Fixed left-aligned column in upper-right, 40 px right margin.
X=1270
VOCAB_TITLE=38
VOCAB_TEXT=86
GRAMMAR_TITLE=250
GRAMMAR_TEXT=298
FONT=34
def stamp(t):
    h,cs=divmod(round(t*100),360000); m,cs=divmod(cs,6000); s,cs=divmod(cs,100)
    return f"{h}:{m:02}:{s:02}.{cs:02}"
def clean(s):
    return s.replace("\\","/").replace("{","(").replace("}",")").replace("\n"," ")
def wrap(s,n):
    return r"\N".join(textwrap.wrap(clean(s),width=n,break_long_words=True,break_on_hyphens=False))
HEADER="""[Script Info]
ScriptType: v4.00+
PlayResX: 1920
PlayResY: 1080
WrapStyle: 2
ScaledBorderAndShadow: yes
[V4+ Styles]
Format: Name, Fontname, Fontsize, PrimaryColour, SecondaryColour, OutlineColour, BackColour, Bold, Italic, Underline, StrikeOut, ScaleX, ScaleY, Spacing, Angle, BorderStyle, Outline, Shadow, Alignment, MarginL, MarginR, MarginV, Encoding
Style: Main,Noto Sans CJK SC,42,&H00FFFFFF,&H00FFFFFF,&H00101010,&H00101010,0,0,0,0,100,100,0,0,1,3,1,7,0,0,0,1
[Events]
Format: Layer, Start, End, Style, Name, MarginL, MarginR, MarginV, Effect, Text
"""

def fit(text):
    # Choose the largest size that fits the fixed column and three-line area.
    # Treat every code point as a full em for conservative width bounds.
    for size in range(FONT,19,-2):
        width=(1920-X-40-8)//size
        result=textwrap.wrap(clean(text),width=width,break_long_words=True,break_on_hyphens=False)
        if result and len(result)<=3:
            return size,result
    raise ValueError("Teaching text cannot fit fixed column even at minimum font size")

def render(source, teaching, output):
    d=json.loads(Path(teaching).read_text())
    assert hashlib.sha256(Path(source).read_bytes()).hexdigest()==d["source_sha256"]
    output=Path(output); output.mkdir(parents=True,exist_ok=True)
    events=[]; reports=[]
    def event(a,b,tags,s):
        events.append(f"Dialogue: 1,{stamp(a)},{stamp(b)},Main,,0,0,0,,{{{tags}}}{s}")
    for r in d["segments"]:
        a,b=r["start"],min(r["end"],58.67)
        assert 0<=a<b
        event(a,b,r"\an2\pos(960,855)\fs48\bord4\shad1\c&H80D9FF&",wrap(r["chinese"],34))
        for title,ty,by,key in (("重点单词",VOCAB_TITLE,VOCAB_TEXT,"vocabulary"),("语法解析",GRAMMAR_TITLE,GRAMMAR_TEXT,"grammar")):
            event(a,b,rf"\an7\pos({X},{ty})\fs36\c&H80D9FF&",title)
            size,body=fit(r[key])
            event(a,b,rf"\an7\pos({X},{by})\fs{size}",r"\N".join(body))
        reports.append({"id":r["id"],"vocabulary_position":[X,VOCAB_TEXT],"grammar_position":[X,GRAMMAR_TEXT],"background":False})
    (output/"teaching.ass").write_text(HEADER+"\n".join(events)+"\n",encoding="utf-8")
    (output/"layout.json").write_text(json.dumps(reports,indent=2),encoding="utf-8")
    assert len(events)==5*len(reports)
    print(json.dumps({"segments":len(reports),"vocabulary_visible":len(reports),"grammar_visible":len(reports),"both_visible":len(reports),"fixed_position":True,"background":False}))
def selftest():
    assert X>=960 and X+17*FONT+8<=1920
    assert VOCAB_TEXT+3*50<GRAMMAR_TITLE
    assert GRAMMAR_TEXT+3*50<700
    rows=json.loads(Path("translated/nasa-demo.json").read_text())["segments"]
    for r in rows:
        for key in ("vocabulary","grammar"):
            size,body=fit(r[key])
            assert len(body)<=3
            assert all(len(line)*size<=1920-X-40-8 for line in body)
    print(f"all {len(rows)} real subtitle segments fit fixed column: PASS")
    print("fixed upper-right column, text bounds, no adaptive hiding: PASS")
if __name__=="__main__":
    p=argparse.ArgumentParser()
    p.add_argument("--selftest",action="store_true")
    p.add_argument("--source",default="source.webm")
    p.add_argument("--teaching",default="translated/nasa-demo.json")
    p.add_argument("--output",default="output")
    a=p.parse_args()
    if a.selftest: selftest()
    else: render(a.source,a.teaching,a.output)
