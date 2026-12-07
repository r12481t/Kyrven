# Kyrven: Free Flight and Campaign Architecture Plan

> **Historical planning draft:** For current implementation and newer decisions, see [PROJECT_HANDOVER.md](PROJECT_HANDOVER.md). In particular, the user later requested natural cinematic clouds rather than preserving visibly faceted cloud meshes, and selected native Android testing. The older passages below are retained for historical context, not current requirements.

**Status:** Planning draft. The user has requested that work begin on free movement and game fundamentals; the prototype's controls and scope still need confirmation. Proposed architecture and milestones remain subject to review, and the current game remains the baseline until a replacement is approved.

**Story update:** The authoritative files are `story/kyrven-story-bible.docx`, `story/kyrven-campaign-script.docx`, and `story/track-b-missions-and-story.md`; see `story/STORY_INTEGRATION_NOTES.md` for implementation cautions. Earlier proposals in this plan do not override those sources.

## 1. Vision and agreed direction

- Replace the guided rail-shooter campaign with accessible, nimble **aircraft-like free flight** along a designed story journey. Players can turn around, backtrack, stop or hover; speed is player-controlled within mission-dependent limits. Movement combines pointing the ship with some independent movement for precision.
- Prioritize cockpit view. Plan keyboard/mouse, controller and touch from the start; exact mappings and chase-view support remain open.
- Begin with a **compact, dense planet and its orbit**, designed for seamless travel between surface, atmosphere and space. Plan wider expansion without assuming multiple worlds are in the first scope. Landing at locations is desired; its interaction is undecided.
- Retain the faceted clouds and sky as protected elements of Kyrven's identity. Do not redesign them without approval. Consider performance adaptations only with visual review and approval.
- Keep a handcrafted story, key story moments, world modules and quest components. Generate the broader world, missions, faction distribution and relationships from a player-chosen or random seed, under authored rules. The same seed must produce the same **initial** world across supported devices; actions afterward can change it.
- Explore freely between story milestones. Some story events wait for the player; others may be time-sensitive. Some failures change the story, while others allow or require retries. Major story and selected mission consequences persist; ordinary activity may reset.
- Enemy squadrons pursue their own missions and coordinate situationally. For example, convoy escorts balance protecting the convoy and intercepting an attacker; a losing squad's response depends on its orders. Enemy encounters are to be redesigned for free flight, not automatically copied from the rail game.
- Use a **hybrid enemy system**: a model trained and validated before release for a bounded task, alongside explicit mission planning and intelligence that adapt during a campaign. The model's exact task and feasibility are not yet established; do not assume a neural network is inherently better.
- Campaign intelligence reflects observed equipment, outcomes, combat and flight performance, and specific tactics. Credible reports from encounters, witnesses and communications can spread within and between some factions. Reports are mostly accurate; local reactions can occur in a fight, while broader preparation takes time. Reputation persists across the long story campaign but can decrease gradually after credible reports of weaker performance. Convey its effects through the world, not a numeric reputation meter. Interfering with intelligence is limited to specific missions. Responses can involve tactics and resources, constrained by actual information, communications and available resources.
- Preserve the user's auto-fire requirement: **auto-fire only when a live enemy is inside the lockhair**. Critical warnings and control instructions must remain visible and understandable. Any redesign of defensive rolls requires discussion.

## Technology direction update

The user chose Godot for the new game and requested no enemies for now. `godot/` starts a GDScript flight foundation; the JavaScript prototype is earlier exploratory work, not the target engine. Preserve the existing cockpit, ship, faceted clouds and sky during the eventual migration. GitHub Actions checks branches containing the workflow and publishes debug flight-test APKs as pre-release assets.

## 2. Existing baseline and implications

The current game is a browser-based single-file build generated from `code.html` and `audio.json` via `build.py`; the dev and release builds are `dev.html` and `index.html`. Current simulation and rendering assume a predominantly forward-facing rail: for example, movement and projectile spawning in `updatePlayer`, scenery advancement in `stepScenery`, camera setup in `camSet`, enemy behavior in `updateEnts`, and scripted encounters. Existing formations and Tether Kite pairing use programmed behavior. The game also contains embedded neural-network weights and an inference function used by enemy maneuver and seeker logic; its training history and effectiveness have not been established.

Free flight requires coordinated changes to movement, camera, world coordinates, aiming, enemies, collisions and encounter progression. Reusing assets or ideas is possible, but existing behavior should not be presumed compatible. This is a substantial redesign rather than a camera tweak.

## 3. Proposed architecture — to review

### 3.1 Flight and camera

- Represent the ship with a world position, orientation and velocity, separating physical direction of travel from the camera and the aiming reticle. Define bounded arcade handling: turning, acceleration, drag, braking, hover and limited independent movement. Exact handling values and how an aircraft-like ship hovers are open design decisions.
- Provide a shared action interface for keyboard/mouse, controller and touch, with device-specific layouts, remapping where feasible, accessibility options and clear instructions. Avoid designing touch as an afterthought.
- Attach the cockpit camera to the ship orientation with configurable comfort options; account for camera shake, motion sensitivity and reduced-motion preferences. Decide whether a chase camera is also supported.
- Move firing, target projection, collision and warnings into consistent world/camera space. Auto-fire checks a live enemy against the actual displayed lockhair; manual fire remains independently controlled. Test behind-camera, off-screen, occluded and dead targets explicitly; whether occlusion blocks a lock is an open rule.
- Establish collision, damage, landing and safe recovery rules before producing large amounts of world content.

### 3.2 Seamless seeded world

- A versioned world generator uses a seed and authored module library to produce an initial world description: regions, routes, landmarks, faction presence and eligible quest placements. Stable IDs identify generated objects independently of runtime load order.
- Generate using deterministic algorithms and explicit integer-based random streams where practical, with stable ordering and canonical serialization. Test identical initial world descriptions across supported browsers/devices; visual rendering need not be pixel-identical. Pin generator and content versions in saves and shared seeds, since future content changes can otherwise change an old seed. Define a migration or legacy-version policy before release.
- Stream nearby world regions and detail levels based on player position while preserving the illusion of seamless flight. Surface, atmosphere and orbit need a shared coordinate and scale design; tackle precision, horizon/altitude transitions, cloud rendering, loading budgets and mobile memory explicitly. Seamless travel is a requirement to validate, not a claim the existing engine already supports it.
- Store persistent consequences separately from the generated baseline. Save only approved persistent story/mission changes, faction intelligence, player state and other necessary campaign state; ordinary activity may be regenerated. Define exactly what persists, how revisits work, and how time-sensitive events continue when regions are unloaded.
- Author placement constraints and validation for modules: accessible travel, clear flight paths, suitable altitudes, believable faction connections, compatible story prerequisites and valid landing sites. Protect the sky/cloud look and combat readability.

### 3.3 Story and modular quests

- Model handcrafted story milestones as explicit prerequisites, outcomes, retry/branch rules and links to generated locations. Distinguish player-triggered events from time-sensitive events; communicate deadlines and meaningful failure clearly without assuming every failure resets.
- Assemble modular quests from authored roles, objectives, locations, constraints, dialogue and outcomes. Generation must check compatibility, reachability, faction motivations, sequencing and completion/failure states. A generated quest is not automatically coherent merely because its parts are authored.
- Keep squadron missions separate from player objectives: an enemy might escort a convoy whether or not the player attacks it. Specify success, failure, priority, resources and permitted reactions for each mission type.

### 3.4 Squadrons, tactics and learned behavior

- Propose a layered design: **mission objective → squad assessment and role assignment → individual maneuver selection → flight controls**. Squads make decisions based on available observations, orders, allies, threats and resources, not perfect world knowledge.
- Example under discussion: a convoy escort evaluates threat position and convoy progress, assigns protection/interception roles, changes assignments when ships are lost and may disengage or persist according to orders. These are examples, not finalized tactics or difficulty values.
- Prototype a deterministic, non-neural tactical baseline first for comparison. Select one bounded candidate for the pretrained model only after identifying a measurable need. Train offline using a specified simulator, observation/action space, objectives and safety constraints; validate on unseen seeds and situations. Measure mission performance, recognizable tactics, fairness, runtime cost and failures against the baseline. A model is not guaranteed to outperform it.
- Use explicit safety and fairness checks around learned outputs: available information, feasible flight envelopes, collision avoidance, response times, attack windows and resource constraints. Specify fallback behavior for invalid or unsafe outputs. Decide how difficulty settings affect reaction, coordination and resources without hidden knowledge or unavoidable attacks.
- Keep model version, training methodology and evaluation results reproducible. Ship inference only if model size, CPU/memory and battery costs are acceptable on supported desktop and mobile browsers.

### 3.5 Intelligence, reputation and adaptation

- Separate **actual performance**, **observations**, **reports**, **faction knowledge** and **tactical response**. Enemies only act on information they plausibly receive. Reports are mostly accurate but can be partial or delayed; they may travel through witnesses and communications, and only some factions share knowledge.
- Track observed equipment, combat outcomes, mission results and recurring tactics as distinct signals rather than a single unexplained power score. Define measurement windows, evidence thresholds, confidence, aging and gradual decreases from credible poor-performance reports. Avoid interpreting an intentional retreat or an optional objective as incompetence without context.
- Local squads can react during an encounter based on what they observe. Broader faction preparations require a report to reach a relevant faction and enough time/resources to respond. Specific missions may allow the player to interfere with reporting.
- Adapt tactics, unit selection and deployments within world constraints. Responses need readable in-world cues, counterplay and tests against runaway escalation, repetitive counters, softlocks and punishing experimentation. Exact difficulty boundaries and how to prevent a strong player from being trapped by a resource spiral remain open.

## 4. Proposed milestones and decision gates

1. **Design foundations:** resolve flight feel, control layouts, world scale/landing, campaign structure, tactical fairness and persistence. Review a written specification before committing to implementation.
2. **Technical feasibility:** investigate world-coordinate precision, seamless surface-to-orbit transitions, existing cloud compatibility and browser/mobile budgets. Report risks and alternatives rather than quietly reducing scope.
3. **Flight and camera vertical test:** build a limited test scene only after approval. Verify free turning, hover, controls, cockpit comfort, lockhair auto-fire and collision across input types. Preserve the current game until replacement is approved.
4. **Mission AI test:** compare an objective-driven squad baseline with a bounded pretrained model in a convoy-style scenario. Inspect behavior, counterplay, performance, reliability and adaptation. Model use remains contingent on evidence.
5. **Generation and persistence test:** prove seed reproducibility, authored module constraints, quest validity, save/load and major-consequence persistence across supported devices.
6. **Campaign vertical slice:** connect one handcrafted story segment, landing, an explorable region, one modular quest and a mission-driven enemy encounter. Validate narrative pacing and consequences with human playtesters.
7. **Expand and replace:** only after each gate is reviewed, adapt the remaining planned campaign, progression, tutorials and content. Build, regression-test and package the replacement after approval.

These are proposed milestones, not a commitment to begin implementation or an estimate of effort.

## 5. Validation requirements

- **Automated:** world-coordinate and collision tests; deterministic seed snapshots across supported environments; quest constraint/property tests; save/load and generator-version tests; report propagation and decay scenarios; squad objectives/role changes; model safety/fallback and baseline comparisons; auto-fire reticle regression; input and reduced-motion regressions.
- **Human playtests:** cockpit comfort, flight precision and accessibility on desktop/controller/touch; readable tactical intent and warnings; satisfying enemy counterplay; sensible quest placement and story continuity; credible world details; cloud and sky visual fidelity. Record actual device/browser and build versions.
- **Performance:** profile representative desktop and mobile browsers for frame time, memory, loading/streaming, model inference and battery/thermal constraints. Set budgets after target devices are agreed. Automated simulations cannot establish perceived quality, visual fidelity or fun.
- **Release safety:** maintain a playable baseline, test dev and release builds, and verify the distribution package. Define how saves and seed versions remain compatible before migrating player progress.

## 6. Open decisions

1. Control mappings and detailed aircraft/hover feel; how much independent movement is allowed; chase-view availability.
2. Aiming and locking in three dimensions, occlusion rules, existing weapon adaptation and defensive roll redesign.
3. Landing flow and permitted interactions; whether the player ever leaves the ship has not been established.
4. Surface/orbit scale, boundaries, travel time, target devices and performance budgets.
5. Factions, story premise and key milestones; which timed events can be missed and which allow retry.
6. Exact module/quest vocabulary, generation rules, information sharing and persistence policies.
7. Enemy sensor and communication rules, tactical behaviors, difficulty boundaries and fair responses to player strength.
8. The model's task, training data, algorithm, evaluation thresholds, runtime budget and fallback; these require experiments rather than assumptions.
9. How existing ships, upgrades, Flak Tripods, Tether Kites, bosses and saves carry over. Their identity and user-specified mechanics should be reviewed individually before redesign; no blanket removal is approved.
10. Schedule, staffing, target release scope and approval criteria for each phase.
