# Kyrven cloud design and rendering brief

This is the current user-provided direction, distilled for implementation. It supersedes older requirements to preserve visibly faceted cloud meshes. It is **not a claim that the current implementation meets this brief**. Overall project state and latest verified tests: [`../../PROJECT_HANDOVER.md`](../../PROJECT_HANDOVER.md).

## Creative intent

Create a cinematic, realistic, immersive, vast living atmosphere. Clouds must not read as solid floating meshes/land, a regular row of cotton balls, obvious particle effects, or repetitive procedural noise. The user supplied reference imagery in conversation: aerial cumulus and cumulonimbus, large cloud banks, above-cloud and in-cloud views, sunlight and haze, aviation and flight-simulator scenes. The externally hosted inline image URLs may not be durable in a future session; ask the user to re-share the images if needed.

Use enormous **layered formations**, soft irregular silhouettes, dense centers and thin/translucent edges, varied height and thickness, plausible sunlit and shaded regions, and atmospheric depth. Composition is essential: large clusters, open gaps/negative space, and occasional isolated formations; avoid even distributions. The sky should feel vast, not a collection of repeating objects.

## Three visual layers

1. **Distant formations:** large horizon-reaching banks with subtle detail and atmospheric fading, to establish scale and depth.
2. **Main formations:** irregular voluminous cloud structures with broad tops, rounded forms and varied density; the main environment the ship flies around and through.
3. **Atmospheric detail:** restrained wisps, small fragments and light mist for depth and transitions, without overwhelming the screen or looking like obvious particle effects.

Cloud positions should remain geographically fixed once visible. Nearby or overhead clouds are allowed at startup. As the player travels, load new formations only far away; do not generate new ones suddenly near or over the player. They may later be approached and flown through. Fade and transition smoothly, without visible popping, including at rebases, high speed and from above/below/inside.

## Appearance and lighting

- Build asymmetrical formations with variable large shapes and smaller irregular edges, smooth density transitions and natural variation. Do not simply stack identical spheres or rely on uniform noise.
- Slightly warm white sunlit regions and blue-gray shadows; soft transitions, subtle internal depth and forward-scattering-inspired lighting. Avoid uniformly white or emissive clouds.
- Cloud light direction/color should match the scene's single directional sun. Approximate soft shadowing, height variation and atmospheric haze cheaply; optional subtle god rays only in selected scenes. Avoid a world-wide expensive volumetric-lighting calculation.
- Gradually reduce visibility and add haze on entry, diffuse light and show restrained wisps inside, then restore visibility smoothly on exit. Show the scale of formations when above. Subtle environment/cloud shadows and cockpit-glass/holographic information can connect flight and atmosphere, but do not overload the player or compromise flight readability.

## Implementation guidance and constraints

Godot 4.4.1 game and Android host both currently select **Compatibility (`gl_compatibility`)**, not Forward+ or the Mobile renderer. Confirm actual device capabilities before introducing renderer-specific features. Do not assume VDB or costly global raymarching is viable. A hybrid is recommended, not mandated: geometry or shader density for main silhouettes, low-cost distant image/LOD representations, selective near volumetric work, carefully limited atmospheric details and fog. Evaluate techniques on their visual and performance results rather than implementing all of them indiscriminately.

- Reuse varied cloud assets and seed-stable placements; low-frequency structure plus higher-frequency edge variation, not indiscriminate runtime generation.
- Distant formations should use cheaper representations; transition LOD smoothly without shape popping. Temporal reconstruction, if used, must avoid shimmer. Minimize transparent overdraw and screen coverage. Profile memory, texture resolution, shader operations and geometry.
- Eventually provide **High**, **Balanced**, and **Performance** levels with sensible differences in detail, texture resolution, layers, sampling and shadows. Automatic choice should respond to measured GPU performance, not just advertised device specifications. The current cloud lab has manual presets only; they are not an adaptive implementation.
- Proposed targets, **not measured results**: 60 FPS where hardware allows (16.67 ms frame time), 30 FPS fallback budget 33.33 ms, ideally 2–4 ms for cloud rendering, no visible pops, bounded memory/buffer use. Measure on real representative Android devices, including the user's Realme C71, at different altitudes and cloud coverage, moving at high speed and during sustained thermal load. Desktop/software CI cannot establish GPU timing or phone FPS.

## Production sequence

1. Establish several distinct silhouettes, composition, size and negative space before expensive rendering.
2. Develop density, color, sunlight, shade and depth; connect to the sky/atmosphere.
3. Introduce tested distant representations and smooth transitions; avoid filling the screen with overlapping transparent quads.
4. Test entry, inside and exit effects, cockpit readability, and continuity below/above/through clouds.
5. Measure CPU planning, geometry/rendering, GPU time, memory and thermal behavior on actual phones. Tune quality and verify transitions at fast travel and after origin rebases. Do not claim performance or completeness before measuring.

## Current state

Live `cloud_field.gd` still renders the old faceted assets and has not implemented this visual brief. `cloud_lab.tscn` is a separate experimental prototype, accessed by DEBUG `cloudlab`, with a sample 3D-density raymarch and a distant 2D bank. It supports three static views, a fixed fly-through and manual quality settings. Its inspected visuals remain too smooth and its distant image lacks depth; the test does not prove real-device performance, temporal quality, or full cloud/scene interactions. The lab is not the production cloud system and is not a substitute for the requirements above.
