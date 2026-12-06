# Prototype debug commands

Tap **DEBUG** during flight, enter a command and tap **RUN COMMAND**. Changes are local to the current test flight, not campaign rules:

- `help` — display commands.
- `speed 300` — set full-throttle speed in metres per second; accepted range 50–600. Default is 600 m/s at sea-level equilibrium, not a hard cap. Higher speeds can expose terrain streaming or collision limitations.
- `acceleration 40` — set full-throttle forward thrust acceleration in m/s²; accepted range 2–100, default 35. Gravity and drag affect actual acceleration.
- `throttle 40` — set throttle to a percentage from 0 to 100.
- `stop` — immediately zero velocity and throttle (a debug shortcut, not flight physics).
- `reset` — restart the flight, restoring default speed and acceleration, and switching hover assist off.

The panel blocks touch flight controls while open but does not pause the flight or disable gravity/collisions; close it to fly. These are development tools, not intended gameplay or a production security boundary.

The **HOVER** button is off by default. At low speed it commands limited ship-aligned lift to hold altitude; the lift stick commands ascent or descent. Hover assist fades out between 70 and 140 m/s and cannot guarantee hover when steeply tilted or at its thrust limits. Landing guidance takes priority.

This flight test uses provisional 1.5 g gravity (14.715 m/s²), not a final statement about Kyrven. At full throttle near sea level, initial forward thrust is 35 m/s² before drag; the 0–100 m/s time varies with altitude and orientation.

### Cloud performance comparison

In the mapped world, `clouds stats` reports overall FPS and cloud planning counts plus the last and peak CPU time spent in a planning update. These numbers are **not GPU timings**, do not include cloud fade work or rendering, and FPS includes the whole game. The peak resets when the scene is restarted.

To isolate drawing cost on a phone, compare the same location, camera direction and speed for a while with `clouds show` and `clouds hide`. Hidden clouds still run placement and streaming; this is an A/B test, not a quality setting. Turn them back on with `clouds show`. Thermal state and other world systems can affect either result. Use a GPU profiler on a real device for actual GPU timings.

`cloudlab` opens an isolated experimental cloud test with BELOW, ABOVE, INSIDE, and a repeatable FLY THROUGH path, three manual quality settings, and an FPS readout. The test is not the in-game cloud system; RETURN reloads the previous scene and **restarts the current flight**. The FPS readout is whole-scene FPS, not cloud-only GPU timing. The current raymarch is a visual experiment, not a proven mobile implementation.

The cloud-lab Performance/Balanced/High settings use 8/12/16 samples; High also computes a simple self-shadow sample. These are manual experiments, **not** automatic GPU-based quality selection. Compare the same view and path at each setting after the FPS settles; results include all lab rendering and can change with heat. The fixed fly-through path is a camera test, not the flight model.
