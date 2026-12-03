# Draft mission data validation

`godot/tools/lint_missions.py` checks structural consistency of draft playable
mission JSON. It does not execute missions, validate prose against the campaign
script, prove flags are achievable, or establish that a zone has been built.
There is not yet a mission runtime, a playable test mission, or a complete B0.
The source-preserving index in `story/mission_reference/` is separate and
is not playable mission data.

Run `python3 godot/tools/lint_missions.py --zones zones.json act-1.json ...`.
The zone file is a JSON array of known nonempty zone IDs; it is not the
prototype's geographic exclusion file. Each act file has `version: 1` and a
`missions` array. Each mission has:

- `key`: unique internal identifier; `story_id` and `name`: source ID and name.
  Branch variants may share a story ID but require different internal keys.
- `types`: one or more names from the campaign script's 16-type table;
  `role`: `chain`, `open`, `optional`, `timed`, or `conditional`.
- `zone`, `setup`, and `seed`: nonempty strings. `seed` may say `none`.
- `objectives`: one or more strings; `beats`, `rewards`, and `branch_flags`:
  string arrays (empty where none). `failure`: `retry`, `story`, or `none`.
- `prerequisites`: array of alternatives, each an array of mission keys that
  must all be completed. An empty outer array means no mission prerequisite.
  For example, `[["a", "b"], ["c"]]` means both a and b, or c. Conditions
  involving flags require future runtime logic and are not evaluated here.

The linter detects malformed fields, unknown zones and prerequisite keys,
duplicate internal keys, and missions with no structurally reachable
prerequisite path. This is not a final schema or a claim that all the campaign's
conditions can be represented by these fields.
