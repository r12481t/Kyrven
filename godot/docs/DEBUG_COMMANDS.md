# Prototype debug commands

Tap **DEBUG** during flight, enter a command and tap **RUN COMMAND**. Changes are local to the current test flight, not campaign rules:

- `help` — display commands.
- `speed 300` — set full-throttle speed in metres per second; accepted range 50–600. Default remains 135. Higher speeds can expose terrain streaming or collision limitations.
- `acceleration 40` — set full-throttle forward thrust acceleration in m/s²; accepted range 2–100, default 24. Gravity and drag affect actual acceleration.
- `throttle 40` — set throttle to a percentage from 0 to 100.
- `stop` — immediately zero velocity and throttle (a debug shortcut, not flight physics).
- `reset` — restart the flight, restoring the default speed.

The panel blocks touch flight controls while open but does not pause the flight or disable gravity/collisions; close it to fly. These are development tools, not intended gameplay or a production security boundary.
