# Riftwake cockpit pack

Brief: https://claude.ai/artifact/GnfMRzME6XNeW1Qgvtf6ub

- cockpit_sandbox.html: open in a browser. Sliders for hull, boost, roll charges, bank, pitch, shake, boosting and rolling, plus three screen sizes. The two cockpit methods are inside `const Cockpit`; edit them there and reload.
- cockpit_methods.js: the same two methods as they exist in the game (`cockTex(W, H)` and `drawCockpit(A, B)`). Hand back either this file or the edited sandbox; only these two bodies should change.
- riftwake_game_dev.html: the whole game, playable, build of 28 Nov. In Settings set View to First person, then fly. Its debug handle is `window.__rw` in the browser console (for example `__rw.player.hull = 20` to test low hull).
- current_cockpit_screenshot.png: how the first version looks in the game.

Rules: keep names and signatures; static art drawn once and cached, only gauges and lamps per frame; positions as fractions of W and H; no external image files.
