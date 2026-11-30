"""Generate the Vietnamese frame-ablation and real-noise figures from verified scores."""
import json
import sys
from pathlib import Path

import matplotlib

matplotlib.use("Agg")
import matplotlib.pyplot as plt
import numpy as np

SOURCE = Path("data/gold/A/final_followup")
FIG = Path(__file__).parent / "figures"
PALETTE = ["#5c6370", "#aa571f", "#286594", "#158778"]
plt.rcParams.update({"font.size": 11, "pdf.fonttype": 42, "savefig.dpi": 180})


def source(name):
    return json.loads((SOURCE / f"{name}_summary.json").read_text())["groups"]


def save(fig, name):
    FIG.mkdir(exist_ok=True)
    for ext in ("pdf", "png"):
        fig.savefig(FIG / f"{name}.{ext}", bbox_inches="tight")
    plt.close(fig)


def frame():
    data = source("frame")["all"]["words"]["contrasts"]
    labels = ["Hệ số chung từ dev", "Hệ số trung bình của câu", "Conf-OA theo câu", "OA cố định .10"]
    keys = ["frame-frame_dev_mean", "frame-frame_utt_mean", "frame-conf", "frame-fixed"]
    values = np.array([data[k]["delta"] for k in keys])
    lo, hi = np.array([data[k]["ci"] for k in keys]).T
    _, ax = plt.subplots(figsize=(7.0, 3.1), layout="constrained")
    ax.errorbar(values, np.arange(len(labels)), xerr=[values - lo, hi - values],
                fmt="o", color=PALETTE[2], capsize=4)
    ax.axvline(0, color="#72777d", linewidth=1, linestyle="--")
    ax.set(yticks=np.arange(len(labels)), yticklabels=labels,
           xlabel="WER của OA theo khung trừ phương pháp đối chiếu (điểm %)",
           title="Độ phân giải thời gian của OA trên CTC · SRB tiếng Anh 0 dB", ylim=(-.65, 3.65))
    ax.grid(axis="x", linewidth=.4, alpha=.55)
    ax.spines[["top", "right"]].set_visible(False)
    save(ax.figure, "frame_replay")


def real():
    data = source("chime6")
    methods = ("raw", "enh", "fixed", "conf")
    labels = ("Tín hiệu gốc", "SE", "OA cố định .50", "Conf-OA")
    fig, axes = plt.subplots(1, 3, figsize=(9.7, 3.5), sharey=True, layout="constrained")
    for ax, room, label in zip(axes, ("kitchen", "dining", "living"),
                               ("Bếp", "Phòng ăn", "Phòng khách"), strict=True):
        homes = ("S01", "S21")
        for j, (m, desc, color) in enumerate(zip(methods, labels, PALETTE, strict=True)):
            y = [data[f"{home}_{room}"]["words"]["rates"][m]["rate"] for home in homes]
            ax.bar(np.arange(2) + .18 * (j - 1.5), y, .16, color=color, label=desc)
        ax.set(title=label, xticks=np.arange(2), xticklabels=homes)
        ax.grid(axis="y", linewidth=.4, alpha=.55)
        ax.set_axisbelow(True)
        ax.spines[["top", "right"]].set_visible(False)
    axes[0].set_ylabel("WER (%)")
    fig.suptitle("CHiME-6 · Các lượt lời thu trong hai hộ gia đình")
    handles, legend = axes[0].get_legend_handles_labels()
    fig.legend(handles, legend, loc="outside lower center", ncol=4, frameon=False)
    save(fig, "real_noise_transfer")


if __name__ == "__main__":
    for name in sys.argv[1:] or ["frame", "real"]:
        {"frame": frame, "real": real}[name]()
