"""Vẽ lại figure cho báo cáo và slide từ kết quả đã lưu của Track A (không chạy inference).

Usage (từ checkout có data/gold/A của Track A):
    <python có matplotlib> docs/report/figures/make.py --root <checkout> --style report
    <python có matplotlib> docs/report/figures/make.py --root <checkout> --style slide

Nguồn dữ liệu:
  data/gold/A/metrics_{lv3,w2v}.json                     đánh giá chính thức (TEST, 108 câu)
  data/gold/A/followup/{en,ctc}_summary.json, {en,ctc}.jsonl   chạy lại 0 dB (bảng số liệu đã sửa)
  data/gold/A/followup/en_summary.json                      DSA với phép chiếu hữu hạn
  data/silver/A/followup/demo/VIVOSDEV14_163/*/            âm thanh demo đã lưu
"""
import argparse
import json
from pathlib import Path

import matplotlib

matplotlib.use("Agg")
import matplotlib.pyplot as plt
import numpy as np
import soundfile as sf
from scipy.signal import spectrogram

RAW, ENH, FIXED, CONF, SWITCH = "#257de0", "#f47230", "#00b894", "#6a4ce2", "#ee7fac"
GREY, INK, INK2, GRID, AXIS = "#9a9a9a", "#191919", "#666666", "#e7e7e7", "#c2c2c2"
CONDS = ["clean", "gnoise.3", "gnoise.4", "env_noise.3", "env_noise.4", "env_noise_wham.3", "env_noise_wham.4"]
COND_VI = ["Sạch", "Trắng\n10 dB", "\n0 dB", "MS-SNSD\n10 dB", "\n0 dB", "WHAM!\n10 dB", "\n0 dB"]
NOISE_VI = {"gnoise.4": "Trắng\n0 dB", "env_noise.4": "MS-SNSD\n0 dB", "env_noise_wham.4": "WHAM!\n0 dB"}
MODELS = {"lv3": "Whisper-large-v3", "w2v": "wav2vec2-large-960h"}


def style(fs):
    plt.rcParams.update({
        "font.family": "Noto Sans", "font.size": fs, "axes.titlesize": fs + 1, "axes.labelsize": fs,
        "xtick.labelsize": fs - 1, "ytick.labelsize": fs - 1, "legend.fontsize": fs - 1,
        "text.color": INK, "axes.labelcolor": INK2, "xtick.color": INK2, "ytick.color": INK2,
        "axes.edgecolor": AXIS, "axes.linewidth": 0.8, "figure.facecolor": "white", "axes.facecolor": "white",
    })


def clean(ax, grid="y"):
    for s in ("top", "right"):
        ax.spines[s].set_visible(False)
    ax.grid(axis=grid, color=GRID, linewidth=0.8)
    ax.set_axisbelow(True)
    ax.tick_params(length=0)


def save(fig, *paths):
    for p in paths:
        p.parent.mkdir(parents=True, exist_ok=True)
        fig.savefig(p, dpi=200, bbox_inches="tight")
    plt.close(fig)


def load(root):
    g = root / "data/gold/A"
    d = {"metrics": {k: json.load(open(g / f"metrics_{k}.json"))["test_wer"] for k in MODELS}}
    for k, f in (("lv3", "en"), ("w2v", "ctc")):
        d[f"sum_{k}"] = json.load(open(g / f"followup/{f}_summary.json"))
        d[f"rows_{k}"] = [json.loads(l) for l in open(g / f"followup/{f}.jsonl")]
    return d


def se_effect(d, out, big):
    fig, axs = plt.subplots(1, 2, figsize=(9.2 if big else 7.0, 3.5 if big else 2.7))
    for ax, (k, name) in zip(axs, MODELS.items()):
        m = d["metrics"][k]
        for i, (meth, col, lab) in enumerate((("raw", RAW, "Tín hiệu nhiễu (gốc)"), ("enh", ENH, "Sau tăng cường"))):
            v = np.array([m[c][meth]["wer"] for c in CONDS])
            lo = v - np.array([m[c][meth]["ci95"][0] for c in CONDS])
            hi = np.array([m[c][meth]["ci95"][1] for c in CONDS]) - v
            ax.bar(np.arange(7) + (i - 0.5) * 0.38, v, 0.36, color=col, label=lab, yerr=[lo, hi], error_kw=dict(lw=0.8, ecolor=INK2, capsize=0))
        ax.set_xticks(range(7), COND_VI, fontsize=(12 if big else 8))
        ax.set_title(name, loc="left", color=INK)
        ax.set_ylim(0, ax.get_ylim()[1] * 1.22)
        clean(ax)
    axs[0].set_ylabel("WER trên tập test (%)")
    axs[0].legend(frameon=False, loc="upper left", ncol=1)
    save(fig, out / "se-effect.png")


def fusion_0db(d, out, big):
    conds = ["gnoise.4", "env_noise.4", "env_noise_wham.4"]
    fig, axs = plt.subplots(1, 2, figsize=(9.2 if big else 7.0, 3.7 if big else 2.8))
    ser = (("raw", RAW, "Gốc (nhiễu)"), ("enh", ENH, "Chỉ tăng cường"), ("fixed_w*", FIXED, "OA cố định"), ("oa", CONF, "Conf-OA"))
    for ax, (k, name) in zip(axs, MODELS.items()):
        m = d["metrics"][k]
        for i, (meth, col, lab) in enumerate(ser):
            v = np.array([m[c][meth]["wer"] for c in conds])
            lo = v - np.array([m[c][meth]["ci95"][0] for c in conds])
            hi = np.array([m[c][meth]["ci95"][1] for c in conds]) - v
            ax.bar(np.arange(3) + (i - 1.5) * 0.2, v, 0.18, color=col, label=lab, yerr=[lo, hi], error_kw=dict(lw=0.8, ecolor=INK2, capsize=0))
        ax.set_xticks(range(3), [NOISE_VI[c] for c in conds], fontsize=(12 if big else 9))
        for i, (meth, _, _) in enumerate(ser):
            v = m["gnoise.4"][meth]["wer"]
            ax.text((i - 1.5) * 0.2, m["gnoise.4"][meth]["ci95"][1] + 0.015 * ax.get_ylim()[1], f"{v:.1f}".replace(".", ","), ha="center", va="bottom", fontsize=(11 if big else 7), color=INK2)

        ax.set_title(name, loc="left", color=INK)
        clean(ax)
        top = max(m[c][meth]["ci95"][1] for c in conds for meth in ("raw", "enh", "fixed_w*", "oa"))
        ax.set_ylim(0, top * 1.3)
    axs[0].set_ylabel("WER trên tập test (%)")
    h, l = axs[0].get_legend_handles_labels()
    fig.legend(h, l, frameon=False, loc="upper center", ncol=4, bbox_to_anchor=(0.5, 1.07))
    save(fig, out / "fusion-0db.png")


def tradeoff(d, out, big):
    grid = [("enh", 0.0), ("fixed005", 0.05), ("fixed015", 0.15), ("fixed020", 0.2), ("fixed025", 0.25), ("fixed030", 0.3), ("fixed040", 0.4), ("fixed050", 0.5), ("fixed075", 0.75), ("raw", 1.0)]
    w_fixed = {"lv3": 0.5, "w2v": 0.1}  # khóa "fixed" là trọng số chọn trên dev của từng bộ nhận dạng
    wmed = {"lv3": 0.4977, "w2v": 0.2262}  # trung vị S' của Conf-OA, cùng tập test 0 dB
    fig, axs = plt.subplots(1, 2, figsize=(9.2 if big else 7.0, 3.7 if big else 2.9))
    for ax, (k, name) in zip(axs, MODELS.items()):
        r = d[f"sum_{k}"]["fusion"]["all"]["words"]["rates"]
        have = sorted([(w, r[m]) for m, w in grid if m in r] + [(w_fixed[k], r["fixed"])], key=lambda t: t[0])
        x = [w for w, _ in have]; y = [v["rate"] for _, v in have]
        lo = [v["rate"] - v["ci"][0] for _, v in have]; hi = [v["ci"][1] - v["rate"] for _, v in have]
        ax.errorbar(x, y, yerr=[lo, hi], color=RAW, lw=2, marker="o", ms=5, capsize=0, ecolor=RAW, elinewidth=0.8, alpha=0.95, label="OA với trọng số cố định w")
        c = r["conf"]
        ax.errorbar([wmed[k]], [c["rate"]], yerr=[[c["rate"] - c["ci"][0]], [c["ci"][1] - c["rate"]]], fmt="D", ms=8, color=CONF, capsize=0, elinewidth=0.8, ecolor=CONF, label="Conf-OA (trọng số theo confidence)", zorder=5)
        ax.set_title(name, loc="left", color=INK)
        clean(ax, grid="both")
        ax.set_xlim(-0.07, 1.07); ax.set_ylim(0, max(hi + y) * 1.28)
        ax.annotate(f"{y[0]:.1f}".replace(".", ","), (0, y[0]), xytext=(6, 6), textcoords="offset points", color=INK2, fontsize=(12 if big else 8))
        ax.annotate(f"{y[-1]:.1f}".replace(".", ","), (1, y[-1]), xytext=(-4, 6), textcoords="offset points", ha="right", color=INK2, fontsize=(12 if big else 8))
        ax.annotate(f"{c['rate']:.1f}".replace(".", ","), (wmed[k], c["rate"]), xytext=(10, -14), textcoords="offset points", color=CONF, fontsize=(12 if big else 8), fontweight="bold")
    fig.tight_layout(rect=(0, 0.1, 1, 1))
    fig.supxlabel("Trọng số tín hiệu nhiễu w  (0 = chỉ tăng cường, 1 = chỉ tín hiệu nhiễu)", color=INK2, y=0.02)
    axs[0].set_ylabel("WER trên tập test 0 dB (%)")
    h, l = axs[0].get_legend_handles_labels()
    fig.legend(h, l, frameon=False, loc="upper center", ncol=2, bbox_to_anchor=(0.5, 1.07))
    save(fig, out / "tradeoff-wer.png")


def confidence(d, out, big):
    fig, axs = plt.subplots(2, 2, figsize=(9.6 if big else 7.0, 6.6 if big else 4.9))
    for row, (k, name) in zip(axs, MODELS.items()):
        rows = [r for r in d[f"rows_{k}"] if r["split"] == "test" and r["cfg"] != "clean"]
        cr = np.array([r["outputs"]["raw"]["conf"] for r in rows]); ce = np.array([r["outputs"]["enh"]["conf"] for r in rows])
        er = np.array([r["outputs"]["raw"]["word_edits"] for r in rows]); ee = np.array([r["outputs"]["enh"]["word_edits"] for r in rows])
        s = np.array([r["weights"]["conf"] for r in rows])
        ax = row[0]
        ax.plot([0, 1], [0, 1], color=AXIS, lw=1, zorder=1)
        eq = er == ee; good = (er != ee) & ((cr > ce) == (er < ee))
        ax.scatter(cr[eq], ce[eq], s=(16 if big else 9), color=GREY, alpha=0.75, lw=0, label=f"Hai đầu vào cùng số lỗi ({eq.sum()})")
        ax.scatter(cr[~eq & good], ce[~eq & good], s=(16 if big else 9), color=RAW, alpha=0.85, lw=0, label=f"Confidence xếp đúng ({((~eq) & good).sum()})")
        ax.scatter(cr[~eq & ~good], ce[~eq & ~good], s=(30 if big else 16), facecolor="white", edgecolor=SWITCH, lw=1.4, label=f"Confidence xếp sai ({((~eq) & ~good).sum()})")
        ax.set_xlim(0, 1.02); ax.set_ylim(0, 1.02)
        ax.set_xlabel("Confidence của bản chép sau tăng cường"); ax.set_ylabel("Confidence của bản chép tín hiệu nhiễu")
        ax.set_title(name, loc="left", color=INK)
        clean(ax, grid="both")
        ax.legend(frameon=False, loc="lower right", fontsize=(11 if big else 7))
        ax = row[1]
        ax.hist(s, bins=np.linspace(0, 1, 41), color=CONF, alpha=0.9)
        wstar = d[f"sum_{k}"]["fusion"]["all"]["rank"]["weights"]["fixed"][0]
        ax.axvline(np.median(s), color=INK, lw=1.6, label=f"Trung vị S' = {np.median(s):.3f}".replace(".", ","))
        ax.axvline(wstar, color=FIXED, lw=1.6, ls=(0, (4, 2)), label=f"w cố định chọn trên dev = {wstar:.2f}".replace(".", ","))
        ax.set_xlim(0, 1); ax.set_xlabel("Trọng số của Conf-OA  S' = c_gốc / (c_gốc + c_tăng cường)")
        ax.set_ylabel("Số lượt (câu × nhiễu)")
        ax.set_title("Phân bố trọng số kết hợp", loc="left", color=INK)
        clean(ax, grid="both")
        ax.legend(frameon=True, facecolor="white", edgecolor="none", framealpha=0.92, loc="upper right", fontsize=(11 if big else 7))
        print(f"{name}: n={len(rows)} ties={eq.sum()} correct={(~eq & good).sum()} wrong={(~eq & ~good).sum()} median S'={np.median(s):.4f}")
    fig.tight_layout()
    save(fig, out / "confidence.png")


def dsa(d, out, big):
    sample = d["sum_lv3"]["dsa"]["all"]["unclipped"]
    words = sample["words"]
    assert sample["rows"] == 428 and words["units"] == 9070
    fig, (original, matched) = plt.subplots(
        1, 2, figsize=(9.2, 3.25) if big else (6.35, 2.2), layout="constrained",
    )

    def fmt(value, spec=".2f"):
        return format(value, spec).replace("-", "−").replace(".", ",")

    rates = [words["rates"][name]["rate"] for name in ("target", "target_noise", "target_artifact")]
    bars = original.bar([0, 1, 2], rates, 0.57, color=[GREY, "#2a6f97", "#b5453a"])
    original.bar_label(bars, labels=[fmt(rate) for rate in rates], padding=3)
    original.set_xticks([0, 1, 2], [r"$t$", r"$t + N$", r"$t + A$"])
    original.set(ylabel="WER (%)", ylim=(0, 7.35))
    original.set_title("A   Năng lượng gốc", loc="left")
    clean(original)

    for y, level in enumerate(("noise", "artifact")):
        contrast = words["contrasts"][f"artifact_vs_noise_at_{level}_energy"]
        delta = contrast["delta"]
        lo, hi = contrast["ci"]
        matched.errorbar(delta, y, xerr=[[delta - lo], [hi - delta]], fmt="o",
                         color="#b5453a", capsize=3)
        matched.text((lo + hi) / 2, y + 0.14,
                     f"{fmt(delta, '+.2f')} [{fmt(lo)}; {fmt(hi)}]", ha="center", va="bottom")
    matched.axvline(0, color=INK2, linestyle="--", linewidth=0.8)
    matched.set_yticks([0, 1], [r"Mức của $N$", r"Mức của $A$"])
    matched.set(xlabel="Hiệu WER (pp)", xlim=(-1.15, 5.2), ylim=(-0.42, 1.47))
    matched.set_title("B   Cùng năng lượng", loc="left")
    clean(matched, grid="x")
    save(fig, out / "dsa-main.svg")


def headroom(d, out, big):
    fig, axs = plt.subplots(1, 2, sharey=True, figsize=(9.6 if big else 6.4, 3.9 if big else 3.5))
    items = [("raw", RAW, "Gốc (nhiễu)", False), ("enh", ENH, "Chỉ tăng cường", False), ("switch", SWITCH, "Chọn tín hiệu theo confidence", False),
             ("fixed", FIXED, "OA cố định (w chọn trên dev)", False), ("conf", CONF, "Conf-OA", False),
             ("wer_oa", GREY, "WER-OA (dùng tham chiếu)", True), ("oracle_endpoint", GREY, "Chọn tín hiệu ít lỗi (tham chiếu)", True),
             ("oracle_grid", GREY, "Chọn w tốt nhất từng câu (tham chiếu)", True)]
    for ax, (k, name) in zip(axs, MODELS.items()):
        r = d[f"sum_{k}"]["fusion"]["all"]["words"]["rates"]
        names = [i[2] for i in items][::-1]; vals = [r[i[0]]["rate"] for i in items][::-1]; cols = [i[1] for i in items][::-1]; oracle = [i[3] for i in items][::-1]
        y = np.arange(len(items))
        bars = ax.barh(y, vals, 0.62, color=cols, edgecolor="white", linewidth=0)
        for b, o in zip(bars, oracle):
            if o:
                b.set_hatch("////"); b.set_edgecolor("#6f6f6f"); b.set_linewidth(0)
        for yy, v in zip(y, vals):
            ax.text(v + 0.012 * max(vals), yy, f"{v:.2f}".replace(".", ","), va="center", fontsize=(11 if big else 7.5), color=INK)
        ax.set_yticks(y, names, fontsize=(11.5 if big else 7.6))
        ax.set_xlim(0, max(vals) * 1.22); ax.set_xlabel("WER trên tập test 0 dB (%)")
        ax.set_title(name, loc="left", color=INK)
        clean(ax, grid="x")
    fig.tight_layout()
    save(fig, out / "headroom.png")


def spectro(root, out, big):
    base = root / "data/silver/A/followup/demo/VIVOSDEV14_163"
    panels = [("clean", "Sạch"), ("raw", "Nhiễu (gốc)"), ("enh", "Sau tăng cường"), ("fixed", "Kết hợp cố định w = 0,5")]
    fig, axs = plt.subplots(2, 4, figsize=(11 if big else 8.6, 4.3 if big else 3.4), sharex=True, sharey=True)
    for row, cfg in enumerate(("white0", "rirs0")):
        for col, (m, lab) in enumerate(panels):
            x, sr = sf.read(base / cfg / f"{m}.wav")
            f, t, p = spectrogram(x, sr, window="hann", nperseg=512, noverlap=256, scaling="spectrum")
            db = 10 * np.log10(np.maximum(p, 1e-12))[:257:2]  # gộp mỗi hai dải tần số để ảnh gọn
            axs[row, col].imshow(db, origin="lower", aspect="auto", interpolation="nearest", cmap="Blues", vmin=-92, vmax=-22,
                                 extent=(0, len(x) / sr, 0, f[256] / 1000))
            axs[row, col].set_title(lab, loc="left", color=INK, fontsize=(13 if big else 9.5))
            if col == 0:
                axs[row, 0].set_ylabel(("Nhiễu trắng 0 dB\n" if cfg == "white0" else "Nhiễu điểm RIRS 0 dB\n") + "Tần số (kHz)", fontsize=(12 if big else 8.5))
            for s in ("top", "right"):
                axs[row, col].spines[s].set_visible(False)
            axs[row, col].tick_params(labelsize=(11 if big else 7.5), length=0)
    for col in range(4):
        axs[1, col].set_xlabel("Thời gian (giây)")
    fig.tight_layout()
    save(fig, out / "spectrogram-demo.png")


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--root", type=Path, required=True)
    ap.add_argument("--style", choices=("report", "slide"), default="report")
    ap.add_argument("--out", type=Path, required=True)
    a = ap.parse_args()
    big = a.style == "slide"
    style(14 if big else 7.8)
    d = load(a.root)
    for f in (se_effect, fusion_0db, tradeoff, confidence, headroom, spectro):
        f(d, a.out, big) if f is not spectro else spectro(a.root, a.out, big)
    style(14 if big else 9)
    dsa(d, a.out, big)
    print("wrote", sorted(p.name for p in a.out.iterdir() if p.suffix in {".png", ".svg"}))


if __name__ == "__main__":
    main()
