from patch_lib import *
s = load()

# --- upgrades
s = rep(s, '''    { id: "rollrefund", cat: "Roll", name: "Roll echo", desc: "Smashing or deflecting mid-roll cuts the recharge by 0.35s per level." }
  ];''', '''    { id: "rollrefund", cat: "Roll", name: "Roll echo", desc: "Smashing or deflecting mid-roll cuts the recharge by 0.35s per level." },
    { id: "gunrate", cat: "Crew", name: "Fast hands", desc: "Your gunner fires 15% faster per level." },
    { id: "gundmg", cat: "Crew", name: "Hot rounds", desc: "Gunner bolts hit 40% harder per level." },
    { id: "gunsplit", cat: "Crew", name: "Twin barrels", desc: "Your gunner fires one extra barrel per level.", max: 2 },
    { id: "gundef", cat: "Crew", name: "Point defence", desc: "Your gunner shoots down incoming bolts. Each level reacts faster." }
  ];''')
s = rep(s, 'rollrefund: "Echo" };', 'rollrefund: "Echo", gunrate: "Hands", gundmg: "Rounds", gunsplit: "Barrels", gundef: "Defence" };')
s = rep(s, 'Defence: "#6ad7ff", Roll: "#b48cff" }', 'Defence: "#6ad7ff", Roll: "#b48cff", Crew: "#ff7ab0" }')
s = rep(s, 'ICONS = { rolldur:', '''ICONS = { gunrate: '<circle cx="12" cy="12" r="6"/><path d="M12 3v3M12 18v3M3 12h3M18 12h3"/><path d="M10 10l4 2-4 2"/>', gundmg: '<circle cx="12" cy="12" r="6"/><path d="M12 3v3M12 18v3M3 12h3M18 12h3"/><path d="M12 9l1 2.2 2.2.3-1.7 1.6.5 2.3-2-1.2-2 1.2.5-2.3-1.7-1.6 2.2-.3z"/>', gunsplit: '<path d="M12 20V8M12 20l-5-9M12 20l5-9"/><circle cx="12" cy="6" r="1.2"/><circle cx="6" cy="9" r="1.2"/><circle cx="18" cy="9" r="1.2"/>', gundef: '<path d="M12 3l8 3v6c0 5-4 8-8 9-4-1-8-4-8-9V6z"/><circle cx="12" cy="11" r="2.5"/>', rolldur:''')
s = rep(s, 'var order = ["rapid"', 'var order = ["rapid"', 0) if False else s
s = rep(s, '"pierce", "rollrefund", "chain", "deflect", "split"];', '"pierce", "rollrefund", "chain", "deflect", "split", "gunrate", "gundmg", "gundef", "gunsplit"];')

# --- first person default (one-time migration) + cfg key
s = rep(s, 'view: "chase", qual: "auto" };\n    try {', 'view: "chase", qual: "auto", fpd: 0 };\n    try {')
s = rep(s, '    return c.sens = Math.min(1.6, Math.max(0.6, c.sens)),', '    return c.fpd || (c.view = "first", c.fpd = 1), c.sens = Math.min(1.6, Math.max(0.6, c.sens)),')

# --- difficulty ease (chapters 1-2)
s = rep(s, 'this.dmE = this.dm * [0.8, 0.85, 0.9, 0.95, 1, 1][k]', 'this.dmE = this.dm * [0.72, 0.78, 0.9, 0.95, 1, 1][k]')

# --- beams
s = rep(s, '    s: { v0: 0.72, v1: 0.8,', '    g: { v0: 0, v1: 1, l: [{ c: "#6ad7ff", w: 0.7, a: 0.5, m: 1.6 }, { c: "#eaffff", w: 0.2, a: 1, m: 1.1 }] },\n    s: { v0: 0.72, v1: 0.8,')
s = rep(s, 'let kind = P.missile ? "m" : P.friendly ? "p" : "e"', 'let kind = P.missile ? "m" : P.friendly ? (P.src === "gunner" ? "g" : "p") : "e"')
s = rep(s, 'len = kind === "p" ? 5.5 :', 'len = kind === "p" ? 5.5 : kind === "g" ? 4.2 :')

# decoy tracers don't collide
s = rep(s, '      for (let f of this.bolts) if (f.friendly) {\n        let P = false;', '      for (let f of this.bolts) if (f.dec) continue; else if (f.friendly) {\n        let P = false;')

# --- hook
s = rep(s, 'this.updatePlayer(A), this.updateStage(A),', 'this.updatePlayer(A), this.updateGunner(A), this.updateStage(A),')
s = rep(s, 'this.chainN = 0, this.wing = null, this.mid = n', 'this.chainN = 0, this.wing = null, this.gun = null, this.mid = n')

# --- gunner
gun = '''    gunTarget(A) {
      let best = null, bd = 1e9;
      for (let e of this.ents) {
        if (!e.alive || e.kind === "rock" || e.kind === "ring" || e.kind === "crate" || e.z < 4 || e.z > 58) continue;
        if (e.shield && e.state === "hold" && !(e.shDown > 0)) continue;
        let d = hyp(e.x - A.x, e.y - A.y, e.z) - (e.kind === "seeker" || e.state === "dash" ? 8 : 0);
        d < bd && (bd = d, best = { p: [e.x, e.y, e.z], v: [e.vx || 0, e.vy || 0, e.vz || 0] });
      }
      for (let q of this.bossSpheres()) {
        if (q.part.kind === "armor" || !q.part.exposed && q.part.exposed !== undefined) continue;
        let c = q.s.c;
        if (c[2] < 4 || c[2] > 70) continue;
        let d = hyp(c[0] - A.x, c[1] - A.y, c[2]) - 14;
        d < bd && (bd = d, best = { p: [c[0], c[1], c[2]], v: [0, 0, 0] });
      }
      return best;
    }
    updateGunner(B) {
      let A = this.player;
      if (A.dead || this.state !== "play" || this.paused || this.airfield && this.launchT < 3.2) return;
      let g = this.gun || (this.gun = { cd: 0.6, scan: 0, tgt: null, yaw: 0, pit: 0, dcd: 0, flash: 0 });
      if (!this.cfg.gnr) this.cfg.gnr = 1, this.saveCfg(), this.toast("Your gunner fires on its own. Crew upgrades make it stronger.", 3.2);
      g.cd -= B, g.dcd -= B, g.scan -= B, g.flash = Math.max(0, g.flash - B);
      let mx = A.x, my = A.y + 0.4, mz = 1.5;
      if (g.scan <= 0 && (g.scan = 0.18, g.tgt = this.gunTarget(A)), g.tgt) {
        let t = g.tgt, dx = t.p[0] - mx, dy = t.p[1] - my, dz = Math.max(1, t.p[2] - mz);
        g.yaw += (Math.atan2(dx, dz) - g.yaw) * (1 - Math.exp(-14 * B)), g.pit += (Math.atan2(dy, Math.hypot(dx, dz)) - g.pit) * (1 - Math.exp(-14 * B));
      } else g.yaw += (0 - g.yaw) * (1 - Math.exp(-5 * B)), g.pit += (0 - g.pit) * (1 - Math.exp(-5 * B));
      let gd = this.up("gundef");
      if (gd && g.dcd <= 0) {
        let hit = null, ht = 9;
        for (let f of this.bolts) {
          if (f.friendly || f.dec || f.refl || f.vz >= -2 || f.z < 2.5 || f.z > 34) continue;
          let tt = f.z / -f.vz;
          tt < ht && Math.hypot(f.x - A.x, f.y - A.y) < 9 && (ht = tt, hit = f);
        }
        if (hit) {
          g.dcd = [1.5, 0.9, 0.5][gd - 1] ?? 0.5, hit.life = 0;
          let dx = hit.x - mx, dy = hit.y - my, dz = hit.z - mz, L = Math.hypot(dx, dy, dz) || 1;
          this.addBolt(true, [mx, my, mz], [dx / L * 120, dy / L * 120, dz / L * 120], 0, 0.06, 0, "gunner");
          let tb = this.bolts[this.bolts.length - 1];
          tb.dec = true, tb.life = L / 120, tb.inst.lights = [{ p: [0, 0, 0], r: 0.5, col: "#6ad7ff", a: 0.5 }], this.burst([hit.x, hit.y, hit.z], "#6ad7ff", 5, 4, 0.3), this.sfx.play("tink", 0.25, 1.6, 0.08), g.flash = 0.08;
        }
      }
      let iv = 0.55 * Math.pow(0.85, this.up("gunrate"));
      if (g.cd <= 0 && g.tgt) {
        g.cd = iv;
        let t = g.tgt, nb = 1 + this.up("gunsplit"), dm = 1 + 0.4 * this.up("gundmg");
        for (let k = 0; k < nb; k++) {
          let ox = nb === 1 ? 0 : (k - (nb - 1) / 2) * 0.9, px = mx + ox * Math.cos(A.spin || 0), py = my + ox * Math.sin(A.spin || 0), d0 = hyp(t.p[0] - px, t.p[1] - py, t.p[2] - mz), tl = Math.min(0.8, d0 / 80);
          let ax = t.p[0] + t.v[0] * tl + (Math.random() - 0.5) * 0.5, ay = t.p[1] + t.v[1] * tl + (Math.random() - 0.5) * 0.5, az = t.p[2] + t.v[2] * tl, dx = ax - px, dy = ay - py, dz = Math.max(1, az - mz), L = hyp(dx, dy, dz) || 1;
          this.addBolt(true, [px, py, mz], [dx / L * 80, dy / L * 80, dz / L * 80], dm, 0.13, 0, "gunner");
          this.bolts[this.bolts.length - 1].inst.lights = [{ p: [0, 0, 0], r: 0.5, col: "#6ad7ff", a: 0.5 }];
        }
        g.flash = 0.1, this.sfx.play("shoot", 0.1, 1.5 + Math.random() * 0.3, 0.12);
      }
    }
    gunInst2(B) {
      let g = this.gun, A = this.player;
      if (!g || A.dead || this.cfg.view === "first") return;
      let v = this.gunInst ?? (this.gunInst = V(this.meshes.missile));
      v.mesh = this.meshes.missile, v.x = A.x, v.y = A.y + 0.5, v.z = 0.2, v.sx = v.sy = 0.55, v.sz = 0.5, v.yaw = g.yaw, v.pitch = -g.pit, v.roll = -A.bank + A.spin, v.flash = g.flash > 0 ? 0.6 : 0, v.visible = true, v.lights = [], B.push(v);
    }
    updateWing(B) {'''
s = rep(s, '    updateWing(B) {', gun)
s = rep(s, 'this.playerInst(f), this.wing && this.wingInst2(f);', 'this.playerInst(f), this.gunInst2(f), this.wing && this.wingInst2(f);')
save(s)
print("p13 ok")
