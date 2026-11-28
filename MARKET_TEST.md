# Kyrven (Riftwake) — Commercial Market Readiness & Simulated Playtest Report

**Build Evaluated:** `dev.html` (`2,507,430` bytes) / Release `index.html` (`2,507,143` bytes) from `code.html` (`1,042,838` bytes) + `audio.json` (`47` embedded PCM WAV cues)  
**Test Environment:** Headless Node.js `v22.22.3` VM simulation at `dt = 1/30s`, `1280×720` viewport contract (`stepScenery` cosmetic backdrop skipped in multi-run batch timing; WebGL 3D cockpit uses verified 2D fallback in headless Node)

---

## 1. Executive Verdict

**Launch Readiness:** **Vertical-Slice / Soft-Launch Ready for Web Desktop (`itch.io` / HTML5 portals); Conditional Hold on Mobile Storefronts pending live WebView GPU profiling.**

Kyrven delivers a remarkably complete, zero-dependency **`2.39 MiB` single-file HTML5 arcade rail-shooter** combining *Star Fox*-style corridor dogfighting, a procedural **Three.js Lark 3D first-person cockpit**, **19 roguelite upgrade modules** across 5 build archetypes, **6 handcrafted chapters** with distinct mid-bosses and multi-phase bosses, and tactile combat physics (swept composite wingtip hitboxes, barrel-roll deflections, staggered homing rocket salvos, dodged-rocket friendly fire, and gravity-driven crash-and-fall wrecks).

Across **34 simulated full-chapter and campaign runs** spanning **Rookie (`Chill`)**, **Average (`Standard`)**, **Pro (`Standard` + `Keen`)**, and a **full 6-chapter sequential Campaign**, the core gameplay loop clears cleanly with compelling difficulty separation:
- **Pro Sequential Campaign:** `100%` clear (`won: true`) in **`38.3 min`** (`2,297.4s`), **`5,900,800` score**, **`7` total hits**, **`4,284` coins earned**.
- **Average Standalone (`Standard`):** **`12/12` (`100%`)** chapter clears using realistic ship progression, taking **`6–27` hits/chapter** with tense near-death hull margins in Chapter 3 (`59–60 / 108` hull) and Chapter 6 (`49 / 155` hull).
- **Rookie Standalone (`Chill`):** **`5/12` (`41.7%`)** chapter clears — passing Ch 1 (`50%`) and Ch 5–6 (`100%` in heavy `Kite`), while stalling in Ch 2–4 (`0/6`) due to `contact:rocket` attrition on low-hull ships (`Lark` / `Wren`).

---

## 2. Simulated Multi-Tier Playtesting Telemetry

### 2.1 Bot Profiles & Methodology
All runs execute the production `dev.html` physics, AI, wave scripting, salvo cooldown, and collision loop (`dt = 1/30s`):
- **Rookie (`Chill`):** `botMode: "human"`, reaction window `0.65–1.10s`, `4` trajectory samples, aim noise `(±2.6, ±1.7)`, `0–2` roll dodges/run. Ships: `Lark` (Ch 1–2), `Wren` (Ch 3–4), `Kite` (Ch 5–6).
- **Average (`Standard`):** `botMode: "human"`, reaction window `0.35–0.57s`, `8` trajectory samples, aim noise `(±1.0, ±0.75)`. Ships: `Lark` (Ch 1–2), `Wren` (Ch 3), `Kite` (Ch 4), `Sparrow` (Ch 5), `Kestrel` (Ch 6).
- **Pro (`Standard` & `Keen`):** `botMode: "pro"`, reaction `0.10–0.15s`, `16` trajectory samples, zero aim noise. Same chapter-matched ship roster (`Lark -> Kestrel`).
- **Pro Campaign (`Standard`):** Sequential `L.startRun('sector', false, 0)` starting at `0` coins in `Lark`, auto-drafting mid-run modules across all 6 chapters (`nextChapter()`).

### 2.2 Per-Chapter Quantitative Telemetry (Chapters 1–6)

#### Tier 1 — Rookie (`Chill`, 2 runs per chapter)
| Ch | Chapter & Boss | Ship (`maxHull`) | Clears | Avg Time | Avg Score | Avg Hits | Par Hits / Score | Rockets / Rocket KOs | Mid-Air / Rock Crashes | Primary Death / Damage Driver |
|---:|---|---|---:|---:|---:|---:|---|---|---:|---|
| 1 | Takeoff (`Halyard`) | `Lark` (`110`) | **1/2** | `343.2s` | `429,190` | `28.0` | `7` / `190k` | `62.5` / `2.5` | `95.5` / `13.0` | `contact:rocket` (`47/56` hits) |
| 2 | Wreck Orbit (`Cormorant`) | `Lark` (`130`) | **0/2** | `58.3s` | `65,760` | `8.5` | `10` / `230k` | `16.5` / `0.0` | `6.5` / `9.0` | `contact:rocket` (`15/17` hits) |
| 3 | Ember Reach (`Bulwark`) | `Wren` (`108`) | **0/2** | `58.2s` | `105,245` | `8.5` | `12` / `300k` | `15.0` / `0.0` | `2.0` / `12.5` | `contact:rocket` (`15/17` hits) |
| 4 | Hollow Gate (`Maelstrom`) | `Wren` (`108`) | **0/2** | `216.3s` | `452,140` | `19.0` | `10` / `310k` | `58.0` / `1.0` | `49.0` / `8.0` | `contact:rocket` (`38/38` hits) |
| 5 | Lantern Deep (`Lantern`) | `Kite` (`185`) | **2/2** | `414.1s` | `624,110` | `37.5` | `9` / `380k` | `88.5` / `2.0` | `79.5` / `7.0` | `contact:rocket` (`61/75` hits) |
| 6 | Dredge Fields (`Dredger`) | `Kite` (`185`) | **2/2** | `412.2s` | `798,105` | `50.5` | `10` / `470k` | `99.5` / `2.0` | `64.0` / `54.0` | `contact:rocket` (`84/101` hits) |

#### Tier 2 — Average (`Standard`, 2 runs per chapter)
| Ch | Ship (`maxHull`) | Clears | Avg Time | Avg Score | Avg Hits | Min Hull End | Rockets / Rocket KOs | Mid-Air / Rock Crashes | Roll Dodges / Near Misses |
|---:|---|---:|---:|---:|---:|---:|---:|---:|---:|
| 1 | `Lark` (`110`) | **2/2** | `395.7s` | `630,605` | `9.0` | `110` | `67.5` / `6.0` | `86.5` / `32.0` | `1.5` / `34.0` |
| 2 | `Lark` (`130`) | **2/2** | `400.1s` | `521,125` | `24.0` | `74` | `88.5` / `2.0` | `62.5` / `34.0` | `2.5` / `40.0` |
| 3 | `Wren` (`108`) | **2/2** | `388.7s` | `808,770` | `16.0` | `59` | `93.0` / `1.5` | `40.0` / `52.0` | `0.5` / `45.5` |
| 4 | `Kite` (`205`) | **2/2** | `385.2s` | `811,420` | `19.5` | `176` | `99.5` / `5.5` | `78.5` / `30.0` | `1.0` / `59.0` |
| 5 | `Sparrow` (`116`) | **2/2** | `401.2s` | `892,230` | `13.0` | `116` | `92.0` / `3.0` | `50.5` / `4.5` | `2.5` / `44.0` |
| 6 | `Kestrel` (`155`) | **2/2** | `396.0s` | `1,068,883` | `25.5` | `49` | `98.5` / `1.5` | `49.5` / `71.0` | `3.0` / `44.5` |

#### Tier 3 — Pro Standalone (`Standard` Ch 1–6 + `Keen` Ch 5–6)
| Ch | Diff | Ship | Cleared | Time | Score | Hits | Rockets / Rocket KOs | Mid-Air / Rock Crashes | Roll Dodges / Near Misses | Damage Breakdown |
|---:|---|---|---:|---:|---:|---:|---:|---:|---:|---|
| 1 | Standard | `Lark` | Yes | `400.3s` | `644,650` | `1` | `71` / `6` | `68` / `30` | `2` / `22` | `contact:rocket: 1` |
| 2 | Standard | `Lark` | Yes | `410.4s` | `641,020` | `3` | `78` / `4` | `47` / `58` | `13` / `14` | `contact:rock: 3` |
| 3 | Standard | `Wren` | Yes | `389.0s` | `1,068,500` | `3` | `96` / `2` | `32` / `65` | `7` / `20` | `contact:rock: 1`, `contact:mine: 2` |
| 4 | Standard | `Kite` | Yes | `381.7s` | `948,740` | `0` | `88` / `9` | `60` / `10` | `4` / `27` | Clean (`0` hits) |
| 5 | Standard | `Sparrow` | Yes | `396.4s` | `966,850` | `0` | `115` / `3` | `25` / `6` | `1` / `34` | Clean (`0` hits) |
| 6 | Standard | `Kestrel` | Yes | `386.7s` | `1,216,310` | `1` | `100` / `1` | `40` / `92` | `6` / `29` | `contact:rock: 1` |
| 5 | **Keen** | `Sparrow` | Yes | `395.7s` | `1,069,940` | `0` | `101` / `3` | `26` / `4` | `2` / `21` | Clean (`0` hits) |
| 6 | **Keen** | `Kestrel` | Yes | `392.4s` | `1,067,255` | `5` | `93` / `2` | `44` / `51` | `5` / `28` | `contact:rocket: 4`, `contact:rock: 1` |

#### Tier 4 — Pro Sequential Campaign (`Standard`, `Lark` Starter, 0 Initial Coins)
| Ch | Chapter | Duration | Chapter Score | Cumulative Score | Hits | End Hull (`130` max) | Cumulative Coins | Gunner Lv | Drafted Modules (`ups`) |
|---:|---|---:|---:|---:|---:|---:|---:|---:|---|
| 1 | Takeoff | `394.2s` | `746,230` | `746,230` | `0` | `130` | `566` | `3` | `gundef:1, gunrate:1, hull:1` |
| 2 | Wreck Orbit | `389.6s` | `748,620` | `1,494,850` | `3` | `130` | `1,133` | `4` | `+rolldur:1, rapid:1, gundmg:1` |
| 3 | Ember Reach | `386.8s` | `1,097,320` | `2,592,170` | `1` | `130` | `1,918` | `4` | `+rolldur:3, rollbank:1` |
| 4 | Hollow Gate | `373.7s` | `1,041,130` | `3,633,300` | `1` | `130` | `2,668` | `5` | `+gundef:2, gunrate:2, gundmg:2` |
| 5 | Lantern Deep | `377.0s` | `1,072,710` | `4,706,010` | `0` | `130` | `3,438` | `5` | `+gundef:3, rollcd:2` |
| 6 | Dredge Fields | `376.1s` | `1,194,790` | `5,900,800` | `2` | `130` | `4,284` | `5` | `+rollcd:3, rollrefund:1` |
| **Total** | **Campaign Victory** | **`2,297.4s`** | — | **`5,900,800`** | **`7`** | `130` | **`4,284`** | **`5`** | `569` rockets, `9` Rocket KOs, `12` Roll Dodges, `62` Near-Misses |

---

## 3. Verification & Regression Suite Summary

All automated checks executed against freshly built `dev.html` and `index.html`:
- **Release Stripping (`index.html`):** Verified `window.__rw === undefined`, `#sDbg` markup stripped, `segBind("sDbg")` stripped.
- **Takeoff Lock (`t_lift` parity):** `airfield = true`, `liftLock() = true` during `0.0s–0.5s` takeoff roll, unlocks cleanly after `4.2s` liftoff threshold (`4.5s`), allowing barrel rolls post-liftoff.
- **6-Chapter Rock & Rocket Density (`t_rock` parity, 4 reps/ch):**
  - Ch1: `712` rockets / `5,693` rocks | Ch2: `769` / `10,856` | Ch3: `850` / `18,744` | Ch4: `832` / `6,104` | Ch5: `1,139` / `2,270` | Ch6: `973` / `17,231`
  - **Totals:** `5,275` rockets (`>= 667` threshold) and `60,898` rocks (`>= 1,670` threshold).
- **Composite Hitbox & Crash Mechanics:**
  - Swept `FB` segment-to-sphere catches outer wingtip rocket hits (`18` dmg), while barrel rolls deflect missiles cleanly (`0` dmg).
  - Dodged missiles intercept enemies ahead (`Rocket KO`, `+150` score), triggering gravity-driven tumbling `wrecks` (`vy` gravity `-19.5`).
  - Dynamic ship-vs-ship (`Mid-air crash`, `Collision`) and ship-vs-rock (`Rock crash`) events trigger cleanly without nuking tight formation spawns.
- **Audio & HUD Warnings:** `missilewarn` (`0.170s` double-chirp) and `warn` (`0.400s` dual-tone) verified in `audio.json` (`47` cues); `▲ MISSILE LOCK` / `▲ MISSILE INBOUND` directional HUD banners and chevrons verified in both chase (`drawHud`) and first-person cockpit (`drawCockpit`).
- **Simulation Memory Baseline:** `1,000` Ch 3 simulation ticks (`dt = 1/30s`) bounded at `19` active entities, `62` active bolts, `54` 3D clouds, `42` outer scenery instances (`35.36 -> 47.87 MB` V8 pre-GC heap across 1,000 frames).

---

## 4. Gameplay Balance Findings & Live Tuning Insights

1. **Rocket Tuning Validated Through Playtesting:** Initial pre-rebalance simulation exposed an extreme rocket wall where `average` died at `33.2s` in Ch 1 (`6/6` rocket hits) and `rookie` went `0/12`. Releasing rocket homing at `z < -5.2`, shrinking rocket radius to `0.42`, tightening wingtip spheres (`0.22`), lowering rocket damage to `18`, extending `tellDur` to `0.92s`, and enforcing `4.2–5.2s` salvo cooldowns swung `average` to **`12/12` clears** while keeping missiles lethal on `Keen` (`4` rocket hits on Ch 6 Pro).
2. **Par-Score Calibration Skew:** Across all Standard clears, both `Average` (`521k–1.07M`) and `Pro` (`641k–1.22M`) exceed `CHAPTERS[].par.score` (`190k–470k`) by **`2.2x–3.5x`**, making the score star trivial whenever a chapter is cleared, while `par.hits` (`7–12`) separates skill cleanly (`Average` `9–25.5` hits vs `Pro` `0–3` hits).
   - **Recommendation:** Raise `par.score` targets roughly `2.0x` (`~380k` Ch 1 up to `~900k` Ch 6) or trim passive crash-score payouts (`120`/`300`) so score stars reward aggressive combo play rather than mere survival.
3. **Chill Onboarding Bottleneck (`Ch 2–3`):** On `Chill`, `Rookie` passes Ch 1 (`50%`) and dominates Ch 5–6 (`100%`) once seated in heavy `Kite` (`185` hull), but dies at `~58s` in Ch 2 (`Lark`) and Ch 3 (`Wren`, `108` hull) exclusively from `contact:rocket`.
   - **Recommendation:** Apply a `0.75x` damage multiplier (or `-15%` rocket homing speed) specifically under `Chill` difficulty so casual players experience all 6 chapters smoothly without reducing `Standard`/`Keen` tension.
4. **Ship Unlock Economy Surplus:** Total Hangar unlock cost across all 4 purchasable ships (`Wren 200 + Kite 350 + Sparrow 500 + Kestrel 700`) is **`1,750` coins**, whereas a single 6-chapter campaign awards **`4,284` coins** (`2.45x` surplus).
   - **Recommendation:** Introduce cosmetic Hangar coin sinks (hull liveries, canopy tints, engine trail palettes) or endless-mode mutator unlocks to give repeat runs long-term progression value.

---

## 5. Commercial Market Positioning & Go-To-Market Assessment

### 5.1 Product Strengths & Competitive Edge
- **Distinctive Genre Hybrid:** Fuses nostalgic **3D rail-shooter spectacle** (*Star Fox 64*, *Panzer Dragoon*, *Ex-Zodiac*, *Sky Rogue*) with **mid-run roguelite deckbuilding** (19 build-defining modules across 5 weapon/roll/crew axes) and an **immersive 3D cockpit** toggleable live mid-flight.
- **Zero-Friction `2.39 MiB` Single-File Architecture:** Instant cold load with zero external CDN dependencies makes Kyrven exceptionally suited to **browser portals** (itch.io, Poki, CrazyGames, Discord Activities), **PWA offline play**, and lightweight **Tauri/Electron desktop** or **Capacitor mobile** wrappers.
- **Tight Session Cadence:** Individual chapters run **`~6.4–6.8 minutes`** (`381–414s`), with a complete 6-chapter campaign taking **`~38 minutes`** — an ideal loop for commuter mobile sessions, arcade score-chasing, and repeatable roguelite builds.

### 5.2 Target Channels & Monetization Options
| Channel | Fit | Recommended Model | Prerequisites Before Launch |
|---|---|---|---|
| **itch.io / Web Direct** | **High (Immediate)** | Free Demo (Ch 1–2) + `$4.99–$7.99` full single-file build | Real Chrome/Firefox/Safari WebGL + audio unlock QA |
| **Web Portals (CrazyGames / Poki)** | **High** | Ad-supported / Rev-share SDK integration | Add `Endless Mode` / daily score hook + Chill Ch 2–3 smoothing |
| **Steam / Desktop Wrapper** | **Medium-High** | `$7.99–$9.99` indie arcade release (Electron/Tauri) | Full gamepad/HOTAS mapping verification + Steam achievements + Hangar sinks |
| **iOS / Android WebView** | **Conditional** | `$2.99–$4.99` premium or IAP chapter unlock | **Mandatory live device `60 fps` & touch ergonomics audit** |

### 5.3 Mandatory Pre-Launch QA Gates (Not Verified in Headless Node)
Consistent with `HANDOVER.md` and `DECISIONS.md`, the following checks cannot be satisfied by headless simulation and remain required before public distribution:
1. **Mobile WebView Frame-Time Profiling:** Verify `<= 16.6 ms` (`60 fps`) frame pacing on mid-tier Android/iOS GPUs with Three.js `Lark 3D` WebGL compositing (`preserveDrawingBuffer`) + `PlanetGL` active simultaneously.
2. **Real-Device Touch & First-Person Comfort:** Play full `~6.5 min` chapters using virtual thumbstick and pointer drag at `844×390`, `1280×720`, and `1024×768` to confirm first-person roll damping, localized canopy crack visibility, and UI safe-zones under thumb placement.
3. **Browser WebGL Shader & Audio Autoplay Sweep:** Verify `Lark 3D` + `PlanetGL` + `CL_M` clouds + `Web Audio` PCM playback across Chromium, Firefox, and Safari desktop/mobile builds.
