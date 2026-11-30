# Rerun and artifacts

Run from the checkout root. CPU commands use the existing `data/envs/pya/bin/python`. GPU commands use `vastai/pytorch:cuda-13.2.1-auto`, `/venv/main/bin/python`, Torch 2.14.1+cu132, Transformers 5.24.1, torchaudio 2.11.1, and the prior project's binary-wheel setup. Use a fresh GPU working directory and copy the original English and VIVOS noisy raw/enhanced WAVs and manifests under their existing relative paths. The [earlier setup and asset paths](../followup/RESEARCH_EVIDENCE.md#rerun-and-audit-files) specify ClearVoice and MossFormerGAN, the pinned Whisper HF checkpoint, and the VIVOS and SRB inputs. The actual 4090 run reused the local Whisper HF snapshot and MossFormerGAN checkpoint via SSH.

The CHiME-6 inputs are from [the official CC BY 4.0 release](https://huggingface.co/datasets/chimechallenge/chime6/tree/efe5ac217c6d630ecd9cb94786baa8cd355cce4b). Reproduce the exclusion scan and freeze IDs with the previous project's manifests present. Transfer just the selected manifest for the extraction to occur on the GPU host. The original transcripts archive and all selected clips are retained locally in ignored data.

```bash
p=experiments/A_se_control/final_followup
s=data/silver/A/final_followup
g=data/gold/A/final_followup
cpu=data/envs/pya/bin/python
mkdir -p "$s" "$g"
chime=https://huggingface.co/datasets/chimechallenge/chime6/resolve/efe5ac217c6d630ecd9cb94786baa8cd355cce4b/data
curl -fL "$chime/CHiME6_transcriptions.tar.gz" -o "$s/chime6_transcriptions.tar.gz"
"$cpu" "$p/chime.py" select
# The expected selected-manifest SHA-256 starts 93227678e323f86a.
```

On the GPU host, create the same relative directories. Set up the pinned packages and HF ASR/SE assets. Use a copy of ClearVoice revision `6b3774dc79c46ae8bed2a4fa5f706f0ac8c75c61` under `cv/clearvoice`.

```bash
p=experiments/A_se_control/final_followup
s=data/silver/A/final_followup
g=data/gold/A/final_followup
gpu=/venv/main/bin/python
export OMP_NUM_THREADS=2 PYTHONPATH="$PWD/cv" HF_HUB_DISABLE_IMPLICIT_TOKEN=1
mkdir -p "$s" "$g" native/weights
bash experiments/A_se_control/followup/vast_setup.sh

ctc=bdeaacdf88f7a155f50a2704bc967aa81fbbb2ab
dst="data/models/hf/models--facebook--wav2vec2-large-960h/snapshots/$ctc"
mkdir -p "$dst"
for f in config.json preprocessor_config.json tokenizer_config.json vocab.json pytorch_model.bin; do
  curl -fL "https://huggingface.co/facebook/wav2vec2-large-960h/resolve/$ctc/$f?download=true" -o "$dst/$f"
done
curl -fsSL https://codeload.github.com/openai/whisper/tar.gz/31243bad24cc746f07d4c8bfdd2d974872cb1803 |
  tar -xz --strip-components=1 -C native
PYTHONPATH=native "$gpu" -c 'import whisper; whisper._download(whisper._MODELS["large-v3"], "native/weights", False)'

# Uses data/silver/A/followup/en.jsonl and data/gold/A/followup/enh_en.jsonl.
"$gpu" -u "$p/frame.py"

# Uses data/silver/A/followup/vi.jsonl and data/gold/A/followup/enh_vi.jsonl.
"$gpu" -u "$p/native.py"

# Transfer the pre-frozen chime6_selection.jsonl to $s before extraction.
chime=https://huggingface.co/datasets/chimechallenge/chime6/resolve/efe5ac217c6d630ecd9cb94786baa8cd355cce4b/data
curl -fL "$chime/CHiME6_eval.tar.gz?download=true" -o "$s/chime6_eval.tar.gz"
echo "f9a744502b13a2b5cb1472ece2b8493b1e1b425ddd01885c95af03abe1d6fcc9  $s/chime6_eval.tar.gz" | sha256sum -c -
"$gpu" -u "$p/chime.py" extract
"$gpu" -u "$p/real.py" enhance
"$gpu" -u "$p/real.py" decode
```

Export the new `data/gold/A/final_followup/` and `data/silver/A/final_followup/{raw,enh,chime6.jsonl}` artifacts to the local checkout. Rebuild metrics and figures with the older `data/gold/A/followup/{ctc,vi}.jsonl` present.

```bash
p=experiments/A_se_control/final_followup
OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 data/envs/pya/bin/python "$p/score_followup.py"
data/envs/pya/bin/python "$p/figures.py"
```

| Local path | Contents |
| --- | --- |
| `data/silver/A/final_followup/chime6_{revision,selection.jsonl,transcriptions.tar.gz}` | Release revision, frozen source IDs and human turn annotations. |
| `data/silver/A/final_followup/{chime6.jsonl,raw/,enh/}` | Clip boundaries, mic IDs, original/processed 16 kHz audio and per-source SHA-256. |
| `data/gold/A/final_followup/{frame,native,chime6}.jsonl` | Raw and normalized hypotheses, counts, waveform hashes, confidence and runtimes. |
| `data/gold/A/final_followup/{frame,native,chime6}_{settings,summary}.json` | Settings, paired comparisons, trace summaries, and both raw error and reference counts. |
| `data/gold/A/final_followup/frame_weights.npz` | Per case, rows are raw frame confidence, enhanced frame confidence, and their frame interpolation ratio. |
| `data/gold/A/final_followup/{enh_chime6.jsonl,chime6_assets.sha256,export.sha256,gpu.csv,*.log}` | Enhancement metadata, checkpoint and export verification, GPU samples and timing. |
