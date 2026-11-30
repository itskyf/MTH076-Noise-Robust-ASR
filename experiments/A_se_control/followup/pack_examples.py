"""Export two offline VIVOS examples with waveform checks."""
import sys

from inputs import DATA, GOLD, audio, dump, lines, sample_hash, write
from run import fused


def main(uid):
    rows = [r for r in lines(GOLD / "vi.jsonl") if r["id"] == uid and r["split"] == "test"]
    assert {r["cfg"] for r in rows} == {"clean", "white0", "rirs0"}
    clean = next(r for r in rows if r["cfg"] == "clean")
    s = audio(clean["raw"])
    for row in rows:
        cfg = row["cfg"]
        if cfg == "clean":
            continue
        y, x = audio(row["raw"]), audio(row["enhancement"]["enh"])
        waves = dict(clean=s, raw=y, enh=x, fixed=fused(y, x, row["weights"]["fixed"]),
                     conf=fused(y, x, row["weights"]["conf"]))
        predictions = dict(row["outputs"], clean=clean["outputs"]["raw"])
        dst = DATA / "demo" / uid / cfg
        results = {}
        for method, wave in waves.items():
            assert sample_hash(wave) == predictions[method]["hash"]
            results[method] = dict(predictions[method], audio=write(dst / f"{method}.wav", wave))
        dump(dst / "case.jsonl", [dict(id=uid, cfg=cfg, ref=row["ref"], ref_norm=row["ref_norm"],
                                      ref_tokens=row["words"], source=row["clean"],
                                      snr_db=row["snr_db"], gain=row["gain"], weights=row["weights"],
                                      outputs=results)])


if __name__ == "__main__":
    main(sys.argv[1])
