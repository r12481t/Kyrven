// Exercise the actual notification methods without a browser.
const fs=require('fs'), assert=require('assert');
const src=fs.readFileSync('code.html','utf8');
const start=src.indexOf('    toast(B, A = 1.6, priority = 0) {'), end=src.indexOf('    shake(B) {',start);
assert(start>=0 && end>start);
const HUD=new Function('u','gB',`return class { ${src.slice(start,end)} }`)((x,a,b)=>Math.max(a,Math.min(b,x)),'sans-serif');
const h=new HUD(); h.r={w:320,h:568};h.safe={t:10};let announced=[];h.announce=x=>announced.push(x);
h.toast('Ordinary message',2);assert.equal(h.toastText,'Ordinary message');
h.toast('FLAK INBOUND · DODGE',1.5,1);assert.equal(h.toastPriority,1);assert.deepEqual(announced,['FLAK INBOUND · DODGE']);
h.toast('An ordinary message',2);assert.equal(h.toastText,'FLAK INBOUND · DODGE','tip cannot hide a warning');
h.toastT=0;h.toast('Hold F or right-click, then release to fire',2);assert.equal(h.toastPriority,0);
let ops=[]; const ctx={save(){},restore(){},measureText(s){return {width:s.length*8}},fillRect(...a){ops.push(['rect',...a])},fillText(...a){ops.push(['text',...a])}};
h.drawToast(ctx,0.8);let rect=ops.find(x=>x[0]==='rect'),texts=ops.filter(x=>x[0]==='text');
assert(texts.length>=2,'long instructions wrap'); assert(rect[1]>=0 && rect[1]+rect[3]<=h.r.w);assert(rect[2]>=h.safe.t);assert(texts.every(t=>t[3]>=rect[2]&&t[3]<=rect[2]+rect[4]));
assert(!src.includes('MISSILE / CLEAR'),'no redundant idle warning');
assert(src.includes('if (!this.touchUI && !fp)'),'cockpit does not repeat chase gauges');
console.log('HUD priority, wrapping, safe-area and view checks passed');
