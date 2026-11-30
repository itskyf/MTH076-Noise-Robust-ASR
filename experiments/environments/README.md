# Local experiment environments

The six venvs under `data/envs/` inherit Python 3.13 and the common stack from
the Pixi `dev` environment. Keep the venv directories local. The
[dependency groups](pyproject.toml) record the observed versions of the
additional packages. The [root Pixi lock](../../pixi.lock) covers the base stack.

| Group | Entrypoints |
| --- | --- |
| `B` | [Track B CPU preparation, scoring and router probes](../B_mega_asr/RESULTS.md#3-re-run-commands) |
| `D` | [Track D CPU scoring and Mel analysis](../D_cleanmel/RESULTS.md#3-reproducible-setup-and-re-run-commands) |
| `me` | [Spike cpWER and tcpWER](../../spikes/tcpwer_eval.py), [Track C MeetEval check](../C_pixit/meeteval_check_c.py) |
| `nemo` | [Track C NeMo inference](../C_pixit/run_nemo.sh) |
| `prep` | [Track C mixture preparation](../C_pixit/prep_c.py), [Vietnamese and English transfer preparation](../C_pixit/vi_transfer/redirect/prepare.py) |
| `pya` | [Track C PixIT and scoring](../C_pixit/RESULTS.md), [spike DER](../../spikes/der_eval.py), [Track A follow-up scoring](../A_se_control/final_followup/RERUN.md) |

Start from the repository root with `pixi shell --locked -e dev`. Run these
commands in that shell for each venv you need, using a fresh destination if you
are rebuilding. The Pixi shell also puts FFmpeg and the compiler on PATH.

```bash
env_name=prep  # B, D, me, prep or pya
python -m venv --system-site-packages "data/envs/$env_name"
env_python="data/envs/$env_name/bin/python"
"$env_python" -m pip install --group "experiments/environments/pyproject.toml:$env_name"
"$env_python" -m pip check
```

The `B` router probe also imports code from `data/bronze/repos/Mega-ASR`
(commit `170323232213fedfea9b3ac4308f2c49ba46b25d`).

For `me`, MeetEval builds from a source distribution. If there is no `g++` on
PATH, put the Pixi compiler on PATH under that name before installing the group.

```bash
compiler_bin=$(mktemp -d)
ln -s "$CONDA_PREFIX/bin/x86_64-conda-linux-gnu-g++" "$compiler_bin/g++"
export PATH="$compiler_bin:$PATH"
```

For `pya`, apply the checked-in compatibility patch after installation. It
reproduces the changes made to pyannote.audio 4.1.1 for SpeechBrain 1.1.2 in the
original runs.

```bash
site_packages=$(data/envs/pya/bin/python -c 'import sysconfig; print(sysconfig.get_path("purelib"))')
patch --forward --directory "$site_packages" --strip=1 \
  --input "$PWD/experiments/environments/pyannote-speechbrain.patch"
```

For `nemo`, use the checkout that supplies the inference entrypoint. Verify the
commit if the checkout already exists.

```bash
git clone https://github.com/NVIDIA-NeMo/Speech.git data/bronze/repos/NeMo
git -C data/bronze/repos/NeMo checkout 085f576a789000f2d0e4de5a71677080c46979f4
python -m venv --system-site-packages data/envs/nemo
data/envs/nemo/bin/python -m pip install \
  --group experiments/environments/pyproject.toml:nemo \
  --editable 'data/bronze/repos/NeMo[asr]'
data/envs/nemo/bin/python -m pip check
```

Track C's NeMo manifest (`data/silver/C/nemo_in/manifest.jsonl`) contains
absolute audio paths tied to the original checkout. Update those paths if you
copy the data to a different root.

GPU VM environments use the setup recipes for
[the spikes](../../spikes/vm_setup_round2.sh),
[Mega-ASR](../B_mega_asr/vm_setup_B.sh) and [CleanMel](../D_cleanmel/vm_setup_D.sh).
