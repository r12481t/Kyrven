#!/usr/bin/env python3
"""Validate draft playable mission JSON. This does not run or author missions."""
import argparse
import json
import sys
from pathlib import Path

# Campaign script's mission-type table. A mission may use more than one type.
TYPES = frozenset(('Scramble', 'Dogfight', 'Escort', 'Intercept', 'Defend',
                   'Strike', 'Recon', 'Cloud run', 'Rescue', 'Chase',
                   'Sabotage', 'Survival', 'Duel', 'Parley', 'Recover', 'Race'))
ROLES = frozenset(('chain', 'open', 'optional', 'timed', 'conditional'))
FAILURES = frozenset(('retry', 'story', 'none'))


def strings(value, allow_empty=True):
    return (isinstance(value, list) and (allow_empty or bool(value)) and
            all(isinstance(item, str) and item.strip() for item in value))


def lint(documents, zones):
    """Return validation errors for (filename, decoded JSON) pairs.

    prerequisites is an OR-list of AND-lists of mission keys. [] means no
    mission prerequisite. Flags are deliberately not interpreted here.
    """
    errors = []
    missions = {}
    prereqs = {}
    if not strings(zones):
        return ['zone registry must be an array of nonempty strings']
    if len(set(zones)) != len(zones):
        errors.append('zone registry contains duplicate IDs')
    zones = set(zones)
    for filename, document in documents:
        if not isinstance(document, dict) or document.get('version') != 1 or not isinstance(document.get('missions'), list):
            errors.append(f'{filename}: expected version 1 and a missions array')
            continue
        for index, mission in enumerate(document['missions']):
            label = f'{filename}: mission {index + 1}'
            if not isinstance(mission, dict):
                errors.append(f'{label}: expected an object')
                continue
            key = mission.get('key')
            if not isinstance(key, str) or not key.strip():
                errors.append(f'{label}: missing key')
                continue
            label = f'{filename}: {key}'
            if key in missions:
                errors.append(f'{label}: duplicate key')
                continue
            missions[key] = label
            for field in ('story_id', 'name', 'zone', 'setup', 'seed'):
                if not isinstance(mission.get(field), str) or not mission[field].strip():
                    errors.append(f'{label}: {field} must be a nonempty string')
            if not isinstance(mission.get('zone'), str) or mission['zone'] not in zones:
                errors.append(f'{label}: unknown zone {mission.get("zone")!r}')
            types = mission.get('types')
            if not strings(types, allow_empty=False) or any(t not in TYPES for t in types):
                errors.append(f'{label}: invalid mission types')
            if not isinstance(mission.get('role'), str) or mission['role'] not in ROLES:
                errors.append(f'{label}: invalid role')
            if not isinstance(mission.get('failure'), str) or mission['failure'] not in FAILURES:
                errors.append(f'{label}: invalid failure')
            for field in ('objectives', 'beats', 'rewards', 'branch_flags'):
                if not strings(mission.get(field), allow_empty=(field != 'objectives')):
                    errors.append(f'{label}: {field} must be an array of nonempty strings' + (' with at least one objective' if field == 'objectives' else ''))
            groups = mission.get('prerequisites')
            if not isinstance(groups, list) or any(not strings(group, allow_empty=False) for group in groups):
                errors.append(f'{label}: prerequisites must be an array of nonempty string arrays')
            else:
                prereqs[key] = groups
    for key, groups in prereqs.items():
        for group in groups:
            for dependency in group:
                if dependency not in missions:
                    errors.append(f'{missions[key]}: unknown prerequisite {dependency!r}')
    # Structural reachability only: does not assume any story flags can be set.
    reachable = set()
    while True:
        newly_reachable = {key for key, groups in prereqs.items() if key not in reachable and
                           (not groups or any(all(dep in reachable for dep in group) for group in groups))}
        if not newly_reachable:
            break
        reachable.update(newly_reachable)
    for key in prereqs.keys() - reachable:
        errors.append(f'{missions[key]}: unreachable via mission prerequisites')
    return errors


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--zones', required=True, type=Path, help='JSON array of authored zone IDs')
    parser.add_argument('files', nargs='+', type=Path, help='mission JSON files, one per act')
    args = parser.parse_args()
    try:
        zones = json.loads(args.zones.read_text(encoding='utf-8'))
        documents = [(str(path), json.loads(path.read_text(encoding='utf-8'))) for path in args.files]
        errors = lint(documents, zones)
    except (OSError, json.JSONDecodeError) as error:
        print(f'Cannot read mission data: {error}', file=sys.stderr)
        return 1
    for error in errors:
        print(error, file=sys.stderr)
    if errors:
        return 1
    print('Mission data passed structural checks (story flags and gameplay not verified).')
    return 0


if __name__ == '__main__':
    sys.exit(main())
