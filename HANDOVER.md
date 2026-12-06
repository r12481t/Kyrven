# Riftwake cockpit — historical conversation handover

> **Historical document:** This describes the earlier Riftwake browser/cockpit phase and may reference paths not present in this checkout. Current project status, later user decisions, and the Android/Godot work are in [PROJECT_HANDOVER.md](PROJECT_HANDOVER.md). Later instructions supersede conflicting claims below. Preserve this history.

## Start here

The deliverable is `current/riftwake-cockpit.html`, a modified version of the supplied 28 November development build. It is a standalone HTML game: open it in a browser, choose **Settings → View → First person**, and start a chapter. `DECISIONS.md` is the shorter living record of decisions. This document records the wider context, implementation and caveats needed to continue the work.

**The user's key correction:** the agreed cockpit is the **Lark 3D prototype** (`current/lark-3d.html`), not the earlier, flatter procedural 2D cockpit. The main game now composites that 3D cockpit over its game scene. Do not replace it with a different design without agreement.

## User's goal and working preferences

The user wants a cool, beautiful, aesthetically cohesive and convincingly dimensional fighter cockpit, not a window surrounded by generic boxes. They were dissatisfied with work that felt sloppy, low-quality or obviously AI-generated. They want thoughtful, focused refinement—“go deeper into the task not make it bigger”—and prefer the finished result over successive premature presentations. Inspect the actual rendered output and test states before claiming a fix. Be candid about visual or technical limitations.

They asked for questions when needed, but once a direction was agreed, wanted work to continue. They want a decision record maintained as further choices are made. They later said to focus solely on the cockpit; do not change other gameplay without an explicit request. The latest explicit exception was a request to improve the appearance of enemy projectiles.

## Original design brief

The Lark's first-person cockpit should give a seated-in-the-ship feel without obscuring combat. The supplied game draws on a phone WebView canvas. Originally, the static cockpit frame was built and cached by `cockTex(W, H)` and live data drawn by `drawCockpit(A, B)`. The original handoff asked for replacement of those method bodies, with a cached frame rebuilt when resolution changes, no new per-frame gradients, no external images, relative screen positions, and an overhead target of no more than 0.5 ms versus chase view.

Original layout targets were landscape 844 × 390 (19.5:9), 1280 × 720 (16:9), and 1024 × 768 (4:3). The central 60% width and top 80% height were to remain open. Side pillars were to taper from ≤5% width at the bottom to ≤13% at the top; the top bow was ≤7% of height at the sides and zero at centre; the dash was ≤15% of height at centre with the lowest 12% for instruments. HUD elements, altitude, touch buttons and the virtual stick sit above the cockpit. The user later **explicitly relaxed the safe-zone restrictions** to permit a more immersive cockpit. This is a design trade-off, not proof that combat visibility is acceptable.

The style brief described an indigo void, orange horizon, bone-white friendly hardware, orange instrument lighting and acid-lime hostile elements. States requested: normal flight, boost, low hull, hit, roll and takeoff. Live data include hull, boost energy, boosting, roll charges, rolling, bank/spin, pitch, shake, time, and damage events. Original acceptance also called for HUD readability, view switching without restart, 60 fps on a mid-range phone, and comfortable long-chapter damage and roll feedback. Those performance and comfort goals have **not** been established for the present build.

## Design choices reached in chat

- The user chose an interactive HTML prototype; practical fighter aesthetics; actual 3D geometry; visible flight controls; and a more immersive cockpit even if the original view-safe zones had to be relaxed.
- They initially preferred dramatic damage, then clarified that damage should be visibly localised and that hits should **not light up everything**. The implementation uses peripheral cracks and a fading hit fracture; it suppresses the normal hit full-screen flash/vignette in first person. Other non-hit effects can still flash.
- The user requested curved bubble-like canopy glass and bars rising around it. These should feel like a coherent enclosure, not a flat pane or a freestanding hoop. The result remains a stylised prototype and needs further polish.
- They supplied `reference/user-cockpit-reference.png` to illustrate the desired dimensional, integrated cockpit. `reference/lark-cockpit-concept.png` is the selected visual concept. The concept has rendered displays, but later user clarification supersedes that detail: the displays should be **holographic, not physical screens or transparent screen panels**.
- Holograms should be legible and placed on the windshield, with brighter symbology, restrained glow and soft contrast. Avoid crossing metal frames. Prefer useful information over clutter and duplicate reticles.
- The user found full-screen roll dizzying. First-person camera roll was reduced; the player's roll mechanics were not removed. Actual comfort over a full chapter remains untested.
- Boost should be visually perceptible. The present cockpit has modest vibration, a local warm light and some visual streaks; judge whether it meets the user's taste in the real game.
- Top-left hull segments should be hidden **only in cockpit/first-person view**; chase view keeps them. The first-person hologram displays hull.
- Remove the score bar and score values from gameplay; show the score on the **death** screen only. Point-value flight popups are suppressed while non-score feedback, including healing percentages, is retained. Score calculations remain. Victory results and chapter-clear score numbers are hidden in the current build.
- Remove the prior combo bar and chain text. After clarification, retain a compact combo **multiplier** on the left canopy, not as a central display. Combo calculations remain intact. Chase view currently has no replacement combo readout.
- Place the missile warning on the left canopy. The user first requested a placeholder for later connection, then explicitly requested real targeting. The current build changed ground rockets to steer horizontally toward the player and shows a warning while targeting/approaching; it clears when the threat passes or is destroyed. This is a gameplay and balance change that predates the later instruction to work solely on the cockpit. Do not expand or silently change it.
- Latest requested visual refinements: reduce cockpit blur; make enemy energy projectiles look like luminous tapered shots instead of flying boxes. Rocket/missile entities still have physical bodies. The changes to bolt visuals were not intended to change damage, velocity, collision or friendly shots.

## Current architecture and integration

The main game file embeds Three.js and the Lark 3D scene. `window.__larkCockpit3D` lazily creates a transparent WebGL renderer; `drawCockpit` composites its canvas into the game canvas. The cockpit follows the supplied Lark 3D prototype's geometry and lighting. The game HUD is drawn after the cockpit. Hull, boost, missile and combo elements are 2D canvas symbology, not actual volumetric holograms. A cached 2D `cockTex` fallback is used if WebGL initialization fails; the fallback is **not visually identical** to Lark 3D.

The 3D renderer matches the game's backing-canvas pixel ratio, respecting its adaptive resolution, rather than stretching a 1× cockpit on a higher-density display. This improves sharpness where the game renders at a higher backing resolution, but increases GPU work versus 1×. WebGL plus `preserveDrawingBuffer` and per-frame compositing can be expensive. The original 0.5 ms / 60 fps phone constraint is not proven, and this is a substantive departure from the original cached-2D implementation. Do not state that the performance acceptance criterion is met without measuring it on the target WebView/device.

Enemy bolt visuals: on the game's WebGL beam path, enemy non-missile bolts use the existing luminous beam path instead of also rendering the old box-like mesh. A rounded, tapered enemy mesh is used for the non-WebGL fallback. Physical missile/rocket models remain. The user requested a visual change only; retain the existing collision and gameplay values.

The original game is in `originals/riftwake_game_dev.html`; the original cockpit-only methods and sandbox are also included. The original pack describes changing only the two cockpit methods. The user subsequently authorised **updating the game**, including the HUD and roll-rendering code, specifically saying to remove hull bars only for cockpit view. Therefore the current file intentionally changes more than those methods. The original methods/sandbox are references, not a complete patch for the current build.

## Testing completed and limitations

Browser automation loaded the edited game in first-person mode and checked the three target viewport sizes, switching to chase, and no reported JavaScript page errors. A separate test created a ground rocket and verified warning activation, limited horizontal guidance, and warning clearing after destruction. Another test checked that the old gameplay score and combo chain text were absent, the left-canopy multiplier was present, and scoring remained unchanged. A high-density browser check verified that the cockpit and game backing canvases matched in pixel dimensions and that enemy energy bolts took the beam path without pushing their old mesh. These are smoke tests—not a full QA or performance certification.

The 3D cockpit was visually inspected in browser screenshots. It remains substantially simpler than the selected concept/reference; earlier assessments identified a hoop-like canopy, simplified controls, flat surfaces and less convincing materials as remaining issues. Some improvements were made, but the user should judge the current build. UI overlays and first-person readability need further testing during actual combat and on touch devices. The original asset was not supplied as a mergeable 3D model; this cockpit is procedural.

No measurement establishes the 0.5 ms overhead or 60 fps on a mid-range phone. No full chapter of comfort testing, detailed regression of all bosses, or comprehensive gameplay balance test has been completed. The warning logic only covers the modified ground rockets; it should not be described as detecting every possible hostile projectile or future missile type.

## Files

- `current/riftwake-cockpit.html` — latest edited, playable game and primary handoff.
- `current/lark-3d.html` — standalone agreed Lark 3D prototype; useful for design comparison, not the current game integration.
- `DECISIONS.md` — compact living decision log; update as decisions change.
- `reference/user-cockpit-reference.png` — the image the user supplied.
- `reference/lark-cockpit-concept.png` — selected concept image, a visual reference rather than a game asset or approved source for opaque screens.
- `originals/riftwake_game_dev.html` — untouched supplied game build.
- `originals/cockpit_methods.js` and `originals/cockpit_sandbox.html` — supplied original methods and test environment.
- `originals/original-pack-README.md` — supplied pack notes.

## Suggested next step

Open the current game in first person and evaluate it against the user's reference in actual combat, preferably on the target phone. Ask only if a key artistic trade-off is genuinely unclear. Improve the existing Lark 3D cockpit rather than redesigning it into a different frame; prioritise the geometry, physical canopy integration, lighting/materials and clear holograms. Preserve the user's HUD, roll-comfort and localised-damage choices. Measure the 3D compositing cost before claiming mobile readiness. Record any new decisions in `DECISIONS.md`.
