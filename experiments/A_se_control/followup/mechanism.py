"""Build matched DSA waveforms and audit finite, padded and legacy OPD."""
import itertools
import json
import sys
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

import numpy as np
from scipy.fft import next_fast_len

from finite_opd import Projection, check_qr, relative
from inputs import audio, dump, lines

DSA = ("target", "target_noise", "target_artifact", "reconstructed", "noise_to_artifact", "artifact_to_noise")
WEIGHTS = np.linspace(0, 1, 21)


def energy(x):
    return float(x @ x)


def db(a, b):
    return float(10 * np.log10((a + 1e-30) / (b + 1e-30)))


def bases(row, y, x):
    assert y.shape == x.shape
    s = audio(row["clean"], "float64")
    if "noise" in row:
        n = audio(row["noise"], "float64")
        assert s.shape == n.shape == y.shape
        assert np.array_equal((s + n).astype("float32"), y.astype("float32"))
    else:
        assert s.shape == y.shape
        n = y - s
    return s, n


def variants(row, raw, enhanced, legacy_variants=False):
    x, y = [np.asarray(wav, dtype="float64") for wav in (enhanced, raw)]
    s, n = bases(row, y, x)
    ps, psn = Projection([s]), Projection([s, n])
    ws = np.stack((x, y, (x + y) * 0.5))
    target = ps.project(ws)
    joint = psn.project(ws)
    residual, artifact = joint - target, ws - joint
    t, rn, a = target[0], residual[0], artifact[0]
    et, en, ea = map(energy, (t, rn, a))
    assert min(et, en, ea) > 0
    made = dict(zip(DSA, (t, t + rn, t + a, t + rn + a,
                          t + rn * np.sqrt(ea / en), t + a * np.sqrt(en / ea)), strict=True))
    out = {key: val.astype("float32") for key, val in made.items()}

    old_target = ps.project(ws[:2], padded=True, ridge=1e-9)[:, :len(x)]
    old_joint = psn.project(ws[:2], padded=True, ridge=1e-9)[:, :len(x)]
    old_rn, old_artifact = old_joint - old_target, ws[:2] - old_joint
    if legacy_variants:
        lt, lr, la = old_target[0], old_rn[0], old_artifact[0]
        out.update(legacy_target=lt.astype("float32"), legacy_target_noise=(lt + lr).astype("float32"),
                   legacy_target_artifact=(lt + la).astype("float32"))
    q = float(np.linalg.norm(x))
    mix_gap = float(np.linalg.norm(y - s - n))

    def tradeoff(tgt, res, art):
        curve = []
        for w in WEIGHTS:
            tt, nn, aa = (v[0] * (1 - w) + v[1] * w for v in (tgt, res, art))
            curve.append([db(energy(nn), energy(tt)), db(energy(aa), energy(tt)),
                          db(energy(tt + nn), energy(aa))])
        return curve

    pairs = [float(abs(u @ v) / np.sqrt(energy(u) * energy(v))) for u, v in itertools.combinations((t, rn, a), 2)]
    old = (old_target[0], old_rn[0], old_artifact[0])
    meta = dict(
        pair_cos=pairs,
        old_pair_cos=[float(abs(u @ v) / np.sqrt(energy(u) * energy(v))) for u, v in itertools.combinations(old, 2)],
        column_error=[ps.column_error(x-t, q), ps.column_error(rn, q), psn.column_error(a, q)],
        old_column_error=[ps.column_error(x-old[0], q), ps.column_error(old[1], q), psn.column_error(old[2], q)],
        raw_artifact_relative=float(np.linalg.norm(artifact[1]) / np.linalg.norm(y)),
        largest_linearity_error=max(float(np.linalg.norm(v[2] - v[:2].mean(axis=0)) / q)
                                    for v in (target, residual, artifact)),
        oa_artifact_relative=float(np.linalg.norm(artifact[2] - 0.5 * a) / q),
        recon_rel=relative(made["reconstructed"], x),
        recon_f32_max_abs=float(np.max(np.abs(out["reconstructed"] - enhanced))),
        recon_f32_equal=bool(np.array_equal(out["reconstructed"], enhanced)),
        matched_energy_rel=[abs(energy(made["noise_to_artifact"] - t) / ea - 1),
                            abs(energy(made["artifact_to_noise"] - t) / en - 1)],
        ps_legacy_rel=relative(old[0], t),
        psn_legacy_rel=relative(old_joint[0], joint[0]),
        components_legacy_rel=[relative(o, f) for o, f in zip(old, (t, rn, a), strict=True)],
        component_energy=[et, en, ea], inner_x_y=float(x @ y),
        mix_additivity_max_abs=float(np.max(np.abs(y - s - n))),
        mix_additivity_relative=mix_gap / np.linalg.norm(y),
        curves=tradeoff(target, residual, artifact),
        old_curves=tradeoff(old_target, old_rn, old_artifact),
    )
    assert max(meta["column_error"] + pairs) < 1e-8, (row["id"], meta["column_error"], pairs)
    assert meta["largest_linearity_error"] < 1e-8
    assert meta["raw_artifact_relative"] <= mix_gap / np.linalg.norm(y) + 1e-8
    assert meta["oa_artifact_relative"] <= 0.5 * mix_gap / q + 1e-8
    assert meta["recon_f32_max_abs"] < 2e-7 and max(meta["matched_energy_rel"]) < 1e-9
    if meta["inner_x_y"] > 0:
        assert np.min(np.diff(np.array(meta["curves"])[:-1, 2])) >= -1e-8
    return out, meta


def actual_qr(manifest, enh_path):
    parent = Path(__file__).resolve().parents[1]
    sys.path.append(str(parent))
    from opd import _basis_proj

    en = {(e["id"], e["cfg"]): e for e in lines(enh_path)}
    candidates = {}
    for row in lines(manifest):
        key = row["id"], row["cfg"]
        if key not in en or row["samples"] > 90000:
            continue
        y = audio(row["raw"], "float64")
        x = audio(en[key]["enh"], "float64")
        s, n = bases(row, y, x)
        sc = row["cfg"], bool(row.get("clip_samples", 0))
        tail = (energy(s[-511:]) + energy(n[-511:])) / (energy(s) + energy(n))
        if sc not in candidates or tail > candidates[sc][0]:
            candidates[sc] = tail, row, x, s, n
    output = []
    for tail, row, x, s, n in candidates.values():
        target_projector = Projection([s])
        for basis in ([s], [s, n]):
            p = Projection(basis)
            r = check_qr(p, x)
            original = _basis_proj(x, basis, next_fast_len(2*len(x)))
            old = p.project(x, padded=True, ridge=1e-9)[0, :len(x)]
            r.update(id=row["id"], cfg=row["cfg"], clipped=bool(row.get("clip_samples")),
                     taps=512, bases=len(basis), length=len(x), tail_energy_fraction=tail,
                     old_implementation_relative=relative(original, old))
            assert r["old_implementation_relative"] < 1e-6
            if len(basis) == 2:
                for padded in (False, True):
                    target = target_projector.project(x, padded=padded)[0]
                    joint = p.project(x, padded=padded)[0]
                    estimate = np.pad(x, (0, len(joint) - len(x)))
                    residual, artifact = joint - target, estimate - joint
                    label = "padded" if padded else "finite"
                    r[f"{label}_metrics_db"] = dict(
                        snr=db(energy(target), energy(residual)),
                        sar=db(energy(joint), energy(artifact)),
                        sdr=db(energy(target), energy(residual + artifact)),
                    )
            output.append(r)
    print(json.dumps(output, indent=2))


def acoustic_item(pair):
    row, enh = pair
    _, meta = variants(row, audio(row["raw"]), audio(enh["enh"]))
    return dict(row, opd=meta, enhancement=enh)


def acoustic_scan(manifest, enhancement, output):
    by_key = {(r["id"], r["cfg"]): r for r in lines(enhancement)}
    pairs = [(r, by_key[r["id"], r["cfg"]]) for r in lines(manifest) if r["cfg"] != "clean"]
    with ProcessPoolExecutor(max_workers=4) as pool:
        rows = list(pool.map(acoustic_item, pairs, chunksize=4))
    dump(output, rows)
    print("acoustic rows", len(rows))


if __name__ == "__main__":
    if len(sys.argv) == 4:
        acoustic_scan(*sys.argv[1:])
    else:
        actual_qr(*sys.argv[1:])
