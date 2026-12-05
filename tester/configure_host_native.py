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
    # Limit the content provider to the APK staging directory.
    text = manifest.read_text(encoding='utf-8')
    if 'android.permission.REQUEST_INSTALL_PACKAGES' not in text:
        needle = '    <application\n'
        if text.count(needle) != 1:
            raise ValueError('Unexpected Android template application')
        text = text.replace(needle, '    <uses-permission android:name="android.permission.REQUEST_INSTALL_PACKAGES" />\n' + needle, 1)
        manifest.write_text(text, encoding='utf-8')
    if '${applicationId}.kyrven-updates' not in text:
        provider = ('        <provider android:name="org.kyrven.testhost.SecureSessionPlugin$UpdateProvider" '
                    'android:authorities="${applicationId}.kyrven-updates" android:exported="false" '
                    'android:grantUriPermissions="true">\n'
                    '            <meta-data android:name="android.support.FILE_PROVIDER_PATHS" '
                    'android:resource="@xml/kyrven_update_paths" />\n        </provider>\n')
        text = text.replace('        <activity\n', provider + '        <activity\n', 1)
        manifest.write_text(text, encoding='utf-8')
    paths = build / 'res/xml/kyrven_update_paths.xml'
    paths.parent.mkdir(parents=True, exist_ok=True)
    paths.write_text('<?xml version="1.0" encoding="utf-8"?>\n'
                     '<paths xmlns:android="http://schemas.android.com/apk/res/android">'
                     '<cache-path name="updates" path="launcher-updates/" /></paths>\n', encoding='utf-8')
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
