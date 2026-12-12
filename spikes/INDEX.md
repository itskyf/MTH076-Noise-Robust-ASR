# spikes/ index (for humans and the survey agent)
Start with RESULTS.md (results, status, evidence levels) then NOTES.md (inspection facts, patches, environment recipes). Data is git-ignored under data/ (bronze = raw downloads and cloned repos, silver = audio + manifests, gold = predictions + metrics, envs = isolated venvs, models = caches).
| area | scripts |
|---|---|
| data | prep_data.py, fetch_rirs.py, fetch_fleurs.py, prep_real_vi.py, prep_vbd.py, prep_ami.py, prep_sparselibrimix.py, prep_compound.py, prep_compound_single.py |
| ASR / enhancement | asr.py, asr_table.py, make_tables.py, enhance_clearvoice.py, enh_sisdr.py, w2v.py, vi_norm_audit.py |
| Conf-OA | confoa.py, confoa_controls.py, conf_audit.py |
| UniSE | unise_run.py, build_enh_manifest.py, build_sep_manifest.py, unise_analysis.py |
| CleanMel | cleanmel_asr.py, cleanmel_score.py (+ cleanmel_asr_debug*.py: NaN/fp16 debugging), cleanmel_motion.py (time-varying RIR) |
| RobustGER | robustger_convert.py, robustger_infer.py, robustger_score.py (robustger_top1.py: superseded first look) |
| overlap | separate_clearvoice.py, pixit_run.py, pixit_diag.py, pixit_chunk_diag.py, ms_asr.py, ms_asr_ts.py, ms_summary.py, sisdr.py, build_manifests.py |
| multi-speaker metrics | ms_metrics.py (cpWER), meeteval_check.py, tcpwer_eval.py, der_eval.py, run_ms_metrics.sh, ms_rescore.py |
| Mega-ASR | mega_items.py, mega_asr_run.py, mega_score.py |
| infra | gpu_peak.sh (nvidia-smi peak wrapper), vm_setup.sh (round 1), vm_setup_round2.sh |
