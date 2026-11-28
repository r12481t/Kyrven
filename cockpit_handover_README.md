# Riftwake cockpit handover

- `riftwake-cockpit.html` — edited single-file game. Open in a browser, choose Settings → View → First person, then start a chapter.
- `DECISIONS.md` — decisions, scope and known limitations from the conversation.

The game embeds the Lark 3D cockpit and Three.js; no external asset files are needed. The 3D cockpit is drawn with WebGL and composited over the game's canvas, with a cached 2D fallback. This departs from the original cached-2D-only performance requirement; test performance and compatibility in the target phone WebView. Full-chapter comfort and balance have not been verified.

Changes beyond the cockpit already in this build include limited player-tracking for ground rockets and a warning tied to their state; enemy energy projectiles have revised visuals with unchanged damage, velocity and collision. See the decision record for details.
