// Headless integration smoke test; WebGL is deliberately unavailable here.
const fs=require('fs'), vm=require('vm'), assert=require('assert');
function load(file) {
  const els=new Map(), store=new Map();
  function el(id) {
    const classes=new Set(), style={setProperty(k,v){this[k]=v},removeProperty(k){delete this[k]},getPropertyValue(k){return this[k]||''}};
    const ctx=new Proxy({canvas:{width:1280,height:720},createLinearGradient:()=>({addColorStop(){}}),createRadialGradient:()=>({addColorStop(){}}),measureText:s=>({width:String(s||'').length*8}),getImageData:()=>({data:new Uint8ClampedArray(16)})},{get:(t,k)=>k in t?t[k]:()=>{},set:(t,k,v)=>(t[k]=v,true)});
    return {id,style,classList:{add(...v){v.forEach(x=>classes.add(x))},remove(...v){v.forEach(x=>classes.delete(x))},toggle(x,b){b===undefined?(classes.has(x)?classes.delete(x):classes.add(x)):(b?classes.add(x):classes.delete(x))},contains:x=>classes.has(x)},listeners:{},addEventListener(k,fn){(this.listeners[k]||= []).push(fn)},removeEventListener(){},click(){for(const f of this.listeners.click||[])f({preventDefault(){},stopPropagation(){}})},querySelector:()=>el('q'),querySelectorAll:()=>[],getAttribute:()=>'',setAttribute(){},removeAttribute(){},focus(){},blur(){},dataset:{},textContent:'',innerHTML:'',width:1280,height:720,getBoundingClientRect:()=>({left:0,top:0,width:1280,height:720}),getContext(type){return type==='2d'?ctx:null}};
  }
  const doc={hidden:false,fullscreenElement:null,documentElement:el('html'),body:el('body'),getElementById(id){if(!els.has(id))els.set(id,el(id));return els.get(id)},createElement:el,createElementNS:(ns,t)=>el(t),querySelector:()=>el('q'),querySelectorAll:()=>[],addEventListener(){}};
  const s={console:{log(){},warn(){},error(){}},Math,Date,JSON,Number,String,Boolean,Array,Object,Map,Set,Float32Array,Float64Array,Uint8Array,Uint16Array,Uint32Array,Int8Array,Int16Array,Int32Array,Uint8ClampedArray,Error,RegExp,Promise,setTimeout:()=>0,clearTimeout(){},setInterval:()=>0,clearInterval(){},requestAnimationFrame:()=>0,cancelAnimationFrame(){},performance:{now:()=>0},innerWidth:1280,innerHeight:720,devicePixelRatio:1,location:{href:'http://localhost/',search:'',hash:''},navigator:{userAgent:'node',maxTouchPoints:0},localStorage:{getItem:k=>store.get(k)||null,setItem:(k,v)=>store.set(k,String(v)),removeItem:k=>store.delete(k)},matchMedia:()=>({matches:false,addEventListener(){},addListener(){}}),getComputedStyle:()=>({paddingTop:'0px',paddingRight:'0px',paddingBottom:'0px',paddingLeft:'0px'}),Image:class{constructor(){this.complete=false}},document:doc,addEventListener(){},removeEventListener(){},screen:{orientation:{lock:()=>Promise.resolve()}}};
  s.window=s;s.globalThis=s;s.self=s;vm.createContext(s);
  for(const m of fs.readFileSync(file,'utf8').matchAll(/<script[^>]*>([\s\S]*?)<\/script>/g))vm.runInContext(m[1],s);
  return {s,els};
}
const {s}=load('dev.html'), g=s.__rw; assert(g);
g.sfx.play=()=>{};g.startRun('sector',false,0);g.bot=false;
assert.equal(g.clouds.length,54);assert.equal(g.meshes.clouds.length,6);
// Atmospheric flight populates real cloud instances and advances their world positions.
g.airfield=false;g.envT=35;g.step(1/60);const z0=g.clouds[5].z;g.stepScenery(1/30,28);assert(g.clouds[5].z<z0);
g.render();assert(g._rf.some(item=>item.isCloud), 'clouds enter the world renderer');
for(const view of ['first','chase']) {
 g.cfg.view=view;
 for(const t of [0,35,140,270,330]) {
  g.envT=t;
  for(let i=0;i<8;i++){g.step(1/60);g.render()}
  assert(Number.isFinite(g.player.x) && Number.isFinite(g.r.sceneFog.r));
 }
}
// Flak uses its own mesh in the 2D path and its own beam in WebGL; reflection changes it back.
g.bolts.length=0;g.flakShrapnel(1,0,9,1.5);assert.equal(g.bolts.length,7);
assert(g.bolts.every(b=>b.inst.mesh===g.meshes.flakBolt));
for(const gl of [false,true]) { g.r.gl=gl;g.pushBolts([],g.r);assert(g.r.beamList.every(b=>b.kind==='flak')); }
g.bolts[0].friendly=true;g.bolts[0].beam='pd';g.pushBolts([],g.r);assert.equal(g.r.beamList[0].kind,'pd');g.r.gl=null;
// No automatic filler in authored approach windows; normal filler resumes afterward.
g.ents.length=0;g.script=[];g.scriptI=0;g.mode='sector';g.chapter=0;g.state='play';g.airfield=false;g.stage='waves';g.cruWindows=[];g.waveEnd=400;g.pickT=0;g._emptySkyT=0;g.waveT=43;g.updateStage(1);assert.equal(g.ents.length,0);
g.waveT=57;g.updateStage(1);assert(g.ents.length>0);
const rel=load('index.html');assert.equal(rel.s.__rw,undefined);rel.els.get('play').click();assert(rel.els.get('tutHud').classList.contains('on'));rel.els.get('tutSkipAll').click();assert(!rel.els.get('tutHud').classList.contains('on'));
console.log('Dev render and release tutorial smoke checks passed (2D fallback)');
if (process.env.CAMPAIGN) {
  g.bot=true; g.botMode='pro'; g.botSk={r0:.1,r1:.05,ns:16,nx:0,ny:0}; g.cfg.inten=1;
  g.startRun('sector',false,0); g.stepScenery=()=>{};
  let spawned=0, originalSpawn=g.spawnEnemy;g.spawnEnemy=function(kind,...args){if(kind==='flak')spawned++;return originalSpawn.call(this,kind,...args)};
  let nan=0;
  for(let i=0;i<30*1100;i++) {
    if(g.state==='pick' && g.pickOpts?.length)g.choose(g.pickOpts[0]);
    if(g.state==='clear')g.nextChapter();
    if(g.state==='over')break;
    g.step(1/30);
    for(const e of g.ents)if(!Number.isFinite(e.x)||!Number.isFinite(e.y)||!Number.isFinite(e.z))nan++;
  }
  assert(g.won,`campaign did not clear: ${g.state}`);assert.equal(g.chapter,1);assert.equal(nan,0);assert.equal(spawned,2);
  console.log(`Two-chapter pro simulation passed: ${g.runT.toFixed(1)}s, ${g.hits} hits, 2 sentries, no NaNs`);
}
