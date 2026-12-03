import copy
import importlib.util
import json
import subprocess
import sys
import tempfile
from pathlib import Path
import unittest

ROOT = Path(__file__).resolve().parents[3]
spec = importlib.util.spec_from_file_location('lint_missions', ROOT / 'godot/tools/lint_missions.py')
linter = importlib.util.module_from_spec(spec)
spec.loader.exec_module(linter)


def mission(key, prerequisites=None):
    # Deliberately fictional test data, not a campaign mission.
    return {'key': key, 'story_id': 'TEST', 'name': 'Test', 'zone': 'test-zone',
            'setup': 'Test setup', 'seed': 'none', 'types': ['Parley'],
            'role': 'chain', 'failure': 'none', 'objectives': ['Test objective'],
            'beats': [], 'rewards': [], 'branch_flags': [],
            'prerequisites': prerequisites if prerequisites is not None else []}


def check(*missions, zones=None):
    return linter.lint([('test.json', {'version': 1, 'missions': list(missions)})],
                       ['test-zone'] if zones is None else zones)


class MissionLinterTests(unittest.TestCase):
    def test_valid_branches_and_shared_story_ids(self):
        self.assertEqual(check(mission('start'), mission('a', [['start']]),
                               mission('b', [['start']]), mission('end', [['a'], ['b']])), [])
        self.assertEqual(len(linter.TYPES), 16)

    def test_missing_dependency_and_cycles(self):
        errors = check(mission('start'), mission('a', [['missing']]),
                       mission('b', [['c']]), mission('c', [['b']]))
        self.assertTrue(any('unknown prerequisite' in error for error in errors))
        self.assertEqual(sum('unreachable' in error for error in errors), 3)
        # One valid alternative makes the mission reachable despite a cycle.
        self.assertFalse(check(mission('start'), mission('a', [['b'], ['start']]), mission('b', [['a']])))

    def test_rejects_invalid_fields_and_duplicate_key(self):
        bad = mission('a')
        bad.update(zone='unknown', types=['invented'], role='bad', failure='bad',
                   objectives=[], branch_flags='not an array', prerequisites=[[]])
        errors = check(bad, copy.deepcopy(bad))
        for phrase in ('unknown zone', 'invalid mission types', 'invalid role', 'invalid failure',
                       'objectives', 'branch_flags', 'prerequisites', 'duplicate key'):
            self.assertTrue(any(phrase in error for error in errors), phrase)

    def test_unhashable_fields_are_reported(self):
        bad = mission('bad')
        bad.update(zone=[], role={}, failure=[])
        errors = check(bad)
        self.assertTrue(any('unknown zone' in e for e in errors))
        self.assertTrue(any('invalid role' in e for e in errors))
        self.assertTrue(any('invalid failure' in e for e in errors))

    def test_command_line_valid_and_missing_zone(self):
        with tempfile.TemporaryDirectory() as directory:
            zones = Path(directory) / 'zones.json'
            act = Path(directory) / 'act.json'
            zones.write_text(json.dumps(['test-zone']), encoding='utf-8')
            act.write_text(json.dumps({'version': 1, 'missions': [mission('start')]}), encoding='utf-8')
            cmd = [sys.executable, str(ROOT / 'godot/tools/lint_missions.py'), '--zones', str(zones), str(act)]
            self.assertEqual(subprocess.run(cmd, capture_output=True).returncode, 0)
            zones.write_text('[]', encoding='utf-8')
            result = subprocess.run(cmd, capture_output=True, text=True)
            self.assertEqual(result.returncode, 1)
            self.assertIn('unknown zone', result.stderr)

    def test_bad_top_level_and_zone_registry(self):
        self.assertTrue(linter.lint([('bad', [])], []))
        self.assertTrue(linter.lint([], ['zone', 'zone']))
        self.assertTrue(linter.lint([], [None]))


if __name__ == '__main__':
    unittest.main()
