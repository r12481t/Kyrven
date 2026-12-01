// Regression checks for the original faceted cloud field and sunset palette.
const fs=require('fs'), assert=require('assert');
const src=fs.readFileSync('code.html','utf8');
const start=src.indexOf('    placeCloud(c, rnd, init = false, cx = 0) {');
const end=src.indexOf('    resetClouds() {',start);
assert(start>=0 && end>start);
const Cloud=new Function(`return class { ${src.slice(start,end)} }`)();
let seed=77; const rnd=()=>((seed=(seed*1664525+1013904223)>>>0)/4294967296);
const cloud=new Cloud();
for(let idx=0;idx<54;idx++) {
 const c={idx};cloud.placeCloud(c,rnd,true,0);
 for(const k of ['x','y','z','sx','sy','sz','yaw','pitch','roll'])assert(Number.isFinite(c[k]));
 assert(c.z>=24 && c.z<=364 && c.sx>0 && c.sy>0 && c.sz>0);
 cloud.placeCloud(c,rnd,false,0);assert(c.z>=310 && c.z<=362);
}
assert(src.includes('function CL_M(seed)'));
assert(src.includes('ins.isCloud = true'));
assert(src.includes('this.clouds.push(cl)'));
assert(src.includes('top: "#34489c", mid: "#9a6aa8", low: "#ffb070"'));
assert(!src.includes('drawCloudBanks('));
console.log('Faceted clouds, placement and original sunset palette checks passed');
