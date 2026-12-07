# Story integration notes

The user identifies the following files as the sources of truth, replacing the earlier story and script text files:

- `kyrven-story-bible.docx` — story bible.
- `kyrven-campaign-script.docx` — campaign rules, world tour, and five act mission lists.
- `track-b-missions-and-story.md` — Track B milestones.

The two Word documents were uploaded with `.md` names but are DOCX files; their contents are preserved unchanged and their extensions corrected. Consult the source documents directly rather than treating the prototype or older planning notes as authoritative. The later cloud brief requests natural cinematic clouds rather than retaining visibly faceted cloud meshes; see `../godot/docs/CLOUD_DESIGN_BRIEF.md`.

## Implementation cautions

- The campaign script identifies reserved zones by region, but not their exact mapped coordinates or boundaries. It marks parts of the world tour as drafts or proposals.
- High-speed mode's speed and operating rules are open in the campaign script; suggestions are not settled rules.
- The script states a 22,000 km world circumference, whereas the user previously specified a 12,740 km diameter and the current prototype uses that diameter. Confirmation was requested before changing the planet scale.
- Track B refers to 13 mission types, while the campaign script lists 16. Do not silently exclude types.
- Story and combat are not implemented by the prototype, and automated checks do not constitute phone or human playtesting.
