import unittest

from app import mechanism_table, nbest_rows, observe_a, observe_c, observe_f
from parts import num, pct, table, timeline_svg, weight_bar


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
        self.assertIn("44,9%", html)
        self.assertIn("55,1%", html)
        self.assertIn("flex:44.9", html)  # giá trị style giữ dấu chấm

    def test_weight_bar_edges_keep_labels_outside_bar(self):
        for w in (0.0, 1.0):
            html = weight_bar(w)
            self.assertIn("Tín hiệu gốc y", html)
            self.assertIn("Tín hiệu tăng cường", html)

    def test_number_format_uses_decimal_comma(self):
        self.assertEqual((num(0.4494, 3), pct(0.6667)), ("0,449", "66,7%"))

    def test_dynamic_value_is_not_a_footnote(self):
        html = table(
            [{"title": "Conf-OA", "val": "w = 0,449", "sub": "tính từ confidence", "kind": "proc", "text": "x"}],
            None,
        )
        self.assertIn('<span class="val">w = 0,449</span>', html)
        self.assertIn("<small>tính từ confidence</small>", html)

    def test_timeline_heat_draws_one_cell_per_audible_frame(self):
        svg = timeline_svg(
            [{"label": "s", "intervals": [(0.0, 0.16)], "color": "red", "outline": True, "heat": ([0.9, 0.6, 0.0], 0.08)}], 0.24
        )
        self.assertEqual(svg.count('opacity="0.90"') + svg.count('opacity="0.60"'), 2)
        self.assertIn("fill:none", svg)

    def test_timeline_keeps_intervals_beyond_audio_end(self):
        svg = timeline_svg(
            [{"label": "s", "intervals": [(0.0, 3.04)], "color": "red"}], 3.04, 2.95
        )
        self.assertIn("hết audio 2,95s", svg)
        self.assertEqual(svg.count("<rect"), 1)


class CaseTextTests(unittest.TestCase):
    def test_pixit_over_clustering_is_stated_from_counts(self):
        v = lambda k, c: {"n_clusters": k, "cpwer": c, "errors": 3, "words": 23}
        sample = {
            "variants": [v(2, 0.13), v(5, 0.87)],
            "references": [1, 2],
            "mechanism": {"n_emb_pass_filter": 8, "n_active_local": 8, "max_simultaneous": 1, "chunks": []},
        }
        text = observe_c(sample)
        self.assertIn("over-clustering", text)
        self.assertIn("Cấu hình điều chỉnh không tốt hơn cấu hình mặc định", text)

    def test_pixit_merge_case_separates_references_clusters_and_dummy(self):
        v = lambda k, c, dummy: {
            "n_clusters": k, "cpwer": c, "errors": 2, "words": 21, "n_dummy": dummy, "der": 0.01,
            "streams": [{"silent": False}] + [{"silent": bool(dummy)}],
        }
        slot = lambda s, r: {"active": True, "sisdr": [s, r], "oracle_ref": 0 if s > r else 1}
        sample = {
            "variants": [v(1, 0.667, 1), v(2, 0.095, 0)],
            "references": [1, 2],
            "mechanism": {
                "n_emb_pass_filter": 0, "n_active_local": 2, "max_simultaneous": 2,
                "chunks": [{"chunk": 0, "slots": [slot(8.2, -16.9), slot(-18.6, 9.6)]}],
            },
        }
        text = observe_c(sample)
        self.assertIn("0/2 embedding", text)
        self.assertIn("dummy toàn số 0", text)
        self.assertIn("8,2 và 9,6 dB", text)
        table_html = mechanism_table(sample)
        self.assertIn("0/2 embedding</b> qua lọc", table_html)
        self.assertIn("2 nguồn tham chiếu", table_html)
        self.assertNotIn("lưu", table_html)  # không có trace thì để trống, không giải thích chuyện lưu
        sample["variants"][0]["trace"] = {"kept": [[False, False]], "cluster": [[0, 0]], "n_kept": 0}
        sample["variants"][1]["trace"] = {"kept": [[True, True]], "cluster": [[0, 1]], "n_kept": 2}
        traced = mechanism_table(sample)
        self.assertIn("2/2 embedding", traced)
        self.assertIn('<span class="slot kept">slot 1 → cụm 1</span>', traced)
        self.assertIn('<span class="slot">slot 1 → cụm 0</span>', traced)

    def test_nbest_marks_duplicates_and_escapes(self):
        sample = {
            "reference_norm": "a b",
            "outputs": [out(1, 2, norm="a x")],
            "nbest": [{"norm": "a x"}, {"norm": "a <i>y</i>"}, {"norm": "a x"}],
        }
        html = nbest_rows(sample)
        self.assertIn("trùng rank 1", html)
        self.assertNotIn("<i>y", html)

    def test_robustger_worse_case_is_not_hidden(self):
        sample = {
            "outputs": [out(2, 12, "a b"), out(3, 12, "a c")],
            "nbest": [{"norm": "a b"}, {"norm": "a c"}],
        }
        self.assertIn("làm tăng số lỗi", observe_f(sample))


if __name__ == "__main__":
    unittest.main()
