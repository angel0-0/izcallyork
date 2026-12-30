// Lee las armas hechas en Blender (modelos_fuente/armas.py): por cada arma, trozos de un solo color
import * as THREE from '../lib/three.module.js';
const by = s => Uint8Array.from(atob(s), c => c.charCodeAt(0)).buffer; let ya;
export const armas = () => ya ||= fetch('modelos/armas.json').then(r => r.json()).then(S => Object.fromEntries(Object.entries(S).map(([n, L]) => [n, L.map(([c, p, q, t]) => { const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.BufferAttribute(Float32Array.from(new Int16Array(by(p)), v => v / 20000), 3)); g.setAttribute('normal', new THREE.BufferAttribute(Float32Array.from(new Int8Array(by(q)), v => v / 127), 3)); g.setAttribute('tz', new THREE.BufferAttribute(Float32Array.from(new Int8Array(by(t))), 1)); return [g, c]; })])));
