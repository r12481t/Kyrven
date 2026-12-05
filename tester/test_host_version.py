import tempfile
import unittest
from pathlib import Path
from configure_host_version import configure


class HostVersionTest(unittest.TestCase):
    def test_valid_and_invalid_codes(self):
        with tempfile.TemporaryDirectory() as tmp:
            preset = Path(tmp) / "export_presets.cfg"
            original = '[preset.0.options]\nversion/code=1\nversion/name="test"\n'
            preset.write_text(original)
            self.assertEqual(configure(preset, "42"), 43)
            self.assertIn('version/code=43\nversion/name="test"', preset.read_text())
            for invalid in ("0", "-1", "1\nfoo", "2100000000", ""):
                with self.assertRaises(ValueError):
                    configure(preset, invalid)
            preset.write_text(original + 'version/code=2\n')
            with self.assertRaises(ValueError):
                configure(preset, "42")
            self.assertEqual(preset.read_text(), original + 'version/code=2\n')


if __name__ == "__main__":
    unittest.main()
