import hashlib
import io
import sys
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/"scripts"))
import acquire
class Response(io.BytesIO):
    headers={"Content-Type":"video/mp4"}
    def geturl(self): return "https://example.invalid/video.mp4"
class AcquisitionTest(unittest.TestCase):
    def test_cache_and_failures(self):
        data=b"test-media"
        h=hashlib.sha256(data).hexdigest()
        with tempfile.TemporaryDirectory() as td:
            cache=Path(td)
            url="https://example.invalid/video.mp4"
            with patch("acquire.build_opener") as opener:
                opener.return_value.open.return_value=Response(data)
                result=acquire.acquire(url,"synthetic fixture",h,cache)
                self.assertFalse(result["cache_hit"])
                self.assertTrue(acquire.acquire(url,"synthetic fixture",h,cache)["cache_hit"])
                self.assertEqual(opener.return_value.open.call_count,1)
                with self.assertRaises(ValueError): acquire.acquire(url,"",h,cache)
                with self.assertRaises(ValueError): acquire.acquire("http://example.invalid/a","test",h,cache)
                wrong="0"*64
                opener.return_value.open.return_value=Response(data)
                with self.assertRaises(ValueError): acquire.acquire(url,"test",wrong,cache)
                self.assertFalse((cache/(wrong+".media")).exists())
                opener.return_value.open.return_value=Response(data)
                with self.assertRaises(ValueError): acquire.acquire(url,"test",wrong,cache,max_bytes=2)
                self.assertFalse(list(cache.glob(".download-*")))
                Path(result["path"]).write_bytes(b"corrupt")
                opener.return_value.open.return_value=Response(data)
                self.assertFalse(acquire.acquire(url,"synthetic fixture",h,cache)["cache_hit"])
                self.assertEqual(Path(result["path"]).read_bytes(),data)
if __name__=="__main__": unittest.main()
