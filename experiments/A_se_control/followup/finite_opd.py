"""Finite-length single-target OPD. Run this file for synthetic QR checks."""
import json
import warnings

import numpy as np
from scipy.fft import irfft, next_fast_len, rfft
from scipy.linalg import LinAlgError, LinAlgWarning, lstsq, solve, toeplitz


def delayed(bases, taps):
    """Explicit T × (number of bases × taps) matrix, for QR and rank fallback."""
    return np.column_stack([
        np.lib.stride_tricks.sliding_window_view(np.pad(a, (taps - 1, 0)), taps)[:, ::-1]
        for a in bases
    ])


class Projection:
    def __init__(self, bases, taps=512):
        self.bases = np.asarray(bases, dtype=np.float64)
        count, self.length = self.bases.shape
        assert 1 <= taps <= self.length and np.isfinite(self.bases).all()
        self.taps = taps
        self.nfft = next_fast_len(self.length * 2 - 1)
        self.fft = rfft(self.bases, self.nfft)
        self.gram = np.empty((count * taps, count * taps))
        for i in range(count):
            a = slice(i * taps, (i + 1) * taps)
            for j in range(i, count):
                b = slice(j * taps, (j + 1) * taps)
                corr = irfft(self.fft[i].conj() * self.fft[j], self.nfft)
                block = toeplitz(corr[:taps], np.r_[corr[0], corr[:-(taps):-1]])
                self.gram[a, b] = block
                self.gram[b, a] = block.T
        # The full convolution Gram includes responses beyond the T-sample support.
        tail = np.column_stack([
            toeplitz(np.zeros(taps - 1), np.r_[0.0, a[::-1][:taps - 1]])
            for a in self.bases
        ]) if taps > 1 else np.empty((0, count))
        self.finite = self.gram - tail.T @ tail

    def dots(self, x):
        x_fft = rfft(np.atleast_2d(x), self.nfft)
        corr = irfft(self.fft[:, None, :].conj() * x_fft[None, :, :], self.nfft)
        return corr[:, :, :self.taps].transpose(0, 2, 1).reshape(len(self.gram), -1)

    def project(self, x, *, padded=False, ridge=0.0):
        """With padded=True retain the T+L−1 samples for a consistent padded convention."""
        x = np.atleast_2d(np.asarray(x, dtype=np.float64))
        assert x.shape[1] == self.length and np.isfinite(x).all()
        gram = self.gram if padded else self.finite
        regularized = gram + np.eye(len(gram)) * (ridge * np.trace(gram) / len(gram)) if ridge else gram
        try:
            with warnings.catch_warnings():
                warnings.simplefilter("error", LinAlgWarning)
                weights = solve(regularized, self.dots(x), assume_a="pos")
        except (LinAlgError, LinAlgWarning):
            if padded or ridge:
                raise
            design = delayed(self.bases, self.taps)
            return (design @ lstsq(design, x.T, cond=1e-12, lapack_driver="gelsy")[0]).T
        weights = weights.reshape(len(self.bases), self.taps, len(x)).transpose(0, 2, 1)
        size = self.length + self.taps - 1 if padded else self.length
        return irfft(np.sum(self.fft[:, None, :] * rfft(weights, self.nfft), axis=0), self.nfft)[:, :size]

    def column_error(self, residual, scale):
        """Maximum delayed-column dot, normalized by each column's norm and scale."""
        denom = np.sqrt(np.maximum(self.finite.diagonal(), 0)) * scale
        dots = np.abs(self.dots(residual)).ravel()
        return float(np.divide(dots, denom, out=np.zeros_like(dots), where=denom > 0).max())


def relative(a, b):
    return float(np.linalg.norm(a - b) / max(np.linalg.norm(b), 1e-30))


def check_qr(projector, x):
    design = delayed(projector.bases, projector.taps)
    qr_fit = design @ lstsq(design, x, cond=1e-12, lapack_driver="gelsy")[0]
    finite = projector.project(x)[0]
    legacy = projector.project(x, padded=True, ridge=1e-9)[0, :len(x)]
    padded_design = delayed(np.pad(projector.bases, ((0, 0), (0, projector.taps - 1))), projector.taps)
    padded_x = np.pad(x, (0, projector.taps - 1))
    padded_qr = padded_design @ lstsq(padded_design, padded_x, cond=1e-12, lapack_driver="gelsy")[0]
    padded = projector.project(x, padded=True)[0]
    result = dict(finite_qr_relative=relative(finite, qr_fit),
                  finite_qr_max_abs=float(np.max(np.abs(finite - qr_fit))),
                  legacy_finite_relative=relative(legacy, finite),
                  gram_relative=relative(projector.finite, design.T @ design),
                  padded_qr_relative=relative(padded, padded_qr),
                  padded_length=len(padded),
                  padded_tail_relative=float(np.linalg.norm(padded[len(x):]) / np.linalg.norm(padded)),
                  gram_condition=float(np.linalg.cond(projector.finite)),
                  finite_ridge_projection_relative=relative(projector.project(x, ridge=1e-9)[0], finite))
    assert result["finite_qr_relative"] < 1e-6
    assert result["gram_relative"] < 1e-11
    assert result["padded_qr_relative"] < 1e-6
    return result


def synthetic():
    rng = np.random.default_rng(0)
    results = []
    for taps, length in ((128, 1000), (512, 5000)):
        s, n, estimate = rng.normal(size=(3, length))
        for bases in ([s], [s, n]):
            proj = Projection(bases, taps)
            row = check_qr(proj, estimate)
            fit = proj.project(estimate)[0]
            row.update(length=length, taps=taps, bases=len(bases),
                       column_error=proj.column_error(estimate - fit, np.linalg.norm(estimate)))
            assert row["column_error"] < 1e-10
            results.append(row)
    # An exactly redundant basis checks that the rank-deficient fallback still projects.
    s, x = rng.normal(size=(2, 500))
    p = Projection([s, s], 32)
    assert relative(p.project(x)[0], Projection([s], 32).project(x)[0]) < 1e-10
    return results


if __name__ == "__main__":
    print(json.dumps(synthetic(), indent=2))
