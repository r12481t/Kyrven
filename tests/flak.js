// Run the real sentry and projectile methods in a small deterministic harness.
const fs = require('fs'), assert = require('assert');
const s = fs.readFileSync('code.html','utf8');
const extract = (a,b) => {const start=s.indexOf(`    ${a}(`), end=s.indexOf(`    ${b}(`,start); assert(start>=0 && end>start); return s.slice(start,end);};
const methods = extract('updateEnts','flakShrapnel') + extract('flakShrapnel','updateBolts') + extract('updateBolts','bossSpheres');
const Game = new Function('u','hyp','T','MB',`return class { ${methods} }`)(
  (x,a,b)=>Math.max(a,Math.min(b,x)), Math.hypot, x=>x, -10);
function game() {
  const g=new Game(); Object.assign(g, {player:{x:1,y:0.5,surge:0},cfg:{inten:1},bot:false,ents:[],bolts:[],meshes:{flakBolt:{name:'orange fragment'}},sfx:{play(){}},liftLock:()=>false,toast(){},burst(){},shockwave(){},popup(){},nearMiss(){},saveCfg(){},
    addBolt(f,p,v,d,r,t,src){this.bolts.push({friendly:f,x:p[0],y:p[1],z:p[2],px:p[0],py:p[1],pz:p[2],vx:v[0],vy:v[1],vz:v[2],dmg:d,r,tell:t,src,life:7,inst:{roll:0}})},
    destroyEnt(e){if(!e.alive)return;e.alive=false;this.flakEarlyBlast(e)} }); return g;
}
function sentry() {return {kind:'flak',alive:true,state:'in',x:0,y:0,z:27,t:0,st:0,tellDur:1.5,inst:{flash:0}};}
let g=game(), e=sentry();
let impact; const realBurst = g.flakShrapnel; g.flakShrapnel = function(x,y,z,t) { impact=[x,y,z]; return realBurst.call(this,x,y,z,t); };
g.ents=[e]; g.updateEnts(0.1);
assert.equal(e.state,'tell'); assert.equal(e.flakX,1); assert.equal(e.flakY,0.5);
g.player.x=8; g.updateEnts(1.5); assert.equal(e.state,'leave'); assert.equal(g.bolts.length,1); assert(g.bolts[0].flakShell);
for(let i=0;i<9;i++)g.updateBolts(0.1);
assert.equal(g.bolts.length,7); assert(g.bolts.every(b=>b.src==='flak shrapnel' && !b.friendly && b.dmg===9 && b.inst.mesh===g.meshes.flakBolt));
assert(s.includes('P.src === "flak shrapnel" ? "flak" : "e"'), 'GPU beam uses the orange flak style');
assert(Math.abs(impact[0]-1)<1e-8 && Math.abs(impact[1]-0.5)<1e-8 && Math.abs(impact[2]-9)<1e-8);
// Deflection suppresses the shell's hostile burst.
g=game(); e=sentry(); g.ents=[e]; g.updateEnts(.1); g.updateEnts(1.5); g.bolts[0].friendly=true;
for(let i=0;i<9;i++)g.updateBolts(.1); assert(!g.bolts.some(b=>b.src==='flak shrapnel'));
// Early destruction chains only during the warning, and only to nearby enemies.
g=game(); e=sentry(); e.state='tell'; e.z=26;
const near={kind:'drone',alive:true,x:1,y:0,z:26,hp:4,inst:{}}, far={kind:'drone',alive:true,x:9,y:0,z:26,hp:4,inst:{}}, pickup={kind:'crate',alive:true,x:0,y:0,z:26,hp:1,inst:{}};
g.ents=[e,near,far,pickup]; g.destroyEnt(e); assert(!near.alive); assert(far.alive && pickup.alive); assert.equal(g.bolts.length,0); assert(e.flakDetonated);
g=game(); e=sentry(); const other={kind:'drone',alive:true,x:0,y:0,z:27,hp:4,inst:{}}; g.ents=[e,other]; g.destroyEnt(e); assert(other.alive);
assert.equal((s.match(/kt\.at\(\d+, \(\) => this\.spawnEnemy\("flak"/g)||[]).length,2);
console.log('Flak sentry state, projectile, deflection, and chain tests passed');
