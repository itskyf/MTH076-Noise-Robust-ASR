import sys, numpy as np, soundfile as sf, torch
sys.path.insert(0, "/workspace/CleanMel_asr")
from pathlib import Path
import networks.frontend.default_enh as de
from inference_enh import Speech2Text
E = Path("/workspace/reverb_asr"); asr_dir = next((E / "exp2").glob("asr_train*"))
def forward(self, name, input, input_lengths):
    stft, lens = self._compute_stft(input, input_lengths)
    print("stft finite", bool(torch.isfinite(stft.real).all()), tuple(stft.real.shape), "lens", lens)
    if self.frontend is not None: stft, _, _ = self.frontend(stft, lens)
    if stft.dim() == 4: stft = stft[:, :, 0, :]
    p = stft.real ** 2 + stft.imag ** 2; print("power finite", bool(torch.isfinite(p).all()), float(p.max()))
    feats, _ = self.logmel(p, lens); print("logmel finite", bool(torch.isfinite(feats).all()), float(feats.min()), float(feats.max())); return feats, lens
de.DefaultFrontend.forward = forward
s2t = Speech2Text(asr_train_config=str(asr_dir / "config.yaml"), asr_model_file=str(asr_dir / "valid.acc.ave_10best.pth"), device="cuda", beam_size=10, ctc_weight=0.3, lm_weight=0.0)
m = s2t.asr_model
x, sr = sf.read("/workspace/cm_in/en__clean__121-121726-0000.wav", dtype="float32")
sp = torch.from_numpy(x)[None].cuda(); ln = torch.tensor([sp.shape[1]]).cuda()
print("training flag", m.training)
with torch.no_grad():
    f, fl = m.frontend("n", sp, ln); n, nl = m.normalize(f, fl); print("norm finite", bool(torch.isfinite(n).all()))
    e, el, _ = m.encoder(n, nl); print("enc finite", bool(torch.isfinite(e).all()))
    # find first NaN layer
    h, hl, _ = m.encoder.embed(n, nl); print("embed finite", bool(torch.isfinite(h).all()))
    for i, blk in enumerate(m.encoder.encoders):
        h, _ = blk(h, None)
        if not torch.isfinite(h).all(): print("first NaN after layer", i); break
