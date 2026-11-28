from patch_lib import *
s = load()

# ---------- 1. landscape lock
s = rep(s, "</style>\n</head>", """#rot{position:fixed;inset:0;z-index:99;display:none;align-items:center;justify-content:center;flex-direction:column;gap:16px;background:var(--void);color:var(--bone);text-align:center;font:700 18px/1.3 var(--d);padding:24px}
#rot svg{width:72px;height:72px;stroke:var(--horizon);fill:none;stroke-width:2.4;stroke-linecap:round;stroke-linejoin:round;animation:rotp 2.4s ease-in-out infinite}
#rot small{font:600 14px/1.3 var(--b);opacity:.7}
@keyframes rotp{0%,25%{transform:rotate(0)}60%,100%{transform:rotate(-90deg)}}
@media (orientation:portrait){#rot{display:flex}}
</style>
</head>""")
s = rep(s, '<canvas id="c"></canvas>\n', '<canvas id="c"></canvas>\n<div id="rot"><svg viewBox="0 0 24 24"><rect x="7" y="2.5" width="10" height="19" rx="2"/><path d="M11 18.5h2"/></svg><div>Turn your phone sideways</div><small>Riftwake plays in landscape</small></div>\n')
s = rep(s, "  function EB() {\n", """  (function () {
    var mq = window.matchMedia("(orientation: portrait)"), tried = false;
    var lk = function () { try { var o = screen.orientation; o && o.lock && o.lock("landscape").catch(function () {}); } catch (e) {} };
    var onG = function () {
      lk();
      if (tried) return;
      tried = true;
      try { matchMedia("(pointer:coarse)").matches && !document.fullscreenElement && document.documentElement.requestFullscreen && document.documentElement.requestFullscreen().then(lk).catch(function () {}); } catch (e) {}
    };
    var chk = function () { mq.matches && L.state === "play" && !L.paused && L.setPaused(true); };
    lk(), document.addEventListener("pointerdown", onG, { once: true }), mq.addEventListener ? mq.addEventListener("change", chk) : mq.addListener(chk), window.addEventListener("resize", chk), chk();
  })();
  function EB() {
""")

# ---------- 2. shots from wing guns (first person)
s = rep(s, '''        let H = this.shipModels.get(v.id).muzzles;
        for (let t of H) {
          let bx = A.x + t[0] * Math.cos(A.spin), by = A.y + t[1] + t[0] * Math.sin(A.spin), pn = this.up("pierce");
          this.addBolt(true, [bx, by, 1.6], [0, 0, 78], 1, 0.13, 0, "player"), pn && (this.bolts[this.bolts.length - 1].pierceN = pn);
        }
        for (let k2 = 1; k2 <= this.up("spread"); k2++) for (let sg of [-1, 1]) this.addBolt(true, [A.x, A.y, 1.6], [sg * 5.5 * k2, 0, 77], 1, 0.13, 0, "player");''',
'''        let H = this.shipModels.get(v.id).muzzles, fpv = this.cfg.view === "first";
        for (let t of H) {
          let wx = fpv ? (t[0] < 0 ? -1 : 1) * u(Math.abs(t[0]) * 2.1, 1.7, 2.5) : t[0], bx = A.x + wx * Math.cos(A.spin), by = A.y + (fpv ? -0.34 : t[1]) + wx * Math.sin(A.spin), pn = this.up("pierce");
          this.addBolt(true, [bx, by, fpv ? 1.1 : 1.6], fpv ? [(A.x - bx) * 1.7, (A.y - by) * 1.7, 78] : [0, 0, 78], 1, 0.13, 0, "player"), pn && (this.bolts[this.bolts.length - 1].pierceN = pn);
        }
        for (let k2 = 1; k2 <= this.up("spread"); k2++) for (let sg of [-1, 1]) this.addBolt(true, fpv ? [A.x + sg * 1.9, A.y - 0.34, 1.1] : [A.x, A.y, 1.6], [sg * 5.5 * k2, 0, 77], 1, 0.13, 0, "player");''')
s = rep(s, 'this.addBolt(true, [B.x + f * 0.5, B.y, 1.5],', 'this.addBolt(true, this.cfg.view === "first" ? [B.x + (v % 2 ? -1 : 1) * 1.9, B.y - 0.34, 1.2] : [B.x + f * 0.5, B.y, 1.5],')

# ---------- 3. gunner: nose mount, rapid fire, bad aim
s = rep(s, 'let mx = A.x, my = A.y + 0.4, mz = 1.5;', 'let mx = A.x, my = A.y - 0.42, mz = 2.1;')
s = rep(s, 'this.gun || (this.gun = { cd: 0.6, scan: 0, tgt: null, yaw: 0, pit: 0, dcd: 0, flash: 0 })', 'this.gun || (this.gun = { cd: 0.6, scan: 0, tgt: null, yaw: 0, pit: 0, dcd: 0, flash: 0, act: 0, shotT: -9, defT: -9 })')
s = rep(s, 'g.flash = 0.08;', 'g.flash = 0.08, g.defT = this.time;')
a = s.index('      let iv = 0.55 * Math.pow(0.85, this.up("gunrate"));')
b = s.index('    gunInst2(B) {')
s = s[:a] + '''      g.act = Math.max(0, g.act - B * 2.5);
      let iv = 0.075 * Math.pow(0.85, this.up("gunrate"));
      if (g.cd <= 0 && g.tgt) {
        g.cd = iv, g.shotT = this.time, g.act = Math.min(1, g.act + 0.22);
        let t = g.tgt, nb = 1 + this.up("gunsplit"), dm = 0.6 * (1 + 0.4 * this.up("gundmg"));
        for (let k = 0; k < nb; k++) {
          let ox = nb === 1 ? 0 : (k - (nb - 1) / 2) * 0.6, px = mx + ox * Math.cos(A.spin || 0), py = my + ox * Math.sin(A.spin || 0), dx = t.p[0] - px, dy = t.p[1] - py, dz = Math.max(1, t.p[2] - mz);
          let yw = Math.atan2(dx, dz) + (Math.random() - 0.5) * 0.22, pt = Math.atan2(dy, Math.hypot(dx, dz)) + (Math.random() - 0.5) * 0.18, cp = Math.cos(pt);
          this.addBolt(true, [px, py, mz], [Math.sin(yw) * cp * 80, Math.sin(pt) * 80, Math.cos(yw) * cp * 80], dm, 0.13, 0, "gunner");
          let nbl = this.bolts[this.bolts.length - 1];
          nbl.life = 1.1, nbl.inst.lights = [];
        }
        g.flash = 0.06, this.sfx.play("shoot", 0.06, 1.9 + Math.random() * 0.4, 0.09);
      }
    }
    gunnerTag(A, x, y, fs, align) {
      let g = this.gun, T = this.time;
      if (!g || this.player.dead) return;
      let st = T - g.defT < 0.4 ? ["INTERCEPT", "#bff0ff"] : g.tgt && T - g.shotT < 0.3 ? ["FIRING", "#6ad7ff"] : g.tgt ? ["TRACKING", "#9fdcf0"] : ["SCANNING", "rgba(160,205,225,0.6)"], tw = fs * 9;
      A.save(), A.textAlign = align, A.textBaseline = "alphabetic";
      let x0 = align === "right" ? x - tw : x;
      A.fillStyle = st[1], A.font = `700 ${fs}px ${gB}`, A.fillText("◈ GUNNER", x, y), A.font = `800 ${fs * 1.1}px ${gB}`, A.fillText(st[0], x, y + fs * 1.3);
      for (let k = 0; k < 10; k++) A.fillStyle = (k + 0.5) / 10 <= g.act ? st[1] : "rgba(160,205,225,0.18)", A.fillRect(x0 + k * tw / 10, y + fs * 1.7, tw / 10 - Math.max(1, fs * 0.15), Math.max(2, fs * 0.28));
      A.restore();
    }
''' + s[b:]
s = rep(s, 'v.x = A.x, v.y = A.y + 0.5, v.z = 0.2, v.sx = v.sy = 0.55', 'v.x = A.x, v.y = A.y - 0.42, v.z = 1.5, v.sx = v.sy = 0.55')
s = rep(s, 'kind === "g" ? 4.2', 'kind === "g" ? 3')

# ---------- 4. HUD tag: chase view (top-left, under hull) and cockpit (right canopy)
s = rep(s, 'let cy = D + r + (this.touchUI ? 40 : 54) * P, cs = 27 * P, n = 0;', 'let gy = D + r + (this.touchUI ? 40 : 54) * P, gp = this.cfg.view !== "first" && this.gun && !this.homeLike, cy = gy + (gp ? 30 * P : 0), cs = 27 * P, n = 0;\n      gp && this.gunnerTag(A, D, gy + 8 * P, 10 * P, "left");')
old_thr = s[s.index("      // Ground rockets track the player"):s.index("      if(P.boosting){A.fillStyle='#ffc083'")]
new_thr = '''      // Missile warning: ground rockets and seekers, from acquisition until they pass.
      let mN=0,mProg=0,mHot=false,mBear=0;
      if(!P.dead)for(const e of this.ents){
        if(!e.alive)continue;
        if(e.kind==='rocket'){
          if(e.state==='tell'){mN++;mProg=Math.max(mProg,e.st/e.tellDur);mBear=e.x-P.x}
          else if(e.state==='fly'&&e.y<=P.y+1.4){mN++;mProg=1;mHot=true;mBear=e.x-P.x}
        }else if(e.kind==='seeker'){
          if(e.state==='tell'){mN++;mProg=Math.max(mProg,e.st/e.tellDur);mBear=(e.lx??e.x)-P.x}
          else if(e.state==='dash'&&e.z>-1){mN++;mProg=1;mHot=true;mBear=(e.lx??e.x)-P.x}
        }
      }
      const mx0=W*(.35-Math.max(0,H/W-.46)*.17),blink=Math.sin(t*(mHot?30:16))>0;
      A.font=`700 ${Math.max(8,H*.02)}px ${gB}`;
      if(mN){
        A.fillStyle=mHot?(blink?'#ff4a38':'#ffb0a0'):(blink?'#ff755e':'#ffc9a8');
        A.fillText((mBear<-.8?'◄ ':'')+(mHot?'▲ MISSILE INBOUND':'▲ MISSILE LOCK')+(mN>1?' ×'+mN:'')+(mBear>.8?' ►':''),mx0,H*.19);
        A.fillStyle='rgba(255,120,94,.25)';A.fillRect(mx0,H*.205,W*.12,Math.max(2,H*.006));
        A.fillStyle=mHot?'#ff4a38':'#ff9a7c';A.fillRect(mx0,H*.205,W*.12*mProg,Math.max(2,H*.006));
      }else{A.fillStyle='rgba(255,210,170,.60)';A.fillText('◇ MISSILE / CLEAR',mx0,H*.19)}
      // AI gunner status on the right canopy, mirroring the missile warning.
      this.gunnerTag(A,W*(.59+Math.max(0,H/W-.46)*.17),H*.19,Math.max(8,H*.02),'left');
'''
s = s.replace(old_thr, new_thr)

# ---------- 5. takeoff: higher eye point and a little more nose-up in first person
s = rep(s, 'C = fp ? A.y + 0.15 : A.y * 0.5 + 1.5;', 'C = fp ? A.y + 0.15 + (this.airfield ? 0.65 * (1 - sstep(3.4, 6.4, this.launchT)) : 0) : A.y * 0.5 + 1.5;')
s = rep(s, '(this.airfield ? sstep(3.0, 4.6, this.launchT) : 1) * 0.32', '(this.airfield ? sstep(3.0, 4.6, this.launchT) * (this.cfg.view === "first" ? 1.3 : 1) : 1) * 0.32')
save(s)
print("p14 ok")
