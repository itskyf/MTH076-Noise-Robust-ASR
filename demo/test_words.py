from unittest import TestCase

from words import alignment, highlight


class WordAlignmentTest(TestCase):
    def test_word_errors(self):
        self.assertEqual(
            alignment("chú bộ đội qua", "chú bộ đổi qua"),
            [
                ("same", "chú", "chú"),
                ("same", "bộ", "bộ"),
                ("sub", "đội", "đổi"),
                ("same", "qua", "qua"),
            ],
        )
        self.assertEqual(
            alignment("", "xin chào"), [("ins", "", "xin"), ("ins", "", "chào")]
        )

    def test_hypothesis_and_reference_are_escaped(self):
        marked = highlight("đúng <chuẩn>", "đúng <sai>")
        self.assertIn("&lt;sai&gt;", marked)
        self.assertIn("&lt;chuẩn&gt;", marked)
        self.assertNotIn("<sai>", marked)
