"""Range-fetch selected members of the (stored, uncompressed) RIRS_NOISES zip -> data/bronze/rirs_noises/."""
import io, sys, urllib.request, zipfile
from pathlib import Path

URL = "https://www.openslr.org/resources/28/rirs_noises.zip"
KEEP = ("RIRS_NOISES/pointsource_noises/", "RIRS_NOISES/real_rirs_isotropic_noises/RWCP_type")  # real RIRs from RWCP
N_RIR = int(sys.argv[1]) if len(sys.argv) > 1 else 40


class HttpRange(io.RawIOBase):
    def __init__(self, url):
        self.url, self.pos = url, 0
        self.size = int(urllib.request.urlopen(urllib.request.Request(url, method="HEAD")).headers["Content-Length"])
    def seekable(self): return True
    def readable(self): return True
    def tell(self): return self.pos
    def seek(self, off, whence=0):
        self.pos = off if whence == 0 else self.pos + off if whence == 1 else self.size + off
        return self.pos
    def read(self, n=-1):
        n = self.size - self.pos if n < 0 else min(n, self.size - self.pos)
        if n <= 0: return b""
        req = urllib.request.Request(self.url, headers={"Range": f"bytes={self.pos}-{self.pos + n - 1}"})
        data = urllib.request.urlopen(req).read(); self.pos += len(data); return data
    def readinto(self, b):
        d = self.read(len(b)); b[:len(d)] = d; return len(d)


out = Path("data/bronze/rirs_noises"); out.mkdir(parents=True, exist_ok=True)
zf = zipfile.ZipFile(io.BufferedReader(HttpRange(URL), 1 << 20))
names = sorted((i for i in zf.infolist() if i.filename.startswith(KEEP) and i.filename.endswith(".wav")), key=lambda i: i.filename)
noises = [i for i in names if "pointsource" in i.filename][:30]  # first 30 noise clips are plenty for a spike
rirs = [i for i in names if "RWCP" in i.filename][:: max(1, len([i for i in names if "RWCP" in i.filename]) // N_RIR)][:N_RIR]
for i in noises + rirs:
    dst = out / i.filename
    if not dst.exists():
        dst.parent.mkdir(parents=True, exist_ok=True); dst.write_bytes(zf.read(i))
print(len(zf.infolist()), "members;", len(noises), "noises,", len(rirs), "rirs ->", out)
