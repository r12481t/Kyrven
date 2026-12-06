# Sky and clouds: prototype status

See [CLOUD_DESIGN_BRIEF.md](CLOUD_DESIGN_BRIEF.md) for the latest user direction and [PROJECT_HANDOVER.md](../../PROJECT_HANDOVER.md) for complete status. The user now requests **natural, cinematic clouds**, superseding the older requirement to retain visibly faceted cloud meshes. Do not replace the current system with the experimental lab until appearance, continuity and phone cost have been validated.

## Sky

The background is an analytic directional sky: elevation controls the gradient, with a soft sun disk and halo aligned to a directional light. The locally level world frame is not a planet-scale atmospheric simulation or a day/night cycle. The sky shader has no textures, animated noise or raymarching. Ambient light is a fixed color; visible sky still costs GPU work, and a sky radiance map may be generated when material changes. Rendering cost, banding, appearance and Android compatibility need device testing.

## Live clouds

`../scripts/cloud_field.gd` is active in the mapped world. It uses the original faceted GLB meshes and alpha-hash/dither fades, not natural volumetric clouds. Near clouds are allowed and visible at initial creation. Later additions are placed only at least 3.5 km away horizontally, up to a 9 km loading radius; records beyond 12 km fade and retire. Once present, clouds keep geographic positions while the player approaches. Three altitude bands are used. Only one runtime detail tier is populated: older descriptions of two actively rendered distant LOD tiers are obsolete. Broad batch bounds, alpha-hash transitions, polar behavior, near clipping and performance need review.

Aligned coarse-grid candidate scanning avoids recalculating the full candidate set every small cell movement; terrain heights are cached. Rebuild/fade, terrain generation, and large MultiMesh batches can still cost CPU/GPU time. No C71 benchmark establishes the cause of the reported lag or proves a frame-rate improvement. The standalone flight scene has its own static legacy clouds and needs a corresponding future update.

## Isolated cloud lab

`../cloud_lab.tscn` and `../shaders/cloud_lab_volume.gdshader` implement a research-only 3D density raymarch and distant 2D image bank, with below/above/inside and fixed fly-through views. Manual Performance/Balanced/High settings use 8/12/16 samples; High adds a simple shadow sample. There is no automatic measured-GPU adaptation, complete scene integration, full volumetric lighting, atmospheric cockpit interaction or proven mobile budget. The latest viewed results remained too smooth and the distant bank too flat. GPU overdraw, depth intersections, appearance at other angles, temporal stability and performance must be measured on an actual phone. DEBUG `cloudlab` opens this lab; RETURN restarts the prior flight scene.

`../tests/capture_cloud_lab.gd` and the `cloud-lab` CI job capture views and check controls, the fixed camera path, and one proxy-boundary image difference on software rendering. These do not demonstrate visual acceptance or the absence of popping under all conditions. `DEBUG_COMMANDS.md` documents the in-game cloud A/B commands and their measurement limitations.
