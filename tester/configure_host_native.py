#!/usr/bin/env python3
"""Install the native bridge into an already-unpacked Godot 4.4.1 template."""
from pathlib import Path
import shutil
import sys


def configure(build: Path, source: Path) -> None:
    manifest = build / 'AndroidManifest.xml'
    text = manifest.read_text(encoding='utf-8')
    marker = 'org.godotengine.plugin.v2.KyrvenSecureSession'
    metadata = ('        <meta-data android:name="' + marker + '" '
                'android:value="org.kyrven.testhost.SecureSessionPlugin" />\n')
    if marker not in text:
        needle = '        <activity\n'
        if text.count(needle) != 1:
            raise ValueError('Unexpected Android template manifest')
        manifest.write_text(text.replace(needle, metadata + needle, 1), encoding='utf-8')
    target = build / 'src/org/kyrven/testhost/SecureSessionPlugin.java'
    target.parent.mkdir(parents=True, exist_ok=True)
    shutil.copyfile(source, target)


if __name__ == '__main__':
    if len(sys.argv) != 3:
        sys.exit('usage: configure_host_native.py BUILD_DIR SOURCE')
    try:
        configure(Path(sys.argv[1]), Path(sys.argv[2]))
    except (OSError, ValueError) as error:
        sys.exit(str(error))
