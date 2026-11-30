"""Render report figures from the formal results and follow-up JSON artifacts."""
import json
from pathlib import Path

import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
import numpy as np

from inputs import GOLD, lines
from mechanism import WEIGHTS

OUT = Path(__file__).parent / "figures"
CFG = ("gnoise.4", "env_noise.4", "env_noise_wham.4")
COL = ("#005b88", "#c45c27", "#587e55")
NAMES = ("Trắng", "MS-SNSD", "WHAM")


def read(path):
    return json.loads(Path(path).read_text())


def save(fig, name):
    OUT.mkdir(exist_ok=True)
    fig.tight_layout()
    for suffix in ("pdf", "png"):
        fig.savefig(OUT / f"{name}.{suffix}", dpi=170, bbox_inches="tight")
    plt.close(fig)


def fixed_conf():
    conditions = ("all", "clean", "gnoise.4", "env_noise.4", "env_noise_wham.4",
                  "gnoise.3", "env_noise.3", "env_noise_wham.3")
    labels = ("Gộp", "Sạch", "Trắng\n0 dB", "MS-SNSD\n0 dB", "WHAM\n0 dB",
              "Trắng\n10 dB", "MS-SNSD\n10 dB", "WHAM\n10 dB")
    fig, axes = plt.subplots(3, 1, figsize=(8.6, 5.2), sharex=True, sharey=True)
    for ax, key, title, color in zip(axes, ("lv3", "small", "w2v"),
            ("Whisper-large-v3   w = 0,50", "Whisper-small   w = 0,25", "wav2vec2-large   w = 0,10"),
            COL, strict=True):
        data = read(GOLD.parent / f"metrics_{key}.json")["paired_diff"]
        d = [data.get(f"{c}: oa - fixed_w*") for c in conditions]
        x = [i for i, v in enumerate(d) if v]
        items = [v for v in d if v]
        effect = np.array([v["diff_pp"] for v in items])
        lo, hi = np.array([v["ci95"] for v in items]).T
        ax.axhline(0, color="0.60", linewidth=.8)
        ax.errorbar(x, effect, yerr=[effect - lo, hi - effect], color=color, fmt="o",
                    capsize=3, markersize=4, linewidth=1.2)
        ax.set_title(title, loc="left", fontsize=10)
        ax.spines[["top", "right"]].set_visible(False)
    axes[-1].set_xticks(range(len(labels)), labels)
    fig.supylabel("Conf-OA − trọng số cố định (điểm % WER)", fontsize=10)
    save(fig, "fixed_vs_conf")


def tradeoff():
    panels = []
    for tag, title in (("en", "SRB · 0 dB"), ("en10", "SRB · 10 dB")):
        p = GOLD / f"acoustic_{tag}.jsonl"
        if p.exists():
            valid = [r for r in lines(p) if not r["clip_samples"]]
            panels.append((f"{title} · {len(valid)} mẫu", *[
                np.median([r["opd"][k] for r in valid], axis=0) for k in ("curves", "old_curves")]))
    if not panels:
        return
    fig, axes = plt.subplots(1, len(panels), figsize=(4.7 * len(panels), 3.2), squeeze=False)
    for ax, (title, exact, old) in zip(axes[0], panels, strict=True):
        for i, (label, color) in enumerate(zip(("Nhiễu dư", "Artifact"), COL)):
            ax.plot(WEIGHTS, np.asarray(exact)[:, i], color=color, label=label)
            ax.plot(WEIGHTS, np.asarray(old)[:, i], color=color, linestyle=":", linewidth=1,
                    label=f"{label}, phép chiếu cũ")
        ax.set_title(title)
        ax.set(xlabel="Trọng số tín hiệu nhiễu w", ylabel="Năng lượng so với thành phần đích (dB)",
               ylim=(-37, 2), xlim=(0, 1))
        ax.legend(frameon=False, fontsize=7)
        ax.spines[["top", "right"]].set_visible(False)
    save(fig, "tradeoff_exact")


def dsa(en, vi):
    methods = ("target_noise", "target_artifact", "noise_to_artifact", "artifact_to_noise", "reconstructed")
    labels = ("Nhiễu dư", "Artifact", "Nhiễu\ncùng mức A", "Artifact\ncùng mức N", "Tái tạo")
    panels = [
        ("SRB · không bão hòa", [en["dsa"][k]["unclipped"] for k in CFG], NAMES),
        ("VIVOS · nhiễu cộng đã lưu", [vi["dsa"][k]["all"] for k in ("white0", "rirs0")], ("Trắng", "Điểm RIRS")),
    ]
    fig, axes = plt.subplots(1, 2, figsize=(10.2, 3.6), sharey=True)
    x = np.arange(len(methods))
    for ax, (title, cases, names) in zip(axes, panels, strict=True):
        for j, (row, label) in enumerate(zip(cases, names, strict=True)):
            view = [row["words"]["contrasts"][f"{k}−target"] for k in methods]
            y = np.array([e["delta"] for e in view])
            lo, hi = np.array([e["ci"] for e in view]).T
            ax.errorbar(x + (j - (len(cases) - 1) / 2) * .17, y, yerr=[y - lo, hi - y],
                        fmt="o", color=COL[j], label=label, capsize=3, linewidth=1.1)
        ax.axhline(0, color="0.65", linewidth=.8)
        ax.set_xticks(x, labels, fontsize=8)
        ax.set_title(title)
        ax.legend(frameon=False, fontsize=8)
        ax.spines[["top", "right"]].set_visible(False)
    axes[0].set_ylabel("Chênh so với đích t (điểm % WER)")
    save(fig, "dsa_exact")


def transfer_vi(vi):
    methods = ("clean", "raw", "enh", "fixed", "conf")
    labels = ("Sạch", "Nhiễu", "Tăng cường", "Cố định 0,5", "Conf-OA")
    x = np.arange(len(methods))
    fig, ax = plt.subplots(figsize=(7.1, 3.4))
    for i, (cfg, label) in enumerate((("white0", "Trắng 0 dB"), ("rirs0", "Điểm RIRS 0 dB"))):
        rates = [vi["fusion"][cfg]["words"]["rates"][m] for m in methods]
        y = np.array([r["rate"] for r in rates])
        lo, hi = np.array([r["ci"] for r in rates]).T
        ax.bar(x + (i - .5) * .32, y, .32, color=COL[i], label=label,
               yerr=[y - lo, hi - y], capsize=2, error_kw={"linewidth": .8, "ecolor": "0.25"})
    ax.set_xticks(x, labels)
    ax.set_ylabel("Lỗi token theo khoảng trắng (%)")
    ax.legend(frameon=False)
    ax.spines[["top", "right"]].set_visible(False)
    save(fig, "vivos_transfer")


if __name__ == "__main__":
    fixed_conf()
    tradeoff()
    en_path, vi_path = (GOLD / f"{part}_summary.json" for part in ("en", "vi"))
    if vi_path.exists():
        vi = read(vi_path)
        transfer_vi(vi)
    if en_path.exists():
        en = read(en_path)
        if vi_path.exists():
            dsa(en, vi)
