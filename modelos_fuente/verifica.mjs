// Lee de vuelta los GLB con GLTFLoader de three.js y comprueba las convenciones.
// uso: node modelos_fuente/verifica.mjs archivo.glb [...]
import fs from 'fs';
import path from 'path';
globalThis.self ??= globalThis;
const THREE = await import('three');
const { GLTFLoader } = await import('three/examples/jsm/loaders/GLTFLoader.js');
const PERMITIDOS = ['pintura', 'vidrio', 'negro', 'cromo', 'llanta', 'rin', 'faro', 'calavera', 'direccional', 'interior', 'placa'];
export async function lee(f) {
  const b = fs.readFileSync(f), ab = b.buffer.slice(b.byteOffset, b.byteOffset + b.byteLength);
  const g = await new Promise((ok, no) => new GLTFLoader().parse(ab, '', ok, no));
  g.scene.updateMatrixWorld(true);
  const r = { archivo: path.basename(f), kb: Math.round(b.length / 1024), nodos: {}, materiales: {}, fallas: [], tris: 0 };
  const caja = new THREE.Box3(), v = [0, 1, 2].map(() => new THREE.Vector3()), n = [0, 1, 2].map(() => new THREE.Vector3()), fn = new THREE.Vector3(), e1 = new THREE.Vector3(), e2 = new THREE.Vector3(), nm = new THREE.Matrix3();
  const vistas = new Map(); let invertidas = 0, degeneradas = 0, dup = 0, sinNormal = 0, nan = 0;
  const conNombre = (o) => { while (o && !/^(carroceria|rueda_(d|t|dd|di|td|ti)|volante|manubrio)$/.test(o.name)) o = o.parent; return o ? o.name : '?'; };
  g.scene.traverse((o) => {
    if (/^(carroceria|rueda_(d|t|dd|di|td|ti)|volante|manubrio)$/.test(o.name)) { const p = new THREE.Vector3().setFromMatrixPosition(o.matrixWorld); r.nodos[o.name] = { pos: p.toArray().map((x) => +x.toFixed(3)), rot: o.rotation.toArray().slice(0, 3).map((x) => +x.toFixed(3)), padre: o.parent.name || 'raíz', tris: 0 }; }
    if (!o.isMesh) return;
    const G = o.geometry, P = G.attributes.position, N = G.attributes.normal, I = G.index, c = I ? I.count : P.count, mt = o.material.name, dueno = conNombre(o);
    nm.getNormalMatrix(o.matrixWorld);
    if (!N) sinNormal++;
    r.materiales[mt] = (r.materiales[mt] || 0) + c / 3; r.tris += c / 3; if (r.nodos[dueno]) r.nodos[dueno].tris += c / 3;
    for (let i = 0; i < c; i += 3) {
      const id = [0, 1, 2].map((k) => (I ? I.getX(i + k) : i + k));
      id.forEach((q, k) => { v[k].fromBufferAttribute(P, q).applyMatrix4(o.matrixWorld); if (N) n[k].fromBufferAttribute(N, q).applyMatrix3(nm).normalize(); caja.expandByPoint(v[k]); if (!isFinite(v[k].x + v[k].y + v[k].z)) nan++; });
      fn.crossVectors(e1.subVectors(v[1], v[0]), e2.subVectors(v[2], v[0])); const A = fn.length(); if (A < 1e-9) { degeneradas++; continue; } fn.divideScalar(A);
      if (N && n[0].dot(fn) + n[1].dot(fn) + n[2].dot(fn) < 0) invertidas++;
      const k = v.map((q) => q.toArray().map((x) => Math.round(x * 5000)).join()).sort().join('|'); if (vistas.has(k)) dup++; vistas.set(k, 1);
    }
  });
  // medio ancho por debajo de los espejos (42 % de la altura): sirve para colisiones
  let mx = 0; const corte = caja.min.y + 0.42 * (caja.max.y - caja.min.y), q3 = new THREE.Vector3();
  g.scene.traverse((o) => { if (!o.isMesh) return; const P = o.geometry.attributes.position; for (let i = 0; i < P.count; i++) { q3.fromBufferAttribute(P, i).applyMatrix4(o.matrixWorld); if (q3.y < corte) mx = Math.max(mx, Math.abs(q3.x)); } });
  const s = caja.getSize(new THREE.Vector3()); r.min = caja.min.toArray().map((x) => +x.toFixed(3)); r.max = caja.max.toArray().map((x) => +x.toFixed(3));
  r.medidas = { largo: +s.z.toFixed(3), ancho: +s.x.toFixed(3), alto: +s.y.toFixed(3) }; r.anchoBajo = +(2 * mx).toFixed(3);
  r.calidad = { invertidas, degeneradas, dup, sinNormal, nan };
  const F = r.fallas, W = r.nodos, moto = !!W.rueda_d;
  for (const q of moto ? ['carroceria', 'rueda_d', 'rueda_t', 'manubrio'] : ['carroceria', 'rueda_di', 'rueda_dd', 'rueda_ti', 'rueda_td']) if (!W[q]) F.push('falta nodo ' + q);
  if (!F.length) {
    const d = moto ? ['rueda_d'] : ['rueda_di', 'rueda_dd'], t = moto ? ['rueda_t'] : ['rueda_ti', 'rueda_td'];
    if (d.some((q) => W[q].pos[2] >= 0) || t.some((q) => W[q].pos[2] <= 0)) F.push('ejes al revés (el frente debe ser -Z)');
    if (Math.abs(W[d[0]].pos[2] + W[t[0]].pos[2]) > 0.002) F.push('el origen no está al centro entre ejes');
    if (!moto && (W.rueda_dd.pos[0] <= 0 || W.rueda_di.pos[0] >= 0)) F.push('lados invertidos');
    // la malla de cada rueda debe estar centrada en su nodo
    for (const q of [...d, ...t]) { const o = g.scene.getObjectByName(q), bx = new THREE.Box3().setFromObject(o), c = bx.getCenter(new THREE.Vector3()); if (Math.hypot(c.y - W[q].pos[1], c.z - W[q].pos[2]) > 0.006) F.push(q + ' descentrada ' + c.toArray().map((x) => x.toFixed(3))); if (Math.abs(bx.min.y) > 0.012) F.push(q + ' no toca el suelo: ' + bx.min.y.toFixed(3)); if (Math.abs(W[q].rot[0]) + Math.abs(W[q].rot[1]) + Math.abs(W[q].rot[2]) > 1e-3) F.push(q + ' trae rotación'); }
  }
  if (r.min[1] < -0.012) F.push('algo queda bajo el suelo');
  if (invertidas) F.push(invertidas + ' caras con normal opuesta'); if (degeneradas > 4) F.push(degeneradas + ' degeneradas'); if (dup) F.push(dup + ' caras duplicadas'); if (sinNormal) F.push('sin normales'); if (nan) F.push('NaN');
  if (r.tris > 9000 || r.tris < 2500) F.push('triángulos fuera de rango: ' + r.tris);
  r.extraMat = Object.keys(r.materiales).filter((m) => !PERMITIDOS.includes(m));
  if (g.parser.json.images || g.parser.json.textures) F.push('trae texturas');
  r.dobleCara = (g.parser.json.materials || []).filter((m) => m.doubleSided).map((m) => m.name);
  return r;
}
if (process.argv[1] && path.resolve(process.argv[1]) === path.resolve(new URL(import.meta.url).pathname.slice(1))) {
  for (const f of process.argv.slice(2)) { const r = await lee(f); console.log(JSON.stringify(r, null, process.env.CORTO ? 0 : 1)); }
}
