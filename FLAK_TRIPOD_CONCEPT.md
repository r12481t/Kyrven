# Enemy #2: Flak Tripod — Quarantine Sentry

## Visual direction
Based on the supplied reference: a shallow bone-colored radar dome over a dark slate frame, an exposed orange front drum, three splayed supports and cyan hover lights. An orange target ring and progress arc mark the locked burst position during the warning. The in-game mesh is an interpretation of the reference; visual readability still needs an in-browser playtest.

## Implemented behavior
- Two scripted appearances in Chapter 1, rather than an entry in the procedural spawn pools. The sentry approaches and holds at mid-range.
- It locks the player's position and warns for 1.5 seconds (1.8 on Chill), then launches a visible shell to the marked position. The shell bursts into seven separate non-homing fragments.
- Destroying the sentry during its warning triggers an early blast at the sentry, damaging nearby enemies within five units. Destroying it at other times does not trigger the chain.
- The shell can be intercepted or deflected before bursting. The fragments use the existing enemy-projectile collision and roll systems.

Timing, damage, visuals and encounter density remain subject to actual gameplay testing.
