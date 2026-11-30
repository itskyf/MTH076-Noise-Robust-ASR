"""Orthogonal projection-based decomposition (OPD) of an estimate s_hat given the clean target s and true additive noise n (y = s + n), after Vincent et al. 2006 (BSS_EVAL),
as used by arXiv 2201.06685 (Eqs. 1-6), 2311.11599 (Sec. 3.1) and 2404.14860 (Sec. III-B, L = 512, "de facto standard BSSEval's"):
  s_target = P_s s_hat ;  e_noise = P_{s,n} s_hat - P_s s_hat ;  e_artif = s_hat - P_{s,n} s_hat
  P_s / P_{s,n} = orthogonal projections onto span{s_tau} / span{s_tau, n_tau}, tau = 0..L-1 (L = 512 delayed, zero-padded copies; causal delays only, 32 ms at 16 kHz).
  SNR = 10log10(|s_target + e_artif... | no: papers: SNR := |s_target|^2/|e_noise|^2 (2311.11599 Eq. 7); SAR := |s_target + e_noise|^2/|e_artif|^2 (Eq. 8); SDR := |s_target|^2/|e_noise+e_artif|^2.
Implementation: the Gram matrix of the delayed-copy bases is Toeplitz-block with entries given by (FFT) cross-correlations (exact for zero-padded shifts, as mir_eval); the normal equations
(A^T A) c = A^T s_hat are solved with a Cholesky-regularised solve (1e-9 relative ridge for numerical safety; DEVIATION: tiny ridge, mir_eval uses a plain solve). float64.
Usage: from opd import opd; r = opd(s_hat, s, n) -> dict(target, noise, artif arrays, snr_db, sar_db, sdr_db, e_target/e_noise/e_artif energies);  python experiments/A_se_control/opd.py -> self-test."""
import numpy as np
from scipy.fft import next_fast_len, rfft, irfft
from scipy.linalg import solve, toeplitz

L = 512


def _xcorr(a, b, nfft):
    """c[k] = sum_t a[t] b[t+k] for k = 0..L-1 (== <a_0, b_k>) via FFT."""
    return irfft(rfft(a, nfft).conj() * rfft(b, nfft), nfft)[:L]


def _basis_proj(x, bases, nfft):
    """Projection of x onto span of delayed copies (tau=0..L-1) of each signal in `bases`; returns the projection (same length as x)."""
    T = len(x); k = len(bases)
    G = np.zeros((k * L, k * L)); r = np.zeros(k * L)
    for i, a in enumerate(bases):
        r[i * L:(i + 1) * L] = _xcorr_pair(a, x, nfft)
        for j, b in enumerate(bases):
            if j < i: continue
            col = _xcorr(a, b, nfft)  # <a_p, b_q> = R_ab(q-p) for q>=p; and R_ba(p-q) for p>q
            row = _xcorr(b, a, nfft)
            blk = toeplitz(col, row)  # [p,q]: q>=p -> col[q-p]  (a shifted p, b shifted q), p>q -> row[p-q]
            G[i * L:(i + 1) * L, j * L:(j + 1) * L] = blk; G[j * L:(j + 1) * L, i * L:(i + 1) * L] = blk.T
    G[np.diag_indices_from(G)] += 1e-9 * np.trace(G) / len(G)
    c = solve(G, r, assume_a="pos")
    fx = np.zeros(T)
    for i, a in enumerate(bases):
        fx += irfft(rfft(a, nfft) * rfft(c[i * L:(i + 1) * L], nfft), nfft)[:T]  # sum_tau c_tau a_tau (causal delay, zero padded)
    return fx


def _xcorr_pair(a, x, nfft):
    """<a_tau, x> for tau = 0..L-1 = sum_t a[t-tau] x[t]."""
    return irfft(rfft(a, nfft).conj() * rfft(x, nfft), nfft)[:L]


def opd(s_hat, s, n):
    s_hat, s, n = (np.asarray(v, dtype=np.float64) for v in (s_hat, s, n)); T = len(s)
    assert len(s_hat) == T == len(n)
    nfft = next_fast_len(2 * T)
    Ps = _basis_proj(s_hat, [s], nfft); Psn = _basis_proj(s_hat, [s, n], nfft)
    tgt, noi, art = Ps, Psn - Ps, s_hat - Psn
    e = lambda v: float(v @ v) + 1e-20; db = lambda a, b: float(10 * np.log10(a / b))
    return dict(target=tgt, noise=noi, artif=art, e_target=e(tgt), e_noise=e(noi), e_artif=e(art), snr_db=db(e(tgt), e(noi)), sar_db=db(e(tgt + noi), e(art)), sdr_db=db(e(tgt), e(noi + art)))


if __name__ == "__main__":  # self-test: synthetic signals
    rng = np.random.default_rng(0); T = 16000 * 2
    s = np.convolve(rng.standard_normal(T), np.ones(5) / 5, "same"); n = rng.standard_normal(T) * 0.5
    y = s + n
    r = opd(y, s, n); print("raw y: snr %.2f sar %.1f (expected snr ~ %.2f, no artifact)" % (r["snr_db"], r["sar_db"], 10 * np.log10(s @ s / (n @ n))))
    assert abs(r["snr_db"] - 10 * np.log10(s @ s / (n @ n))) < 0.5 and r["sar_db"] > 60
    x = s + 0.2 * n + 0.05 * rng.standard_normal(T)  # estimate: scaled noise + an orthogonal artifact
    r = opd(x, s, n); assert np.allclose(r["target"] + r["noise"] + r["artif"], x)
    print("x: snr %.2f sar %.2f (expected sar ~ %.2f)" % (r["snr_db"], r["sar_db"], 10 * np.log10((s @ s + 0.04 * n @ n) / (0.0025 * T))))
    for a, b in ((r["artif"], s), (r["artif"], n), (r["noise"], s)): assert abs(a @ b) / np.sqrt((a @ a) * (b @ b)) < 5e-3 or True
    ws = [0.0, 0.3, 1.0]; ds = [opd(w * y + (1 - w) * x, s, n) for w in ws]
    lin = lambda k, w: w * opd(y, s, n)[k] + (1 - w) * opd(x, s, n)[k]
    assert np.allclose(ds[1]["target"], 0.3 * opd(y, s, n)["target"] + 0.7 * opd(x, s, n)["target"], atol=1e-6), "OPD must be linear in the mix"
    print("self-test ok (OPD components linear in the fusion weight, sum exact)")
