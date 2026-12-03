import importlib.util
import json
from pathlib import Path
import subprocess
import sys
import unittest

ROOT = Path(__file__).resolve().parents[3]
TOOL = ROOT / 'godot/tools/extract_campaign_reference.py'
spec = importlib.util.spec_from_file_location('campaign_reference', TOOL)
reference = importlib.util.module_from_spec(spec)
spec.loader.exec_module(reference)


class CampaignReferenceTests(unittest.TestCase):
    def test_checked_in_reference_matches_source(self):
        subprocess.run([sys.executable, str(TOOL), '--check'], check=True)
        acts = reference.extract(reference.paragraphs(reference.SOURCE))
        self.assertEqual([len(acts[n]) for n in range(1, 6)], [17, 20, 18, 21, 15])
        self.assertEqual([m['title'] for m in acts[4] if m['id'] == 'A4-01'],
                         ['Expose: Roll Call', 'Spare: Tavin Returns', 'Turn: False Bank'])
        outcome = next(m for m in acts[3] if m['id'] == 'A3-10')
        self.assertIn('Expose: The Hearing', outcome['paragraphs'])
        self.assertIn('Turn: The Script', outcome['paragraphs'])
        first = acts[1][0]
        self.assertEqual(first['title'], 'Cold Start')
        self.assertTrue(any('first bombs' in p for p in first['paragraphs']))
        self.assertFalse(any(p.startswith('Part 2:') for p in first['paragraphs']))
        # Preserve conflicting source text rather than inventing a resolution.
        self.assertTrue(any('airfield site' in p for p in first['paragraphs']))
        self.assertEqual(json.loads((reference.OUT / 'act-1.json').read_text())['purpose'],
                         'Reference only; not playable mission data.')

    def test_boundaries_and_missing_acts(self):
        lines = []
        for n in range(1, 6):
            lines.extend([f'Act {n}: Test', f'A{n}-01 Name', 'Description',
                          'Part 2: Break', 'Not mission text'])
        result = reference.extract(lines)
        self.assertEqual(result[1][0]['paragraphs'], ['Description'])
        with self.assertRaises(ValueError):
            reference.extract(lines[:-4])
        with self.assertRaises(ValueError):
            reference.extract(lines + ['Act 1: Duplicate'])

    def test_rejects_wrong_act(self):
        with self.assertRaises(ValueError):
            reference.extract(['Act 1: Test', 'A2-01 Wrong act'])


if __name__ == '__main__':
    unittest.main()
