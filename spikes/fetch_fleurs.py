"""Stream the first N utterances of a FLEURS split without downloading the whole archive."""
import csv, sys, tarfile, urllib.request
from pathlib import Path

lang, split, n = sys.argv[1], sys.argv[2], int(sys.argv[3])
out = Path("data/bronze/fleurs") / lang / split
out.mkdir(parents=True, exist_ok=True)
base = f"https://huggingface.co/datasets/google/fleurs/resolve/main/data/{lang}"
tsv = urllib.request.urlopen(f"{base}/{split}.tsv").read().decode()
(out.parent / f"{split}.tsv").write_text(tsv)
rows = {r[1]: r for r in csv.reader(tsv.splitlines(), delimiter="\t", quoting=csv.QUOTE_NONE)}
got = 0
with urllib.request.urlopen(f"{base}/audio/{split}.tar.gz") as resp, tarfile.open(fileobj=resp, mode="r|gz") as tar:
    for m in tar:
        name = Path(m.name).name
        if not m.isfile() or name not in rows:
            continue
        (out / name).write_bytes(tar.extractfile(m).read())
        got += 1
        if got >= n:
            break
print(lang, split, got, "files ->", out)
