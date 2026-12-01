import io
import tarfile
import tempfile
import unittest
from pathlib import Path

import numpy as np
import soundfile as sf

from prepare import LIBRISPEECH, librispeech_clean


def fake_data(transcript):
    """Kho LibriSpeech tối thiểu trong thư mục tạm: một utterance 16 kHz mono và dòng transcript."""
    root = Path(tempfile.mkdtemp())
    (root / LIBRISPEECH).parent.mkdir(parents=True)
    flac = io.BytesIO()
    sf.write(flac, 0.1 * np.sin(np.arange(1600) / 5).astype("float32"), 16000, format="FLAC")
    base = "LibriSpeech/test-clean/1/2/"
    with tarfile.open(root / LIBRISPEECH, "w:gz") as tar:
        for name, data in ((base + "1-2-0003.flac", flac.getvalue()), (base + "1-2.trans.txt", f"1-2-0003 {transcript}\n".encode())):
            info = tarfile.TarInfo(name)
            info.size = len(data)
            tar.addfile(info, io.BytesIO(data))
    return root


class LibrispeechCleanTests(unittest.TestCase):
    def test_matching_transcript_returns_audio(self):
        samples = librispeech_clean(fake_data("HELLO WORLD"), "1-2-0003", lambda text: text.lower() == "hello world")
        self.assertEqual(samples.shape, (1600,))

    def test_transcript_mismatch_is_rejected(self):
        with self.assertRaises(ValueError):
            librispeech_clean(fake_data("OTHER WORDS"), "1-2-0003", lambda text: text.lower() == "hello world")

    def test_missing_utterance_is_reported(self):
        with self.assertRaises(FileNotFoundError):
            librispeech_clean(fake_data("HELLO WORLD"), "1-2-0099", lambda text: True)


if __name__ == "__main__":
    unittest.main()
