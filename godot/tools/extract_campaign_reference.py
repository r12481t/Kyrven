#!/usr/bin/env python3
"""Build a non-executable mission reference from the supplied campaign DOCX.

This preserves authored text, including ambiguous or conflicting fields. It is
not a mission engine or a substitute for validating requirements with the user.
"""
import argparse
import hashlib
import json
import re
import sys
from pathlib import Path
from xml.etree import ElementTree as ET
from zipfile import ZipFile

ROOT = Path(__file__).resolve().parents[2]
SOURCE = ROOT / 'story/kyrven-campaign-script.docx'
OUT = ROOT / 'story/mission_reference'
W = '{http://schemas.openxmlformats.org/wordprocessingml/2006/main}'
ACT = re.compile(r'^Act ([1-5]): ')
MISSION = re.compile(r'^(A([1-5])-(?:\d{2}[a-z]?|O\d+|TE\d+)) (.+)$')
BOUNDARY = re.compile(r'^(?:Part \d+:|Gate:|Act [1-5]: )')


def paragraphs(path):
    with ZipFile(path) as doc:
        root = ET.fromstring(doc.read('word/document.xml'))
    return [''.join(t.text or '' for t in p.iter(W + 't')).strip()
            for p in root.iter(W + 'p')]


def extract(lines):
    acts = {n: [] for n in range(1, 6)}
    act = None
    current = None
    seen_acts = set()
    for line in lines:
        act_header = ACT.match(line)
        if act_header:
            act = int(act_header.group(1))
            if act in seen_acts:
                raise ValueError(f'duplicate act heading: {line}')
            seen_acts.add(act)
            current = None
            continue
        if act is None:
            continue
        match = MISSION.match(line)
        if match:
            if int(match.group(2)) != act:
                raise ValueError(f'mission outside its act: {line}')
            current = {'id': match.group(1), 'title': match.group(3), 'paragraphs': []}
            acts[act].append(current)
        elif BOUNDARY.match(line):
            current = None
        elif current is not None and line:
            current['paragraphs'].append(line)
    if seen_acts != set(acts) or any(not entries for entries in acts.values()):
        raise ValueError('all five nonempty act sections are required')
    return acts


def outputs(path):
    digest = hashlib.sha256(path.read_bytes()).hexdigest()
    acts = extract(paragraphs(path))
    return {f'act-{n}.json': json.dumps({
        'source': 'story/kyrven-campaign-script.docx',
        'source_sha256': digest,
        'purpose': 'Reference only; not playable mission data.',
        'act': n,
        'missions': entries,
    }, ensure_ascii=False, indent=2) + '\n' for n, entries in acts.items()}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--check', action='store_true', help='check committed files are current')
    args = parser.parse_args()
    try:
        generated = outputs(SOURCE)
        if args.check:
            stale = [name for name, content in generated.items()
                     if not (OUT / name).is_file() or (OUT / name).read_text(encoding='utf-8') != content]
            if stale:
                print('Missing or stale campaign reference: ' + ', '.join(stale), file=sys.stderr)
                return 1
        else:
            OUT.mkdir(parents=True, exist_ok=True)
            for name, content in generated.items():
                (OUT / name).write_text(content, encoding='utf-8')
        print('Campaign reference ' + ('verified' if args.check else 'extracted'))
        return 0
    except (OSError, ValueError, KeyError, ET.ParseError) as error:
        print(f'Campaign reference error: {error}', file=sys.stderr)
        return 1


if __name__ == '__main__':
    sys.exit(main())
