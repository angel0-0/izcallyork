// Lee los modelos hechos en Blender (modelos_fuente/armas.py, gorros.py…): por cada uno, trozos de un solo color
import * as THREE from '../lib/three.module.js';
const by = s => Uint8Array.from(atob(s), c => c.charCodeAt(0)).buffer, ya = {};
export const modelos = f => ya[f] ||= fetch(`modelos/${f}.json`).then(r => r.json()).then(S => Object.fromEntries(Object.entries(S).map(([n, L]) => [n, L.map(([c, p, q, t, i]) => { const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.BufferAttribute(Float32Array.from(new Int16Array(by(p)), v => v / 20000), 3)); g.setAttribute('normal', new THREE.BufferAttribute(Float32Array.from(new Int8Array(by(q)), v => v / 127), 3)); g.setAttribute('tz', new THREE.BufferAttribute(Float32Array.from(new Int8Array(by(t))), 1)); if (i) g.setIndex(new THREE.BufferAttribute(new Uint16Array(by(i)), 1)); return [g, c]; })])));
export const armas = () => modelos('armas');
