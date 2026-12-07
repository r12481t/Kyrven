// Run from repository root with three@0.160.1 available as a Node dependency.
// Re-execute the original CL_M generator with fewer facets per lobe. Random
// numbers, lobe positions, color bands and materials are unchanged.
import * as THREE from 'three';
import { GLTFExporter } from 'three/examples/jsm/exporters/GLTFExporter.js';
import fs from 'node:fs';
import vm from 'node:vm';
globalThis.FileReader = class { readAsArrayBuffer(blob) { blob.arrayBuffer().then(b => { this.result = b; this.onloadend?.(); }); } };
const source = fs.readFileSync('code.html', 'utf8');
const rng = source.slice(source.indexOf('  function zB(g) {'), source.indexOf('  function EA(', source.indexOf('  function zB(g) {')));
const original = source.slice(source.indexOf('  function CL_M(seed) {'), source.indexOf('  function $A(', source.indexOf('  function CL_M(seed) {')));
for (const [level, rings, radii, segs] of [
  ['mid', '[-0.55, 0.08, 0.68]', '[0.76, 1.0, 0.72]', 5],
  ['far', '[-0.55, 0.68]', '[0.76, 0.72]', 4],
]) {
  const simplified = original.replace('[-0.55, 0.08, 0.68], segs = 7, radAt = [0.76, 1.0, 0.72]', `${rings}, segs = ${segs}, radAt = ${radii}`);
  if (simplified === original) throw new Error('Cloud generator changed; review before exporting.');
  const context = {Math, u: (x,a,b) => Math.max(a, Math.min(b,x)), T: x => x, HA: x => x,
    j: (...parts) => { const result = {v: [], f: []}; for (const part of parts) { const o = result.v.length; result.v.push(...part.v); result.f.push(...part.f.map(f => ({...f, a:f.a+o, b:f.b+o, c:f.c+o}))); } return result; }};
  vm.createContext(context);
  vm.runInContext(rng + simplified + '\nthis.CL_M = CL_M;', context);
  for (const seed of [101,202,303,404,505,606]) {
    const mesh = context.CL_M(seed), positions = [], colors = [];
    for (const face of mesh.f) { const color = new THREE.Color(face.col); for (const i of [face.a, face.b, face.c]) { positions.push(...mesh.v[i]); colors.push(color.r,color.g,color.b); } }
    const geometry = new THREE.BufferGeometry();
    geometry.setAttribute('position', new THREE.Float32BufferAttribute(positions,3));
    geometry.setAttribute('color', new THREE.Float32BufferAttribute(colors,3));
    geometry.computeVertexNormals();
    const model = new THREE.Mesh(geometry, new THREE.MeshStandardMaterial({vertexColors:true, roughness:1, side:THREE.DoubleSide}));
    const bytes = await new GLTFExporter().parseAsync(model, {binary:true});
    fs.writeFileSync(`godot/assets/cloud-${seed}-${level}.glb`, Buffer.from(bytes));
    console.log(level, seed, mesh.f.length, 'triangles');
  }
}
