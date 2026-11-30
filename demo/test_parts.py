import unittest

from app import observe_a, observe_c, observe_f
from parts import table, timeline_svg, weight_bar


def out(edits, words=14, norm="a b", text="A B"):
    return {"edits": edits, "words": words, "norm": norm, "text": text, "label": "x"}


def picks(raw, enh, conf, fixed):
    return {
        k: out(v)
        for k, v in zip(("raw", "enh", "conf", "fixed50"), (raw, enh, conf, fixed))
    }


class ObservationTests(unittest.TestCase):
    def setUp(self):
        self.sample = {"backend": "PhoASR-whisper-small"}

    def test_se_no_gain_then_mix_helps(self):
        text = observe_a(self.sample, picks(5, 5, 3, 3))
        self.assertIn("SE giữ nguyên số lỗi (5 → 5)", text)
        self.assertIn("giảm xuống 3 lỗi", text)
        self.assertIn("cùng 3 lỗi", text)

    def test_se_helps_but_mix_hurts(self):
        text = observe_a(self.sample, picks(5, 3, 7, 7))
        self.assertIn("giảm số lỗi từ 5 xuống 3", text)
        self.assertIn("tăng lên 7", text)

    def test_conf_differs_from_fixed(self):
        self.assertIn("Fixed OA 50/50 4 lỗi", observe_a(self.sample, picks(5, 3, 2, 4)))


class PartsTests(unittest.TestCase):
    def test_transcript_is_escaped(self):
        html = table(
            [
                {
                    "title": "t",
                    "kind": "raw",
                    "output": out(1, norm="<script>x</script>", text="<b>"),
                }
            ],
            reference_norm=None,
            metric="Tỷ lệ lỗi token (%)",
        )
        self.assertNotIn("<script>", html)
        self.assertIn("Tỷ lệ lỗi token (%)", html)
        self.assertNotIn("WER", html)

    def test_weight_bar_parts_sum_to_100(self):
        html = weight_bar(0.449)
        self.assertIn("44.9%", html)
        self.assertIn("55.1%", html)

    def test_timeline_keeps_intervals_beyond_audio_end(self):
        svg = timeline_svg(
            [{"label": "s", "intervals": [(0.0, 3.04)], "color": "red"}], 3.04, 2.95
        )
        self.assertIn("hết audio 2.95s", svg)
        self.assertEqual(svg.count("<rect"), 1)


class CaseTextTests(unittest.TestCase):
    def test_pixit_over_clustering_is_stated_from_counts(self):
        v = lambda k, c: {"n_clusters": k, "cpwer": c, "errors": 3, "words": 23}
        sample = {
            "variants": [v(2, 0.13), v(5, 0.87)],
            "references": [1, 2],
            "mechanism": {"n_emb_pass_filter": 8, "n_active_local": 8},
        }
        text = observe_c(sample)
        self.assertIn("over-clustering", text)
        self.assertIn("PixIT điều chỉnh không tốt hơn PixIT gốc", text)

    def test_robustger_worse_case_is_not_hidden(self):
        sample = {
            "outputs": [out(2, 12, "a b"), out(3, 12, "a c")],
            "nbest": [{"norm": "a b"}, {"norm": "a c"}],
        }
        self.assertIn("phát sinh thêm lỗi", observe_f(sample))


if __name__ == "__main__":
    unittest.main()
