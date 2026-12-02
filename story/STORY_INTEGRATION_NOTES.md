# Story integration notes

The supplied files `Story_truth_source.txt` (story bible) and `story_script.txt` (campaign script shared rules) are preserved verbatim. They establish the current story direction; the architecture plan should be read alongside them. The supplied campaign script describes five act tabs, but the attached text contains shared rules, cast, consequences and timed events rather than the individual act mission entries.

## Story constraints on the architecture

- Kyrven is a compact planet with surface settlements, faceted cloud banks and busy orbit. Preserve the existing sky and cloud appearance. Flight inside dense banks and the cloud escape depend on a feasibility check; if it fails, story beats 6–8 are to be reworked.
- The fixed factions are the Ascendancy, Low Wing, Haulers' Compact and Skyborn. Their information networks, motives and territorial roles differ as described in the story bible. Existing enemy units, upgrades and bosses are not yet assigned to factions.
- The player is a junior Low Wing escort pilot who chooses a callsign. The opening attack, escape and conditional Skyborn shelter are fixed. The script specifies a three-band survivor tally and subsequent character outcomes.
- Characters, mission beats, dialogue and outcomes are fixed per the campaign script. Seeds choose placement and routes; holdings and local faction layout are seeded as described in the bible. The earlier architecture's modular quest assembly is not authorization to vary fixed people, story beats or outcomes; reconcile optional content with the author before implementation.
- Three warned timed events are specified for Acts 2–4. Only one is active at once, none starts inside a mission, and misses change the story without ending the campaign. The script describes a visible timer and holding it during a mission's final beat; exact timing rules need implementation clarification.
- Persist only approved major consequences: survivor band, Skyborn standing, insider outcome, timed-event outcomes and faction intelligence. The campaign script additionally names trail strength, Compact standing, settlement state, Joss's fate and Act 5 help. Clarify whether these are derived from the approved items or separately stored before designing the save schema; do not drop their effects.
- Enemy intelligence follows actual observations and faction-specific report paths; the story bible limits player interference with Ascendancy intelligence in the base story to the double-agent mission. This narrows the earlier general proposal for mission-specific report interference.
- Final names, plot twists and character fates are spoilers. Do not introduce them into promotional materials without approval.

## Items to confirm with the author

1. Obtain the five individual act mission entries, or confirm that they are still being written.
2. Resolve whether the explicitly listed timed-event consequences are stored separately or derived, and whether resets of ordinary activity apply across all save/reload situations.
3. Clarify how the timed-event clock behaves in missions other than their final beat, and when events become eligible.
4. Determine which optional quests, if any, may be assembled from authored modules without altering fixed characters, beats, dialogue or outcomes.
5. Refine the detailed input mappings and aircraft-like hover feel with playtesting. The user chose to rebuild the main game, retaining the cockpit, ships, faceted clouds and sky; direct pitch/roll plus separate yaw, throttle and precision movement; and keyboard/mouse, controller and touch from the start.
