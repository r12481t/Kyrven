# Kyrven — decision record

## Current decisions — supersede conflicting historical notes below

- Current detailed handover: [PROJECT_HANDOVER.md](PROJECT_HANDOVER.md). The Godot free-flight/world prototype and reusable Android launcher are experimental, not the completed game. Older browser/cockpit-only restrictions below are historical; the user later explicitly requested wider free-flight, world, Android launcher, flight physics and cloud work.
- Mobile testing is through a reusable native Android host and private GitHub Actions artifacts, with individual GitHub collaborators and owner-triggered builds; no new web build. The owner manages the permanent signing key personally; do not generate a replacement.
- The latest cloud direction explicitly supersedes the earlier requirement to retain faceted cloud meshes: natural, cinematic, layered cloudscapes with irregular dense centers and soft thin edges, negative space, atmospheric depth and a smooth fly-through. See [cloud brief](godot/docs/CLOUD_DESIGN_BRIEF.md). Initial clouds may be nearby/overhead; later clouds should load far away and then remain geographically fixed. The live cloud redesign remains unfinished. Target 60 FPS where practical; real-device measurement is required.
- Fighter-like assisted flight with a cockpit-fixed camera and low-speed VTOL; hover is a visible toggle, off by default. The user chose a test target of 600 m/s on normal throttle, around 0–100 m/s in 3 seconds and stronger-than-Earth provisional gravity. These are experimental tuning, not final lore or a literal F-15 simulation. Phone feedback on the latest tuning is still needed.
- Mobile controls: floating left pitch/yaw, fixed right roll/lift, absolute throttle, transparent sticks; no precision mode. Land only on clear land with slope/attitude ≤5°, descent ≤2 m/s and horizontal speed ≤3 m/s; otherwise crash/restart. Remove the ground-height and vertical-speed HUD, proximity visual warning and sound. Rocks and vegetation remain visual-only.
- Story sources are the newer two `story/*.docx` files and `story/track-b-missions-and-story.md`. The user's 12,740 km diameter conflicts with the campaign script's 22,000 km circumference; ask before reconciling. Authored reservations, story coordinates and turbo rules remain unsettled.
- Propose repository deletions for approval. Only the exact duplicate `cockpit_DECISIONS.md` was approved for removal; preserve unrelated local changes.

## Historical Riftwake/cockpit decisions

This is a working record of decisions made in the conversation. Update it as new decisions are made; newer decisions supersede conflicting earlier ones.

## Direction and scope
- The goal is a beautiful, convincing Lark spacecraft cockpit, not merely a dark window. The user supplied a cockpit reference and selected a concept image for the visual direction.
- The chosen implementation reference is **Lark 3D** (`lark-3d.html`): wide curved canopy, dimensional flight controls and consoles. A subsequent, unrelated 2D canvas cockpit was rejected; the game was updated to use Lark 3D geometry.
- Styling should favour a compact, practical fighter: bone-white and indigo hardware, orange/amber lighting, and a restrained Dusk rift palette. The user preferred real 3D geometry over a 2D simulation and allowed the initial safe-zone limits to be relaxed for immersion.
- Work is now focused solely on the cockpit. Do not change other gameplay without a new request.

## Display and feedback
- Displays are **holographic**, not opaque screens or glass monitor panels. Make them bright and legible with controlled glow and contrast, placed on the windshield; do not let HUD elements cross metal frames.
- Keep the top-left hull segments in chase view, but hide them in first person. Hull remains visible on the first-person holographic HUD.
- Remove the score from gameplay and show the score on the death screen only. Scoring calculations remain intact; point-value popups are suppressed during flight.
- Remove the old combo bar and chain text. In first person, show combo status as a compact multiplier on the left canopy, not in the centre HUD. Combo mechanics remain intact.
- Show the missile warning on the left canopy. The user initially wanted a placeholder for later integration, then explicitly requested it connected to real missile targeting. Ground rockets were subsequently given limited horizontal guidance, and the indicator is tied to their targeting/approach state. This prior gameplay change remains in the current build; do not expand it without permission.
- Damage should be visible as localised canopy damage. Taking a hit must not light up the entire first-person view. Low-hull cracks are peripheral and the fresh-hit mark fades.
- Boost should have visible feedback. Roll must remain perceptible without the dizzying full-view motion; first-person camera roll is reduced while gameplay roll mechanics remain intact.

## Implementation and verification
- The supplied game is a single HTML file with a 2D canvas renderer. The current build embeds the Lark 3D WebGL code and composites it onto that canvas in first person; a cached 2D fallback is used if WebGL cannot initialise. The original brief's cached-2D / 0.5 ms performance target is therefore **not yet verified**, and actual phone WebView testing is required.
- View switching should work without restarting. HUD and touch controls are drawn above the cockpit.
- The cockpit has been visually checked at 844 × 390, 1280 × 720 and 1024 × 768 in browser automation; that is not a substitute for phone performance or full-chapter comfort testing.
- Do not claim the prototype matches the concept art's production quality without visual verification. The user specifically asked for critical inspection and for focused depth rather than feature expansion.

## Visual refinements
- Cockpit rendering should be crisp rather than blurry. The 3D layer matches the game canvas backing-pixel ratio, respecting adaptive resolution rather than forcing a higher resolution on slower devices.
- Enemy energy projectiles should read as luminous, tapered shots rather than flying boxes. This is a visual change; projectile damage, speed, collision, and friendly shots are unchanged. Rockets retain their physical missile appearance.
