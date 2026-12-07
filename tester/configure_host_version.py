#!/usr/bin/env python3
"""Set a monotonically increasing Android version code in a CI-only preset."""
import re
import sys
from pathlib import Path


def configure(path: Path, run_number: str) -> int:
    if not re.fullmatch(r"[1-9][0-9]*", run_number):
        raise ValueError("run number must be a positive integer")
    # Version 1 was used by earlier experimental builds.
    version = int(run_number) + 1
    if version > 2_100_000_000:
        raise ValueError("Android version code exceeds its supported maximum")
    text = path.read_text(encoding="utf-8")
    updated, count = re.subn(r"(?m)^version/code=[0-9]+$", f"version/code={version}", text)
    if count != 1:
        raise ValueError("expected exactly one Android version code")
    path.write_text(updated, encoding="utf-8")
    return version


if __name__ == "__main__":
    if len(sys.argv) != 3:
        sys.exit("usage: configure_host_version.py PRESET RUN_NUMBER")
    try:
        print(configure(Path(sys.argv[1]), sys.argv[2]))
    except (OSError, ValueError) as error:
        sys.exit(str(error))
