import tempfile
import unittest
from pathlib import Path
from configure_host_native import configure


class TemplateConfigurationTest(unittest.TestCase):
    def test_install_and_idempotence(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            manifest = root / 'AndroidManifest.xml'
            manifest.write_text('    <application\n>\n        <activity\n />\n</application>')
            source = root / 'plugin.java'
            source.write_text('fixture')
            configure(root, source)
            configure(root, source)
            self.assertEqual(manifest.read_text().count('org.godotengine.plugin.v2.KyrvenSecureSession'), 1)
            self.assertEqual(manifest.read_text().count('android.permission.REQUEST_INSTALL_PACKAGES'), 1)
            self.assertEqual(manifest.read_text().count('${applicationId}.kyrven-updates'), 1)
            self.assertIn('SecureSessionPlugin$UpdateProvider', manifest.read_text())
            self.assertIn('launcher-updates/', (root / 'res/xml/kyrven_update_paths.xml').read_text())
            self.assertEqual((root / 'src/org/kyrven/testhost/SecureSessionPlugin.java').read_text(), 'fixture')

    def test_unexpected_manifest_rejected(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            (root / 'AndroidManifest.xml').write_text('<application />')
            with self.assertRaises(ValueError):
                configure(root, root / 'plugin.java')


if __name__ == '__main__':
    unittest.main()
