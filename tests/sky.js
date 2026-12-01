// Verify the cloud compositor is bounded, deterministic and respects reduced motion.
const fs=require('fs'), assert=require('assert');
const src=fs.readFileSync('code.html','utf8');
const a=src.indexOf('    drawCloudBanks(A, env) {'), b=src.indexOf('    paintSky(A) {',a);
assert(a>=0 && b>a);
const Sky=new Function('u','rgbs',`return class { ${src.slice(a,b)} }`)(
  (n,min,max)=>Math.max(min,Math.min(max,n)), (rgb,alpha=1)=>`rgba(${rgb.join(',')},${alpha})`);
function context(){ const calls=[]; return {calls,save(){},restore(){},beginPath(){},closePath(){},fill(){calls.push('fill')},moveTo(...v){calls.push(v)},lineTo(...v){calls.push(v)},bezierCurveTo(...v){calls.push(v)},createLinearGradient(...v){calls.push(v); return {addColorStop(){}}}}; }
const g=new Sky();g.r={w:1280,h:720,cam:{x:0}};g.time=0;g.reducedMotion=()=>true;
let c=context();g.drawCloudBanks(c,{cl:0});assert.equal(c.calls.length,0);
c=context();g.drawCloudBanks(c,{cl:0.9});assert.equal(c.calls.filter(x=>x==='fill').length,9);
assert(c.calls.filter(Array.isArray).every(v=>v.every(Number.isFinite)));
let d=context();g.time=100;g.drawCloudBanks(d,{cl:0.9});assert.deepEqual(c.calls,d.calls,'reduced motion keeps clouds still');
g.reducedMotion=()=>false;d=context();g.drawCloudBanks(d,{cl:0.9});assert.notDeepEqual(c.calls,d.calls,'ambient parallax');
assert(!src.includes('CL_M('),'old faceted cloud geometry removed');
console.log('Sky compositor tests passed');
