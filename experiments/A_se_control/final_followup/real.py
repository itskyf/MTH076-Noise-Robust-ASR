"""Run the existing Track A SE/ASR paths on the frozen CHiME-6 inputs."""
import argparse
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "followup"))
import enhance
import run
from inputs import DATA, GOLD

if __name__ == "__main__":
    stage = sys.argv.pop(1)
    manifest, tag = DATA.with_name("final_followup") / "chime6.jsonl", "chime6"
    enhance.GOLD = run.GOLD = GOLD.with_name("final_followup")
    enhance.DATA = manifest.parent
    if stage == "enhance":
        sys.argv.extend((str(manifest), tag))
        enhance.main()
    else:
        assert stage == "decode"
        run.main(argparse.Namespace(manifest=manifest, tag=tag, enh_tag=None, dev_only=False,
                                    limit_per_cell=None, en_controls=False, backend="lv3",
                                    dsa=False, legacy_dsa=False))
