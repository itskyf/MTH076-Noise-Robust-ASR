import sys, numpy as np, soundfile as sf, torch
sys.path.insert(0, "/workspace/CleanMel_asr"); sys.argv = sys.argv[:1] + sys.argv[1:]
from pathlib import Path
import networks.frontend.default_enh as de
from inference_enh import Speech2Text
E = Path("/workspace/reverb_asr"); asr_dir = next((E / "exp2").glob("asr_train*"))
def forward(self, name, input, input_lengths):
    stft, lens = self._compute_stft(input, input_lengths)
    if self.frontend is not None: stft, _, _ = self.frontend(stft, lens)
    if stft.dim() == 4: stft = stft[:, :, 0, :]
    feats, _ = self.logmel(stft.real ** 2 + stft.imag ** 2, lens); return feats, lens
de.DefaultFrontend.forward = forward
s2t = Speech2Text(asr_train_config=str(asr_dir / "config.yaml"), asr_model_file=str(asr_dir / "valid.acc.ave_10best.pth"), device="cuda", beam_size=10, ctc_weight=0.3, lm_weight=0.0)
x, sr = sf.read("/workspace/cm_in/en__clean__121-121726-0000.wav", dtype="float32")
sp = torch.from_numpy(x)[None].cuda(); ln = torch.tensor([sp.shape[1]]).cuda()
with torch.no_grad():
    enc, el = s2t.asr_model.encode("n", sp, ln)
    print("enc", enc.shape, float(enc.abs().mean()))
    lp = s2t.asr_model.ctc.log_softmax(enc)[0]; ids = lp.argmax(-1).tolist()
    toks = s2t.asr_model.token_list; out = []; prev = -1
    for i in ids:
        if i != prev and i != 0: out.append(toks[i])
        prev = i
    print("CTC greedy:", "".join(out))
    print("blank frac", sum(i == 0 for i in ids) / len(ids), "len(token_list)", len(toks), toks[:5])
res = s2t("n", x); print("beam:", res[0][0] if res else None)
