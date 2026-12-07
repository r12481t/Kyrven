# Track B: Missions and story

Track B builds everything the player does and reads, in thirteen milestones from mission data to balance and QA. Sizes are relative: S is a few days, M about two weeks, L about a month for one person, to be corrected once you know your pace.

## Milestones at a glance

Mission IDs such as A2-04 come from the Campaign Script and are not Track A milestones. Until G2, Track B builds on a stub world, so most of it can start on day one.

| ID | Milestone | Size | Needs | Feeds gate | Exit test |
| --- | --- | --- | --- | --- | --- |
| B0 | Mission data and stub world | S | None | G0 | A test mission loads from data and runs on the stub world |
| B1 | Combat core | M | B0 | G1 | A fight at the enemy cap holds the frame budget, and every unit has a faction |
| B2 | Mission engine | L | B0, B1 | G1 | A chain, an open, an optional and a timed test mission run from data, with a debug panel |
| B3 | Act 1a: airfield and escape | L | B1, B2, A4 | G2 | Takeoff under fire to the cloud edge plays on real Draxen terrain with the survivor tally counted |
| B4 | Act 1b: clouds and Skyborn | M | B3, A5 | G3 | The cloud escape, standoff and shelter play end to end |
| B5 | HQ, comms and people | L | B2 | G3 | Land in the hangar, take a briefing, repair, upgrade and accept a side job over comms |
| B6 | Factions and information | L | B2 | G4 | Reports travel at each faction's speed and the commander visibly adapts |
| B7 | Act 2: Rebuild | L | B4, B5, B6, A6 | G4 | Act 2 plays from the HQ, including Move In and the Dusk timed event |
| B8 | Act 3: The insider | L | B7 | G5 | All three insider outcomes play, with the prisoner timed event and the HQ move |
| B9 | Act 4: Break the hold | L | B8 | G5 | Fleet cover breaks, the first commander clash plays, and the extraction-push timed event works |
| B10 | Act 5 and epilogue | L | B9 | G5 | Station strike, final duel, withdrawal, flight home and the epilogue variants |
| B11 | Finds content (Track A picks this up) | M | A7, A8 | G5 | All six find types work in a seeded region, and destroyed outposts stay destroyed after a reload |
| B12 | Balance and QA | M | B10, B11 | G6 | Branch coverage tests pass and a full run plays from start to finish |

## B0 to B2: foundations

### B0. Mission data and stub world (S)

**Goal.** Missions can be written as data and flown before Track A's world exists.

- [ ] Define the mission format: ID, name, type (the 13 types in the Campaign Script), role (chain, open, optional, timed or conditional), prerequisites, zone, objectives, rewards, branch flags and what happens on failure
- [ ] Write a mission linter that catches broken prerequisites, missing zones and unreachable missions
- [ ] Build the stub world: flat sea at sea level that answers the world query, with reserved zones shown as markers
- [ ] Load one test act's missions from the script into data
- [ ] Add a debug command to start any mission by ID

* [ ] Store mission data as text files that Git can merge (JSON or text resources), one file per act
* [ ] Build the stub world as a Godot scene that answers the world query

**Done when.** A test mission loads from data and runs on the stub world (G0).

### B1. Combat core (M)

**Goal.** Fights are fair, readable and cheap enough for a phone.

- [ ] Guns and the lock-hair, with auto-fire only while a live enemy is inside the lock-hair
- [ ] Hit feedback that shows which part was hit and where damage came from
- [ ] Fairness rules for enemy attacks. Carry over the earlier game's rules if they still fit: hurtboxes no larger than the drawn parts, a clear telegraph before every damaging attack, a short grace after a hit
- [ ] Base enemy AI: patrol, engage, evade, fly in squads
- [ ] Assign the existing units (Flak Tripods, Tether Kites, bosses) to factions, one review each, which closes that open item in the bible
- [ ] A cap on live enemies per zone, with pooled projectiles and effects
- [ ] Run a worst-case fight on the reference phone and hand the numbers to G1

* [ ] Port the enemy models, effects and sound from the web prototype that still fit, one unit at a time

**Done when.** A fight at the enemy cap holds the frame budget and every unit has a faction.

### B2. Mission engine (L)

**Goal.** The whole campaign's rules run from data.

- [ ] A state machine for each mission: available, active, done, failed, missed
- [ ] The mission board: one story mission active plus up to three optional jobs pinned on the map. Dropping a story or optional mission is free, and dropping a timed event counts as a miss after a confirmation
- [ ] Timed events on a travel-aware clock: the player's flight time at the moment of warning plus a fixed working time, shown on the map marker, and only fired in free flight
- [ ] Conditional missions that appear from flags, such as the insider outcome
- [ ] The consequence store: survivor tally, Skyborn standing, insider outcome, timed events done or missed, what each faction has learned, and destroyed outposts
- [ ] A scripting API: spawn waves, set objectives, show text panels, end with an outcome
- [ ] Zone requests to Track A: activate reserved zone Z with these seed fields
- [ ] A debug panel to jump to any mission, set any flag and force a failure

**Done when.** A chain, an open, an optional and a timed test mission run from data, and the debug panel can reach any state (G1).

## B3 to B5: the opening and the HQ

### B3. Act 1a: airfield and escape (L)

**Goal.** The opening attack plays as designed, from the first strike to the run for the clouds. It starts on the stub world and moves to real Draxen terrain when A4 lands.

- [ ] Takeoff under fire, with the basics of flight and combat taught in the middle of the chaos
- [ ] Cover the escape in waves while other pilots, crews and civilian transports launch
- [ ] The survivor tally: pilots, aircraft and civilians who get out, decided by how well the player flies
- [ ] The scripted moment when the base falls, with the commander, Ceren Valdane, seen at a distance
- [ ] The first clue: the strike went straight to the hidden strips with no search pattern
- [ ] Characters who always survive (Tavin Rook on the radio, cell leader Maren Ashby) and the wingmate, Pip Calloway, who lives or dies on the tally, with both versions written
- [ ] A minimal text panel for dialogue until B5 replaces it
- [ ] Seed fields limited to attack bearings and patrols, since the airfield, strips and settlement are fixed zones in Draxen
- [ ] Act 1 missions A1-01 up to the run for the clouds, as listed in the Campaign Script

**Done when.** Takeoff under fire to the cloud edge plays on real Draxen terrain and the tally counts correctly across test runs (G2).

### B4. Act 1b: clouds and Skyborn (M)

**Goal.** The opening ends with the player sheltered by the Skyborn and owing them a favor.

- [ ] The run for the clouds: pursuit ends at the bank edge because Ascendancy sensors fail inside
- [ ] Inside the banks: the group is cut off and some aircraft are lost or separated
- [ ] The Skyborn standoff: craft surround the survivors, then offer conditional shelter
- [ ] Introduce the elder, Nahl, and the liaison pilot, Kei
- [ ] Count the cost: show who made it, and save the tally as the first lasting consequence
- [ ] Start the Skyborn standing value
- [ ] If A5's feasibility decision chose the fallback, rework these beats to match
- [ ] The remaining Act 1 missions, up to A1-13

**Done when.** The whole opening plays end to end through the cloud escape (G3).

### B5. HQ, comms and people (L)

**Goal.** The place the player returns to, and the way people talk to them, work on a phone without leaving the cockpit.

- [ ] The HQ hangar: the player lands inside the mountain and stays in the cockpit
- [ ] Overlay panels for briefings, repairs and upgrades
- [ ] The faceless 2D figure system: figures told apart by silhouette, colour and insignia, with text first and recorded voice possible later without changing the script
- [ ] A text panel queue with speaker, skip and replay
- [ ] The comms window that always works anywhere, carrying side jobs and timed warnings
- [ ] Repairs: free but they take time at Dov Hale's bay
- [ ] Upgrades: cost parts from Recover missions, salvage and wreck fields, with a fixed number of slots and no money
- [ ] Briefing flow. The World tour suggests one briefing reveals a whole Part and its missions run from the comms. Decide this before building
- [ ] Voices of the briefing channel: Tavin Rook in Acts 2 and 3, then Maren Ashby in every outcome

**Done when.** The player can land in the hangar, take a briefing, repair, upgrade and accept a side job over comms (G3).

## B6 to B8: factions, Act 2 and Act 3

### B6. Factions and information (L)

**Goal.** What the factions know about the player is plausible, and the commander's adaptation is something the player sees in the world and not in a number.

- [ ] Standing with the Haulers' Compact and the Skyborn, earned through what the player does, and saved
- [ ] Faction knowledge: what each faction has plausibly learned about the player
- [ ] Report speeds: the Ascendancy slowly up a chain but with a heavy response once a report is accepted, the Compact widely but late and incomplete, the Low Wing quickly within its cells, the Skyborn never
- [ ] Observation events: equipment seen, combat outcomes and recurring tactics become reports
- [ ] Commander adaptation: local squads react during a fight, broader changes take time, and the player sees new formations, countermeasures and squadron mixes. Every response has counterplay, and credible reports of weaker play ease the pressure
- [ ] The abstract strategic layer: squadrons and convoys as data, updated about once a second, turned into real aircraft only when they enter the bubble, each with its own mission whether or not the player is near
- [ ] A hook for the one mission type that interferes with intelligence

**Done when.** In a test where the player repeats one tactic, the Ascendancy's response arrives late, shows up in the world, and can be countered (G4).

### B7. Act 2: Rebuild (L)

**Goal.** The Low Wing finds its feet. Missions A2-01 to A2-14, A2-03b and the Dusk timed event, as written in the Campaign Script.

- [ ] A2-01 to A2-03: the Skyborn's first favor, escorting a drifting settlement out of a bank the Ascendancy is about to open. The survivors may fly cover but not strike the platform, and the opening's tally makes it easier or harder
- [ ] A2-03b Move In: the column crosses from the Aetheric banks to Valemere in high-speed mode, and the playable part is the last approach through the valleys. This is where the mode is first taught
- [ ] A2-04 to A2-08: the cells, the Old Strip, the convoy and the council in Valemere
- [ ] A2-09 to A2-14: the platform in a Zephyr Sea bank on Valemere's side
- [ ] A2-TE1: Brannoch Dusk leaves Kyrven. The window is the flight time to his Solspire dock (about 7,000 km) plus 6 minutes. Missing it makes the insider trail go cold and the story goes on
- [ ] Open and optional missions, once the chain missions play

**Done when.** Act 2 plays from the HQ, including Move In and the timed event, and both outcomes of the timed event continue the story (G4).

### B8. Act 3: The insider (L)

**Goal.** The player finds the insider and makes the choice that shapes the rest of the story.

- [ ] A3-01 to A3-03 and A3-01b: the Dusk trail. Dusk will not name the seller but gives the time and channel of the sale, which the player matches against Tavin's shift logs. His price is a convoy escort past an Ascendancy patrol, cheaper if the Compact has seen the player protect convoys
- [ ] A3-04 Ashes and A3-08 at the Old Strip, with the long return flight to Draxen
- [ ] A3-06 and A3-07 in Thalassia: the toll corridor and Harrow's arena
- [ ] A3-TE2: the Ascendancy moves settlement prisoners offworld, caught over the open sea on the way to the Thalassia lift
- [ ] A3-09 and A3-10, then the insider choice with its three outcomes. Expose means imprisonment, with Tavin's full testimony about the settlement deal and Ceren's role. Spare means Tavin is cast out alive and returns in Act 4 with genuine intel, at the cost of some Low Wing support in the final strike. Turn means a decoy rendezvous that draws a squadron away, and an ambush if Ceren sees through it
- [ ] A3-11 Move Out, only if Tavin is spared: the HQ moves to a second mountain, assumed to be in Valemere
- [ ] Optional missions A3-O1 to A3-O3, and any Act 3 mission in the script not listed above, such as A3-05

**Done when.** All three outcomes play, each saves, and each changes Act 4 and Act 5 as designed (G5).

## B9 to B12: Acts 4 and 5, finds and QA

### B9. Act 4: Break the hold (L)

**Goal.** The Low Wing breaks the Ascendancy's grip on the orbit. Missions A4-01 to A4-12 and the extraction-push timed event.

- [ ] Eldermire: the rally bank and the deep banks (A4-01, A4-08 to A4-10)
- [ ] Frosthelm: the climb corridor, the carrier bays and the tender route (A4-02 to A4-07)
- [ ] The north-east high air between Eldermire and Frosthelm (A4-11, A4-12)
- [ ] Take out fleet cover and escorts to break the orbit hold
- [ ] Face the commander: an inconclusive clash in which Ceren Valdane escapes and adapts
- [ ] A4-TE3: the Ascendancy pushes extraction into a Skyborn bank. Missing it changes the Skyborn's standing and the story goes on
- [ ] Carry the Act 3 outcome in: the Turn decoy opens a gap in fleet cover, and a spared Tavin returns with genuine intel on the loading station

**Done when.** Fleet cover breaks, the first clash plays, the timed event works both ways, and each insider outcome changes Act 4 as designed (G5).

### B10. Act 5 and epilogue (L)

**Goal.** The final operation, the duel and the ending. Missions A5-01 to A5-12 and the epilogue.

- [ ] A5-01: the planning table at the HQ in Valemere
- [ ] A5-02 and A5-04: the staging bank in Eldermire and Cold Route to the high air above Nyxreach
- [ ] A5-03 and A5-05 to A5-11: Nyxreach and the loading station above it, ending in the decisive duel with Ceren Valdane, who survives
- [ ] The honest report that follows, the Ascendancy's withdrawal and the settlement freed
- [ ] A5-12: the flight home across the east-west wrap in high-speed mode with the surviving wing, and the withdrawal watched from the ridge above the Draxen settlement
- [ ] Insider variants: a quiet scene with Tavin after Expose, reduced Low Wing support after Spare
- [ ] A short epilogue that varies with the saved consequences (insider outcome, Skyborn standing, survivor tally) while the finale stays the same
- [ ] Optional missions A5-O1 to A5-O3

**Done when.** The strike, duel, withdrawal, flight home and every epilogue variant play (G5).

### B11. Finds content (M, Track A picks this up)

**Goal.** Every kind of find is worth flying to. Track A builds the kit in A7. This milestone fills it.

- [ ] Recipes for the six find types in the site registry: wrecks and crash sites, abandoned Low Wing strips and caches, Compact waystations and relays, Skyborn drift settlements and glass gardens, Ascendancy outposts and platforms, natural wonders
- [ ] Rewards inside the existing economy: parts for upgrade slots, standing, log fragments, tips on other finds. No money
- [ ] Outposts as a fight with salvage and thinner patrols nearby. A destroyed outpost stays destroyed, saved as a flag on its cell
- [ ] Hints from Compact brokers, Skyborn elders and comms chatter that give a direction and a region, never a marker
- [ ] A few hand-placed finds per region, written to fit each region's role
- [ ] Check parts income against the number of upgrade slots

**Done when.** All six types work in a seeded region and destroyed outposts stay destroyed after a reload (G5).

### B12. Balance and QA (M)

**Goal.** Every branch works, and the game is fair on the reference phone. Both people work on this one.

- [ ] A difficulty pass per act
- [ ] Branch coverage tests through the debug panel: every insider outcome against both survivor extremes, completed and missed timed events, high and low Skyborn standing, and destroyed outposts
- [ ] A full linter run, plus a check that nothing is missed silently
- [ ] A read-through for consistency of names, characters and consequences
- [ ] A first-time player pass on the tutorial and on text readability on a phone
- [ ] A bug sweep on the reference phone and a timed full run

**Done when.** The coverage tests pass and a full run plays from start to finish (G6).
