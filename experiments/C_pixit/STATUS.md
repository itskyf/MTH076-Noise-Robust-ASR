# Track C STATUS (updated 2026-11-30 ~11:50 +07) - complete; report: experiments/C_pixit/RESULTS.md

**Done:** failure reproduced on 48 independent test mixtures; stage-wise localisation; oracle substitutions; reference-free fix (A + B); frozen confirmation set; alignment with the PixIT and ToTaTo CHiME-8 papers; NeMo and diarization-only comparisons; custom noisy variant. Local GPU only, Vast spend 0.
**Not done:** AMI excerpts of other meetings (AMI server unresponsive), MossFormer2 rerun, tcpWER; the ToTaTo journal paper was not accessible.

## Copy-ready key table (cpWER %, 12 mixtures per overlap; details and CIs in RESULTS.md)
| system | 0% | 20% | 60% | 100% | pooled |
|---|---|---|---|---|---|
| PixIT default, test set | 21.7 | 43.6 | 52.6 | 60.2 | 43.9 [36.5, 50.6] |
| PixIT + A + B, test set | 23.3 | 28.7 | 7.5 | 5.9 | 16.5 [10.8, 22.5] |
| PixIT oracle assignment, test set (oracle) | 12.7 | 14.0 | 7.5 | 4.4 | 9.7 [6.2, 13.8] |
| PixIT default, frozen confirmation set | 17.6 | 21.9 | 50.0 | 54.8 | 36.1 [29.2, 43.5] |
| PixIT + A + B, frozen confirmation set | 23.2 | 13.3 | 6.2 | 13.7 | 14.5 [10.2, 19.6] |
| oracle isolated sources (test) | 1.6 | 2.6 | 2.5 | 1.8 | 2.1 |
A = count overlap frames when choosing clustering training embeddings; B = embed the separated sources. Mechanism: the single-speaker-frame filter leaves ~2 training embeddings per session at 100% overlap -> one cluster -> merged stream + zero dummy stream; mixture-crop embeddings of overlapped speakers are also alike (cosine 0.73). DER stays 2.5% while cpWER is 60%.
Figures: `experiments/C_pixit/figures/{waterfall,interventions,diagnostics,systems}.{png,pdf}`. Tables: `data/gold/C/tables_{main,confirm,rirs5}.md`, `diag_tables_test.md`, `cases.md`.
