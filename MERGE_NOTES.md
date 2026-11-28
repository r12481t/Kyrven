# Merge notes
Method: base = v9.3 source with p13 (gunner patch) reversed; ours = riftwake-cockpit.html; theirs = v9.3 code.html. git merge-file three-way; 2 conflicts, both resolved by hand.

Conflicts
1. BEAMS table: kept the cockpit's tapered enemy-bolt colours (`e`), added the gunner's blue beam (`g`).
2. Bolt render loop: kept the cockpit's `(!gl || P.missile)` mesh rule (enemy bolts are beam-only), added the gunner beam kind `"g"` (len 4.2).

Carried silently from the cockpit file (not in the v9.3 source)
- `var SKYROLL` removed (reduced first-person camera roll); combo bar/chain text and score HUD removed; hull segments hidden in first person.
- Missile warning on left canopy; limited horizontal guidance for ground rockets.

Kept from v9.3
- Gunner, crew upgrades, first-person default, easier chapters, `#hangar .dock` safe-area padding (the cockpit file lacked this one-line CSS fix; it looked like an older base, so it was kept).

Verified: all 3 script blocks pass node --check; t_smoke, t_gun, t_cock pass with no page errors; screenshots show cockpit + HUD. t_fp_bot timed out in the sandbox (software GL). Not verified: phone WebView performance, full-chapter play.
Open to check: the gunner's turret is hidden in first person (gunInst2 skips it), so the gunner is only visible in chase view; gunner bolts leave from the ship centre.

# v9.4 changes (p14.py, already applied to code.html; do not re-run)
- Landscape: screen.orientation.lock on first touch (+ fullscreen on touch devices), portrait overlay "Turn your phone sideways" that auto-pauses a run. For the Kotlin/APK build also set the Activity to sensorLandscape.
- First person: player bolts and missiles spawn at wing guns (x 1.7-2.5 out, 0.34 below eye) and converge on the aim point at ~45 units. Chase view unchanged.
- AI gunner: mount under the nose; fires every 0.075 s (x0.85 per Fast hands level), 0.6 dmg, aim error +-0.11 rad yaw / +-0.09 rad pitch, bolt life 1.1 s, no lights. Tuning knobs are in updateGunner.
- HUD: gunnerTag(): SCANNING / TRACKING / FIRING / INTERCEPT + activity bar. Cockpit: right canopy opposite the missile warning. Chase: top-left under hull.
- Missile warning (cockpit): now covers ground rockets AND seekers, LOCK while charging (progress bar), INBOUND while flying, count, side arrows.
- Takeoff (first person): eye +0.65 easing out by 6.4 s, climb tilt x1.3.

# v9.5
- Gunner accuracy: aim error now +-0.03 rad yaw / +-0.025 rad pitch (was +-0.11 / +-0.09), plus 60% target lead. Knob: updateGunner, the two `Math.random() - 0.5` terms.
- Hull cracks: clipped to the canopy glass polygon and moved to glass positions (drawCockpit).
