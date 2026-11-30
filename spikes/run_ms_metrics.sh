#!/usr/bin/env bash
# Recompute every multi-speaker metric from cached predictions (CPU only) -> data/gold/ms/metrics/*.json ; run from the repo root.
set -u
ME=data/envs/me/bin/python; PYA=data/envs/pya/bin/python
declare -A MAN=( [manifest]=data/silver/manifest.jsonl [sparselibrimix]=data/silver/sparselibrimix/manifest.jsonl [compound]=data/silver/compound/manifest.jsonl [ami]=data/silver/ami/mix_manifest.jsonl )
for n in manifest sparselibrimix compound ami; do
  M=${MAN[$n]}
  $ME -W ignore spikes/tcpwer_eval.py $M data/gold/nemo/$n.seglst.json
  $PYA -W ignore spikes/der_eval.py $M rttmdir:data/gold/nemo/${n}_rttm
done
# Whisper-based systems (segment times from VAD on the separated streams, see ms_asr_ts.py)
$ME -W ignore spikes/tcpwer_eval.py data/silver/manifest.jsonl data/gold/ms/pixit_ts.hyp.seglst.json data/gold/ms/clearvoice_ss_ts.hyp.seglst.json data/gold/ms/unise_ss_ts.hyp.seglst.json
for n in sparselibrimix compound ami; do M=${MAN[$n]}; $ME -W ignore spikes/tcpwer_eval.py $M data/gold/ms/pixit_${n}_ts.hyp.seglst.json data/gold/ms/cv_ss_${n}_ts.hyp.seglst.json data/gold/ms/unise_ss_${n}_ts.hyp.seglst.json; done
$PYA -W ignore spikes/der_eval.py data/silver/manifest.jsonl pixit:data/silver/pixit/pixit_manifest.jsonl
for n in sparselibrimix compound ami; do $PYA -W ignore spikes/der_eval.py ${MAN[$n]} pixit:data/silver/pixit/$n/pixit_manifest.jsonl; done
