import json
import hashlib
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0,str(Path(__file__).resolve().parents[1]/"scripts"))
import produce
import queue as std_queue

class ProductionTest(unittest.TestCase):
    def test_end_to_end(self):
        self.assertTrue(hasattr(std_queue,"Queue"))
        with tempfile.TemporaryDirectory() as td:
            base=Path(td)
            for mode,dimensions in (("none","320x180"),("hard","180x320")):
                with self.subTest(mode=mode):
                    media=base/(mode+".mp4")
                    subprocess.run(["ffmpeg","-nostdin","-v","error","-y","-f","lavfi","-i",f"color=c=blue:s={dimensions}:r=12:d=2","-f","lavfi","-i","sine=frequency=440:duration=2","-c:v","libx264","-c:a","aac","-shortest",str(media)],check=True)
                    tr=base/(mode+".json")
                    q=produce.queue
                    q.write(tr,{"source_sha256":produce.sha(media),"segments":[{"id":1,"start":0.1,"end":1.8,"english":"This is a test."}]})
                    root=produce.prepare(media,tr,base/"jobs",mode,"synthetic test fixture","fixture:"+mode)
                    self.assertEqual(root,produce.prepare(media,tr,base/"jobs",mode,"synthetic test fixture","fixture:"+mode))
                    with self.assertRaises(ValueError): produce.finish(root,media)
                    chunk=q.read(root/"manifest.json")["chunks"][0]
                    dest=root/"translated"/(chunk["id"]+".json")
                    row={"id":1,"chinese":"这是一个测试。","vocabulary":"test /test/ 测试","grammar":"This is ... 介绍事物。"}
                    q.write(dest,{"source_digest":"wrong","segments":[row]})
                    with self.assertRaises(ValueError): produce.finish(root,media)
                    q.write(dest,{"source_digest":chunk["source_digest"],"segments":[row]})
                    video=produce.finish(root,media)
                    report=q.read(root/"output/verification.json")
                    self.assertEqual(report["sha256"],produce.sha(video))
                    self.assertEqual(report["size"],video.stat().st_size)
                    self.assertEqual(report["review_status"],"draft")
                    ass=(root/"output/teaching.ass").read_text()
                    self.assertEqual(ass.count("Dialogue:"),6 if mode=="none" else 5)
                    self.assertIn("pos(1270,38)",ass)
                    self.assertNotIn("\\p1",ass)
                    p=produce.probe(video)
                    v=next(s for s in p["streams"] if s["codec_type"]=="video")
                    self.assertEqual((v["width"],v["height"],v["codec_name"]),(1920,1080,"h264"))
                    print(json.dumps({"mode":mode,"input":dimensions,"duration":report["duration"],"bytes":report["size"],"verified":"PASS"}))
if __name__=="__main__": unittest.main()
