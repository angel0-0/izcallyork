// Biblioteca compartida para los vehículos (Psychoscript / Baku).
// Ejes de trabajo (Blender): +Y = frente, +X = derecha, +Z = arriba. Metros.
// Al exportar a glTF: (x, y, z) -> (x, z, -y), o sea que el frente queda en -Z.
import bpy from 'bpy';
const D = bpy.data, C = bpy.context;

export const COLORES = {
  pintura: [0.85, 0.12, 0.10], pintura2: [0.95, 0.94, 0.88], vidrio: [0.35, 0.62, 0.72], negro: [0.03, 0.03, 0.035],
  cromo: [0.78, 0.80, 0.83], llanta: [0.07, 0.07, 0.08], rin: [0.62, 0.64, 0.68], faro: [1.0, 0.97, 0.80],
  calavera: [0.80, 0.03, 0.03], direccional: [1.0, 0.50, 0.05], interior: [0.36, 0.28, 0.22], placa: [0.95, 0.95, 0.92],
  letrero: [0.98, 0.80, 0.10], borrar: [1, 0, 1],
};
const aLineal = (c) => (c <= 0.04045 ? c / 12.92 : ((c + 0.055) / 1.055) ** 2.4);
export function mat(n) {
  let m = D.materials.get(n);
  if (!m) {
    m = D.materials.new(n); const c = (COLORES[n] || [1, 0, 1]).map(aLineal), al = n === 'vidrio' ? 0.45 : 1; m.diffuse_color = [...c, al];
    m.use_nodes = true; const b = Array.from(m.node_tree.nodes).find((x) => x.type === 'BSDF_PRINCIPLED');
    b.inputs.get('Base Color').default_value = [...c, 1]; b.inputs.get('Alpha').default_value = al;
    b.inputs.get('Roughness').default_value = { cromo: 0.2, pintura: 0.4, pintura2: 0.4, vidrio: 0.1, rin: 0.35, faro: 0.2, calavera: 0.3, direccional: 0.3 }[n] ?? 0.8;
    m.use_backface_culling = n !== 'vidrio';
    b.inputs.get('Metallic').default_value = n === 'cromo' ? 0.6 : 0;
  }
  return m;
}

// ---------- utilidades ----------
export const lerp = (a, b, t) => a + (b - a) * t;
export const clamp = (x, a, b) => Math.max(a, Math.min(b, x));
// Curva por puntos clave [[t,v],...] con interpolación cúbica monótona (no se pasa de los valores dados)
export function curva(k) {
  if (typeof k === 'number') return () => k;
  if (typeof k === 'function') return k;
  k = k.slice().sort((a, b) => a[0] - b[0]);
  const n = k.length, d = [], m = new Array(n).fill(0);
  for (let i = 0; i < n - 1; i++) d.push((k[i + 1][1] - k[i][1]) / (k[i + 1][0] - k[i][0]));
  m[0] = d[0]; m[n - 1] = d[n - 2];
  for (let i = 1; i < n - 1; i++) m[i] = d[i - 1] * d[i] <= 0 ? 0 : 2 * d[i - 1] * d[i] / (d[i - 1] + d[i]);
  return (t) => {
    if (t <= k[0][0]) return k[0][1];
    if (t >= k[n - 1][0]) return k[n - 1][1];
    let i = 0; while (t > k[i + 1][0]) i++;
    const h = k[i + 1][0] - k[i][0], s = (t - k[i][0]) / h, s2 = s * s, s3 = s2 * s;
    return (2 * s3 - 3 * s2 + 1) * k[i][1] + (s3 - 2 * s2 + s) * h * m[i] + (-2 * s3 + 3 * s2) * k[i + 1][1] + (s3 - s2) * h * m[i + 1];
  };
}
const sub = (a, b) => [a[0] - b[0], a[1] - b[1], a[2] - b[2]];
const add = (a, b) => [a[0] + b[0], a[1] + b[1], a[2] + b[2]];
const mul = (a, s) => [a[0] * s, a[1] * s, a[2] * s];
const cross = (a, b) => [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]];
const dot = (a, b) => a[0] * b[0] + a[1] * b[1] + a[2] * b[2];
const len = (a) => Math.hypot(a[0], a[1], a[2]);
const norm = (a) => { const l = len(a) || 1; return [a[0] / l, a[1] / l, a[2] / l]; };
export const vec = { sub, add, mul, cross, dot, len, norm };

// ---------- malla en memoria ----------
export class Malla {
  constructor() { this.v = []; this.f = []; this.m = []; }
  cara(idx, m) { this.f.push(idx); this.m.push(m); return this; }
  une(o) {
    const b = this.v.length;
    for (const p of o.v) this.v.push(p.slice());
    for (let i = 0; i < o.f.length; i++) { this.f.push(o.f[i].map((k) => k + b)); this.m.push(o.m[i]); }
    return this;
  }
  clon() { return new Malla().une(this); }
  pinta(m) { this.m = this.m.map(() => m); return this; }
  mapea(fn) { this.v = this.v.map(fn); return this; }
  mueve(x, y, z) { return this.mapea((p) => [p[0] + x, p[1] + y, p[2] + z]); }
  escala(x, y, z) { this.mapea((p) => [p[0] * x, p[1] * y, p[2] * z]); if (x * y * z < 0) this.voltea(); return this; }
  voltea() { this.f = this.f.map((f) => f.slice().reverse()); return this; }
  gira(eje, a) {
    const c = Math.cos(a), s = Math.sin(a);
    if (eje === 'x') return this.mapea(([x, y, z]) => [x, y * c - z * s, y * s + z * c]);
    if (eje === 'y') return this.mapea(([x, y, z]) => [x * c + z * s, y, -x * s + z * c]);
    return this.mapea(([x, y, z]) => [x * c - y * s, x * s + y * c, z]);
  }
  espejo() { const o = this.clon(); return o.escala(-1, 1, 1); }
  conEspejo() { return this.clon().une(this.espejo()); }
  normalCara(f) {
    let n = [0, 0, 0];
    for (let i = 0; i < f.length; i++) {
      const a = this.v[f[i]], b = this.v[f[(i + 1) % f.length]];
      n[0] += (a[1] - b[1]) * (a[2] + b[2]); n[1] += (a[2] - b[2]) * (a[0] + b[0]); n[2] += (a[0] - b[0]) * (a[1] + b[1]);
    }
    return mul(n, 0.5); // largo = área
  }
  volumen() {
    let V = 0;
    for (const f of this.f) for (let i = 1; i < f.length - 1; i++) V += dot(this.v[f[0]], cross(this.v[f[i]], this.v[f[i + 1]]));
    return V / 6;
  }
  afuera() { if (this.volumen() < 0) this.voltea(); return this; }
  // desplaza la superficie hacia adentro d metros: cada vértice queda a distancia d de los planos de sus caras (mínimos cuadrados)
  encoge(d) {
    const lista = this.v.map(() => []);
    for (const f of this.f) { const n = this.normalCara(f); if (len(n) < 1e-10) continue; const u = norm(n); for (const i of f) if (!lista[i].some((q) => dot(q, u) > 0.985)) lista[i].push(u); }
    const o = this.clon();
    o.v = this.v.map((p, i) => {
      const L = lista[i]; if (!L.length) return p;
      const e = 0.004 * L.length, A = [[e, 0, 0], [0, e, 0], [0, 0, e]], b = [0, 0, 0];
      for (const u of L) for (let r = 0; r < 3; r++) { b[r] -= u[r] * d; for (let c = 0; c < 3; c++) A[r][c] += u[r] * u[c]; }
      const det = (m) => dot(m[0], cross(m[1], m[2])), D0 = det(A), t = [0, 1, 2].map((k) => det(A.map((fila, r) => fila.map((x, c) => (c === k ? b[r] : x)))) / D0);
      const l = len(t), mx = 4 * Math.abs(d); return add(p, l > mx ? mul(t, mx / l) : t);
    });
    return o;
  }
  // parte los cuadros alabeados por la diagonal que da la superficie más convexa: así la piel y su versión encogida se cortan igual
  parte(tol = 0.0004) {
    const f = [], m = [];
    this.f.forEach((q, i) => {
      if (q.length !== 4) { f.push(q); m.push(this.m[i]); return; }
      const [a, b, c, d] = q.map((k) => this.v[k]), n = norm(this.normalCara(q)), h = dot(sub(mul(add(a, c), 0.5), mul(add(b, d), 0.5)), n);
      if (Math.abs(h) < tol) { f.push(q); m.push(this.m[i]); } else { if (h > 0) f.push([q[0], q[1], q[2]], [q[0], q[2], q[3]]); else f.push([q[0], q[1], q[3]], [q[1], q[2], q[3]]); m.push(this.m[i], this.m[i]); }
    });
    this.f = f; this.m = m; return this;
  }
  filtra(fn) { const f = [], m = []; for (let i = 0; i < this.f.length; i++) if (fn(this.m[i], this.f[i], this)) { f.push(this.f[i]); m.push(this.m[i]); } this.f = f; this.m = m; return this.compacta(); }
  compacta() {
    const mapa = new Map(), v = [];
    this.f = this.f.map((f) => f.map((i) => { if (!mapa.has(i)) { mapa.set(i, v.length); v.push(this.v[i]); } return mapa.get(i); }));
    this.v = v; return this;
  }
  limites() { const a = [1e9, 1e9, 1e9], b = [-1e9, -1e9, -1e9]; for (const p of this.v) for (let k = 0; k < 3; k++) { a[k] = Math.min(a[k], p[k]); b[k] = Math.max(b[k], p[k]); } return [a, b]; }
}

// ---------- Blender <-> Malla ----------
let cuenta = 0;
export function aObjeto(ma, nombre) {
  const me = D.meshes.new(nombre || ('tmp' + (cuenta++)));
  const nombres = [...new Set(ma.m)];
  me.from_pydata(ma.v, [], ma.f);
  for (const n of nombres) me.materials.append(mat(n));
  me.polygons.foreach_set('material_index', ma.m.map((n) => nombres.indexOf(n)));
  me.update();
  const ob = D.objects.new(me.name, me);
  C.scene.collection.objects.link(ob);
  return ob;
}
export function deMesh(me) {
  const o = new Malla(), nv = me.vertices.length, np = me.polygons.length, nl = me.loops.length;
  const co = new Float32Array(nv * 3); me.vertices.foreach_get('co', co);
  for (let i = 0; i < nv; i++) o.v.push([co[i * 3], co[i * 3 + 1], co[i * 3 + 2]]);
  const ls = new Int32Array(np), lt = new Int32Array(np), mi = new Int32Array(np), vi = new Int32Array(nl);
  me.polygons.foreach_get('loop_start', ls); me.polygons.foreach_get('loop_total', lt); me.polygons.foreach_get('material_index', mi);
  me.loops.foreach_get('vertex_index', vi);
  const ms = Array.from(me.materials).map((x) => (x ? x.name : 'negro'));
  for (let p = 0; p < np; p++) { o.f.push(Array.from(vi.subarray(ls[p], ls[p] + lt[p]))); o.m.push(ms[mi[p]] || 'negro'); }
  return o;
}
function borra(ob) { const me = ob.data; D.objects.remove(ob); D.meshes.remove(me); }
// Booleana de sólidos. op: 'DIFFERENCE' | 'UNION' | 'INTERSECT'
export function bool(a, op, b, solver = 'MANIFOLD') {
  if (!b || !b.f.length) return a;
  const oa = aObjeto(a), ob = aObjeto(b);
  const hacer = (s) => {
    const mod = oa.modifiers.new('b', 'BOOLEAN'); mod.object = ob; mod.operation = op; mod.solver = s; mod.material_mode = 'TRANSFER';
    if (s === 'EXACT') { mod.use_self = true; }
    const r = deMesh(oa.evaluated_get(C.evaluated_depsgraph_get()).data);
    oa.modifiers.remove(mod); return r;
  };
  let r = hacer(solver);
  const igual = r.f.length === a.f.length && r.v.length === a.v.length;
  if (solver === 'MANIFOLD' && (igual || !r.f.length)) r = hacer('EXACT'); // MANIFOLD se rinde si algo no es cerrado
  borra(oa); borra(ob);
  return r;
}
export const resta = (a, b, s) => bool(a, 'DIFFERENCE', b, s);
export const suma = (a, b, s) => bool(a, 'UNION', b, s);
export const inter = (a, b, s) => bool(a, 'INTERSECT', b, s);
// unión de varios sólidos que pueden traslaparse
export function sumaTodo(lista, s) { let r = null; for (const x of lista) { if (!x || !x.f.length) continue; r = r ? suma(r, x, s) : x; } return r || new Malla(); }

// Limpieza final: suelda, disuelve lo coplanar respetando material, triangula
export function limpia(ma, { soldar = 0.0006, angulo = 1.2 } = {}) {
  const ob = aObjeto(ma);
  const w = ob.modifiers.new('w', 'WELD'); w.merge_threshold = soldar;
  if (angulo > 0) { const d = ob.modifiers.new('d', 'DECIMATE'); d.decimate_type = 'DISSOLVE'; d.angle_limit = angulo * Math.PI / 180; d.delimit = ['MATERIAL']; }
  const t = ob.modifiers.new('t', 'TRIANGULATE'); t.quad_method = 'SHORTEST_DIAGONAL'; t.ngon_method = 'BEAUTY';
  const r = deMesh(ob.evaluated_get(C.evaluated_depsgraph_get()).data);
  borra(ob);
  r.filtra((m, f, o) => m !== 'borrar' && len(o.normalCara(f)) > 1e-8);
  return r;
}
export const triangulos = (ma) => ma.f.reduce((s, f) => s + f.length - 2, 0);

// ---------- polígonos 2D ----------
export const area2 = (p) => { let a = 0; for (let i = 0; i < p.length; i++) { const q = p[(i + 1) % p.length]; a += p[i][0] * q[1] - q[0] * p[i][1]; } return a / 2; };
// redondea esquinas; r puede ser número o lista por vértice
export function redondea(p, r, n = 3) {
  const o = [];
  for (let i = 0; i < p.length; i++) {
    const a = p[(i + p.length - 1) % p.length], b = p[i], c = p[(i + 1) % p.length];
    let rr = Array.isArray(r) ? r[i] : r;
    const l1 = Math.hypot(a[0] - b[0], a[1] - b[1]), l2 = Math.hypot(c[0] - b[0], c[1] - b[1]);
    if (!rr) { o.push(b.slice()); continue; }
    rr = Math.min(rr, l1 * 0.48, l2 * 0.48);
    const p1 = [b[0] + (a[0] - b[0]) / l1 * rr, b[1] + (a[1] - b[1]) / l1 * rr], p2 = [b[0] + (c[0] - b[0]) / l2 * rr, b[1] + (c[1] - b[1]) / l2 * rr];
    for (let k = 0; k <= n; k++) { const t = k / n, u = 1 - t; o.push([u * u * p1[0] + 2 * u * t * b[0] + t * t * p2[0], u * u * p1[1] + 2 * u * t * b[1] + t * t * p2[1]]); }
  }
  return o;
}
// crece (d>0) o encoge (d<0) un polígono cerrado
export function crece(p, d) {
  const s = area2(p) > 0 ? 1 : -1, o = [], n = p.length;
  for (let i = 0; i < n; i++) {
    const a = p[(i + n - 1) % n], b = p[i], c = p[(i + 1) % n];
    const n1 = (() => { const x = b[0] - a[0], y = b[1] - a[1], l = Math.hypot(x, y) || 1; return [y / l * s, -x / l * s]; })();
    const n2 = (() => { const x = c[0] - b[0], y = c[1] - b[1], l = Math.hypot(x, y) || 1; return [y / l * s, -x / l * s]; })();
    let m = [n1[0] + n2[0], n1[1] + n2[1]]; const l = Math.hypot(...m) || 1; m = [m[0] / l, m[1] / l];
    const k = Math.max(0.4, m[0] * n1[0] + m[1] * n1[1]);
    o.push([b[0] + m[0] * d / k, b[1] + m[1] * d / k]);
  }
  return o;
}
export const circulo = (x, y, r, n = 16, ry = r, fase = 0) => Array.from({ length: n }, (_, i) => [x + Math.cos(fase + i / n * 2 * Math.PI) * r, y + Math.sin(fase + i / n * 2 * Math.PI) * ry]);
export const espejo2 = (p) => p.map(([x, y]) => [-x, y]).reverse();
export const rect = (x0, y0, x1, y1) => [[x0, y0], [x1, y0], [x1, y1], [x0, y1]];

// ---------- sólidos ----------
const P3 = { x: (u, v, w) => [w, u, v], y: (u, v, w) => [u, w, v], z: (u, v, w) => [u, v, w] };
// polígono extruido: eje 'x' -> (y,z), 'y' -> (x,z), 'z' -> (x,y)
export function prisma(poly, eje, a, b, m, mTapas) {
  const o = new Malla(), n = poly.length, q = P3[eje];
  for (const [u, v] of poly) o.v.push(q(u, v, a));
  for (const [u, v] of poly) o.v.push(q(u, v, b));
  for (let i = 0; i < n; i++) { const j = (i + 1) % n; o.cara([i, j, j + n, i + n], m); }
  o.cara(Array.from({ length: n }, (_, i) => n - 1 - i), mTapas || m);
  o.cara(Array.from({ length: n }, (_, i) => n + i), mTapas || m);
  return o.afuera();
}
// prisma con canto biselado (en la tapa b, o en ambas)
export function prismaBisel(poly, eje, a, b, bis, m, ambas = false, mTapa) {
  const o = new Malla(), n = poly.length, q = P3[eje], s = Math.sign(b - a), ch = crece(poly, -bis);
  const anillos = ambas ? [[ch, a], [poly, a + s * bis], [poly, b - s * bis], [ch, b]] : [[poly, a], [poly, b - s * bis], [ch, b]];
  for (const [p, w] of anillos) for (const [u, v] of p) o.v.push(q(u, v, w));
  for (let k = 0; k < anillos.length - 1; k++) for (let i = 0; i < n; i++) { const j = (i + 1) % n; o.cara([k * n + i, k * n + j, (k + 1) * n + j, (k + 1) * n + i], m); }
  const K = (anillos.length - 1) * n;
  o.cara(Array.from({ length: n }, (_, i) => n - 1 - i), m); o.cara(Array.from({ length: n }, (_, i) => K + i), mTapa || m);
  return o.afuera();
}
// ranura: contorno (cerrado o abierto) con ancho w, extruido por el eje
export function cinta(p, w, eje, a, b, cerrada = true, m = 'negro') {
  const q = P3[eje], o = new Malla(), n = p.length;
  let A, B;
  if (cerrada) { A = crece(p, w / 2); B = crece(p, -w / 2); } else {
    A = []; B = [];
    for (let i = 0; i < n; i++) {
      const u = p[Math.max(0, i - 1)], c = p[i], v = p[Math.min(n - 1, i + 1)];
      const d1 = i ? [c[0] - u[0], c[1] - u[1]] : [v[0] - c[0], v[1] - c[1]], d2 = i < n - 1 ? [v[0] - c[0], v[1] - c[1]] : d1;
      const l1 = Math.hypot(...d1), l2 = Math.hypot(...d2), n1 = [-d1[1] / l1, d1[0] / l1], n2 = [-d2[1] / l2, d2[0] / l2];
      let mm = [n1[0] + n2[0], n1[1] + n2[1]]; const l = Math.hypot(...mm) || 1; mm = [mm[0] / l, mm[1] / l]; const k = Math.max(0.4, mm[0] * n1[0] + mm[1] * n1[1]);
      A.push([c[0] + mm[0] * w / 2 / k, c[1] + mm[1] * w / 2 / k]); B.push([c[0] - mm[0] * w / 2 / k, c[1] - mm[1] * w / 2 / k]);
    }
  }
  for (const [P, z] of [[A, a], [B, a], [A, b], [B, b]]) for (const [u, v] of P) o.v.push(q(u, v, z));
  const N = cerrada ? n : n - 1;
  for (let i = 0; i < N; i++) {
    const j = (i + 1) % n;
    o.cara([i, j, j + 2 * n, i + 2 * n], m); o.cara([n + j, n + i, n + i + 2 * n, n + j + 2 * n], m);
    o.cara([j, i, i + n, j + n], m); o.cara([i + 2 * n, j + 2 * n, j + 3 * n, i + 3 * n], m);
  }
  if (!cerrada) { o.cara([0, 2 * n, 3 * n, n], m); const e = n - 1; o.cara([e, e + n, e + 3 * n, e + 2 * n], m); }
  return o.afuera();
}
// caja con aristas biseladas. c = centro, s = medidas
export function caja(c, s, bis, m, ejeLargo = 'y') {
  const [i, j, k] = ejeLargo === 'x' ? [1, 2, 0] : ejeLargo === 'y' ? [0, 2, 1] : [0, 1, 2];
  const h = [s[i] / 2, s[j] / 2], b = Math.min(bis, h[0] * 0.9, h[1] * 0.9);
  const p = b > 0 ? [[-h[0] + b, -h[1]], [h[0] - b, -h[1]], [h[0], -h[1] + b], [h[0], h[1] - b], [h[0] - b, h[1]], [-h[0] + b, h[1]], [-h[0], h[1] - b], [-h[0], -h[1] + b]] : rect(-h[0], -h[1], h[0], h[1]);
  const o = b > 0 ? prismaBisel(p, ejeLargo, -s[k] / 2, s[k] / 2, Math.min(b, s[k] * 0.45), m, true) : prisma(p, ejeLargo, -s[k] / 2, s[k] / 2, m);
  return o.mueve(...c);
}
// revolución alrededor de X. perfil: [[radio, x], ...] de un lado al otro; mats por tramo
export function torno(perfil, seg, mats, fase = 0) {
  const o = new Malla(), n = perfil.length, idx = [];
  for (let k = 0; k < n; k++) {
    const [r, x] = perfil[k];
    if (r < 1e-5) { idx.push([o.v.length]); o.v.push([x, 0, 0]); } else { const b = o.v.length; idx.push(Array.from({ length: seg }, (_, i) => b + i)); for (let i = 0; i < seg; i++) { const a = fase + i / seg * 2 * Math.PI; o.v.push([x, Math.cos(a) * r, Math.sin(a) * r]); } }
  }
  for (let k = 0; k < n - 1; k++) {
    const A = idx[k], B = idx[k + 1], m = Array.isArray(mats) ? mats[Math.min(k, mats.length - 1)] : mats;
    for (let i = 0; i < seg; i++) {
      const j = (i + 1) % seg;
      if (A.length === 1 && B.length === 1) continue;
      if (A.length === 1) o.cara([A[0], B[j], B[i]], m); else if (B.length === 1) o.cara([A[i], A[j], B[0]], m); else o.cara([A[i], A[j], B[j], B[i]], m);
    }
  }
  if (idx[0].length > 1) o.cara(idx[0].slice().reverse(), Array.isArray(mats) ? mats[0] : mats);
  if (idx[n - 1].length > 1) o.cara(idx[n - 1].slice(), Array.isArray(mats) ? mats[mats.length - 1] : mats);
  return o.afuera();
}
// barrido de un perfil 2D [[lado, arriba],...] por una ruta 3D. escalas opcional por punto (número o [sx,sy])
export function barrido(ruta, perfil, m, { arriba = [0, 0, 1], escalas = null, cerrada = false, tapas = true } = {}) {
  const o = new Malla(), n = ruta.length, k = perfil.length;
  for (let i = 0; i < n; i++) {
    const a = ruta[cerrada ? (i + n - 1) % n : Math.max(0, i - 1)], b = ruta[cerrada ? (i + 1) % n : Math.min(n - 1, i + 1)];
    const t = norm(sub(b, a)); let up = arriba; if (Math.abs(dot(t, up)) > 0.98) up = [0, 1, 0];
    const lado = norm(cross(t, up)), ar = norm(cross(lado, t));
    // inglete: compensa el estrechamiento en las esquinas
    let ing = 1; if (cerrada || (i > 0 && i < n - 1)) { const d1 = norm(sub(ruta[i], ruta[(i + n - 1) % n])); ing = 1 / Math.max(0.6, dot(t, d1)); }
    const e = escalas ? escalas[i] : 1, ex = Array.isArray(e) ? e[0] : e, ey = Array.isArray(e) ? e[1] : e;
    for (const [u, v] of perfil) o.v.push(add(ruta[i], add(mul(lado, u * ex * ing), mul(ar, v * ey))));
  }
  const N = cerrada ? n : n - 1;
  for (let i = 0; i < N; i++) for (let j = 0; j < k; j++) { const a = i * k + j, b = i * k + (j + 1) % k, i2 = (i + 1) % n; o.cara([a, b, i2 * k + (j + 1) % k, i2 * k + j], m); }
  if (!cerrada && tapas) { o.cara(Array.from({ length: k }, (_, j) => k - 1 - j), m); o.cara(Array.from({ length: k }, (_, j) => (n - 1) * k + j), m); }
  return o.afuera();
}
export const tubo = (ruta, r, seg, m, op = {}) => barrido(ruta, circulo(0, 0, r, seg), m, op);
// suaviza una ruta con Catmull-Rom
export function suave(p, n = 4, cerrada = false) {
  const o = [], N = p.length, g = (i) => (cerrada ? p[(i + N) % N] : p[clamp(i, 0, N - 1)]);
  for (let i = 0; i < (cerrada ? N : N - 1); i++) for (let k = 0; k < n; k++) {
    const t = k / n, a = g(i - 1), b = g(i), c = g(i + 1), d = g(i + 2);
    o.push(b.map((_, q) => 0.5 * (2 * b[q] + (c[q] - a[q]) * t + (2 * a[q] - 5 * b[q] + 4 * c[q] - d[q]) * t * t + (3 * b[q] - a[q] - 3 * c[q] + d[q]) * t * t * t)));
  }
  if (!cerrada) o.push(p[N - 1].slice());
  return o;
}
export function elipsoide(c, r, seg, anillos, m) {
  const p = Array.from({ length: anillos + 1 }, (_, i) => { const a = i / anillos * Math.PI; return [Math.sin(a), -Math.cos(a)]; });
  p[0][0] = 0; p[anillos][0] = 0;
  return torno(p, seg, m).mapea(([x, y, z]) => [c[0] + x * r[0], c[1] + y * r[1], c[2] + z * r[2]]);
}
// piel entre anillos con el mismo número de puntos; mats(i anillo, j punto)
export function piel(anillos, m, tapas = true) {
  const o = new Malla(), n = anillos[0].length, fm = typeof m === 'function' ? m : () => m;
  for (const a of anillos) for (const p of a) o.v.push(p);
  for (let i = 0; i < anillos.length - 1; i++) for (let j = 0; j < n; j++) { const k = (j + 1) % n; o.cara([i * n + j, i * n + k, (i + 1) * n + k, (i + 1) * n + j], fm(i, j)); }
  if (tapas) { const K = (anillos.length - 1) * n; o.cara(Array.from({ length: n }, (_, j) => n - 1 - j), fm(-1, 0)); o.cara(Array.from({ length: n }, (_, j) => K + j), fm(anillos.length, 0)); }
  return o.afuera().parte();
}

// ---------- carrocería ----------
// Estaciones: reparte y agrupa en las puntas
export function estaciones(y0, y1, n = 16, extra = [], punta = [0, 0.04, 0.13, 0.30]) {
  const s = new Set();
  const ad = (y) => { for (const q of s) if (Math.abs(q - y) < 0.022) return; s.add(y); };
  for (const p of punta) { ad(y0 + p); ad(y1 - p); }
  for (const e of extra) ad(e);
  const a = y0 + punta[punta.length - 1], b = y1 - punta[punta.length - 1];
  for (let i = 1; i < n; i++) { const y = a + (b - a) * i / n; let ok = true; for (const q of s) if (Math.abs(q - y) < 0.09) ok = false; if (ok) s.add(y); }
  return [...s].sort((p, q) => p - q);
}
// Casco inferior: sección por estación. Curvas en función de y.
export function casco(t) {
  const c = {}; for (const k of ['w', 'zb', 'zt', 'zs', 'zc']) c[k] = curva(t[k]);
  const esc = curva(t.escalon ?? 0.014), rem = curva(t.remate ?? 0.90), tum = curva(t.hombro ?? 0.935);
  const sec = t.seccion || ((y) => {
    const w = c.w(y), zb = c.zb(y), zt = c.zt(y), zs = c.zs(y), zc = c.zc(y), e = esc(y), h = zs - zb, tb = tum(y);
    return [
      [0, zb], [w * 0.76, zb], [w * 0.915, zb + h * 0.07], [w * 0.958, zb + h * 0.2], [w * 0.985, lerp(zb, zc, 0.62)], [w, zc - 0.012],
      [w - e, zc + 0.012], [w * lerp(tb, 1, 0.55) - e * 0.5, lerp(zc, zs, 0.55)], [w * tb, zs - Math.min(0.028, h * 0.06)], [w * tb * 0.962, zs],
      [w * 0.62, lerp(zs, zt, 0.62)], [w * 0.56, lerp(zs, zt, 0.95)], [w * 0.27, zt - (zt - zs) * 0.01], [0, zt],
    ];
  });
  const est = t.est || estaciones(t.y0, t.y1, t.n || 16, t.extra || []);
  const mm = t.mat || (() => 'pintura');
  const anillos = est.map((y) => { const s = sec(y); const der = s.map(([x, z]) => [x, y, z]); const izq = s.slice(1, -1).reverse().map(([x, z]) => [-x, y, z]); return [...der, ...izq]; });
  const K = sec(est[0]).length, tot = 2 * K - 2, filasNegras = t.filasNegras ?? 2;
  return piel(anillos, (i, j) => { const q = j < K - 1 ? j : tot - 1 - j; return i < 0 || i >= est.length ? mm(i, 9, est) : q < filasNegras ? 'negro' : mm(i, q, est); });
}
// Cabina: anillos por altura. niveles: [{z, f, r, w, arco, bf, br}] f/r = y del frente/atrás al centro
export function cabina(g) {
  const lado = g.lados || [0.0, 0.22, 0.5, 0.78, 1.0];
  const anillos = g.niveles.map((n) => {
    const hl0 = (n.f - n.r) / 2, bf = Math.min(n.bf ?? g.bf ?? 0.12, hl0 * 0.55), br = Math.min(n.br ?? g.br ?? 0.08, hl0 * 0.55), tf = n.tf ?? g.tf ?? 0.93, tr = n.tr ?? g.tr ?? 0.92, arco = n.arco || 0, w = n.w, ym = (n.f + n.r) / 2, hl = (n.f - n.r) / 2;
    const cr = Math.min(n.cr ?? g.cr ?? 0.05, hl * 0.18);
    const wf = w * tf, wr = w * tr, p = [];
    p.push([0, n.f], [wf * 0.5, n.f - bf * 0.22], [wf * 0.86, n.f - bf * 0.72], [wf * 0.97, n.f - bf]);
    const a = n.f - bf - cr, b = n.r + br + cr;
    for (const t of lado) { const y = lerp(a, b, t); const k = t < 0.4 ? lerp(tf, 1, Math.sin(t / 0.4 * Math.PI / 2)) : t > 0.6 ? lerp(tr, 1, Math.sin((1 - t) / 0.4 * Math.PI / 2)) : 1; p.push([w * k, y]); }
    p.push([wr * 0.97, n.r + br], [wr * 0.86, n.r + br * 0.72], [wr * 0.5, n.r + br * 0.22], [0, n.r]);
    const z3 = (x, y) => n.z - arco * ((y - ym) / hl) ** 2 - (n.arcox || 0) * (x / w) ** 2;
    const der = p.map(([x, y]) => [x, y, z3(x, y)]), izq = p.slice(1, -1).reverse().map(([x, y]) => [-x, y, z3(x, y)]);
    return [...der, ...izq];
  });
  return piel(anillos, g.mat || 'pintura');
}
// interpola la cabina a una altura: {f, r, w}
export function nivel(g, z) {
  const N = g.niveles; let i = 0; while (i < N.length - 2 && z > N[i + 1].z) i++;
  const t = clamp((z - N[i].z) / (N[i + 1].z - N[i].z), 0, 1), o = {}; for (const k of ['f', 'r', 'w']) o[k] = lerp(N[i][k], N[i + 1][k], t); return o;
}
// ventanas laterales automáticas: polígonos (y,z) entre zb y zt con divisiones [y,...] (centro de pilar) y ancho de pilar
export function ventanasLado(g, { zb, zt, mf, mr, cortes = [], pilar = 0.07, r = 0.03, incl = 0, pasos = 1 }) {
  const f = (z) => nivel(g, z).f - mf, a = (z) => nivel(g, z).r + mr;
  const ys = [null, ...cortes, null], out = [];
  for (let i = 0; i < ys.length - 1; i++) {
    const F = ys[i] === null ? f : () => ys[i] - pilar / 2, R = ys[i + 1] === null ? a : () => ys[i + 1] + pilar / 2;
    const p = [];
    for (let k = 0; k <= pasos; k++) { const z = lerp(zb, zt, k / pasos); p.push([F(z) + (ys[i] === null ? 0 : incl * (z - zb)), z]); }
    for (let k = pasos; k >= 0; k--) { const z = lerp(zb, zt, k / pasos); p.push([R(z) + (ys[i + 1] === null ? 0 : incl * (z - zb)), z]); }
    out.push(redondea(p, r, 2));
  }
  return out;
}
// parabrisas o medallón: polígono (x,z)
export function ventanaFrente(g, { zb, zt, margen = 0.08, k = 0.93, r = 0.05, panza = 0 }) {
  const w0 = nivel(g, zb).w * k - margen, w1 = nivel(g, zt).w * k - margen;
  return redondea([[-w0, zb], ...(panza ? [[0, zb - panza]] : []), [w0, zb], [w1, zt], ...(panza ? [[0, zt + panza]] : []), [-w1, zt]], panza ? [r, 0, r, r, 0, r] : r, 2);
}

// Construye la carrocería completa a partir de sólidos.
// s.solido(d): Malla exterior encogida d metros
// s.ranuras: [Malla] cortes con fondo negro
// s.parches: [{poly, eje, a, b, mat, hundido?, borde?}] zonas de la superficie recoloreadas con borde negro
// s.vidrios: [{poly, eje, a, b}] ; s.solidoVidrio(d)
// s.hueco: Malla (interior) ; s.pasos: [Malla] pasos de rueda ; s.extra: unión posterior (aletas)
export function carroceria(s) {
  const prof = s.prof || 0.012;
  let ext = s.solido(0);
  const cort = [...(s.ranuras || [])];
  for (const p of s.parches || []) cort.push(prisma(crece(p.poly, p.borde ?? 0.011), p.eje, p.a, p.b, 'negro'));
  for (const p of s.vidrios || []) cort.push(prisma(crece(p.poly, p.borde ?? 0.014), p.eje, p.a, p.b, 'negro'));
  for (const c of cort) ext = resta(ext, c);
  const nucleo = s.solido(prof).pinta('negro');
  ext = suma(ext, nucleo);
  if (s.hueco) ext = resta(ext, s.hueco);
  for (const p of s.vidrios || []) ext = resta(ext, prisma(p.poly, p.eje, p.a, p.b, 'negro'));
  for (const p of s.pasos || []) ext = resta(ext, p);
  for (const p of s.cortesFinales || []) ext = resta(ext, p);
  const piezas = ext;
  // cristales: una sola capa que sigue la curva de la cabina
  const sv = s.vidrios && s.vidrios.length ? (s.solidoVidrio || s.solido)(s.profVidrio ?? 0.008).pinta('vidrio') : null;
  for (const p of s.vidrios || []) { const g = inter(sv, prisma(p.poly, p.eje, p.a, p.b, 'borrar')); piezas.une(g.filtra((m) => m === 'vidrio')); }
  const cache = {};
  for (const p of s.parches || []) {
    const h = p.hundido ?? 0.003; const base = (cache[h] ||= (s.solidoParche || s.solido)(h)).clon().pinta(p.mat);
    const g = inter(base, prisma(p.poly, p.eje, p.a, p.b, 'borrar')); piezas.une(g.filtra((m) => m === p.mat));
  }
  return piezas;
}
// salpicadera / arco: labio que sobresale alrededor del paso de rueda (lado derecho)
export function arco(y, z, r, ancho, x0, x1, zmin, m = 'pintura', n = 14, bis = 0.012) {
  const a0 = Math.asin(clamp((zmin - z) / (r + ancho), -1, 1)), p = [];
  for (let i = 0; i <= n; i++) { const a = lerp(a0, Math.PI - a0, i / n); p.push([y + Math.cos(a) * (r + ancho), z + Math.sin(a) * (r + ancho)]); }
  return prismaBisel(p, 'x', x0, x1, bis, m);
}
export function pasoRueda(y, z, r, x0, x1, n = 24) { return prisma(circulo(y, z, r, n, r, Math.PI / n), 'x', x0, x1, 'negro'); }

// ---------- ruedas ---------- (lado derecho: cara exterior hacia +X; centro en el origen)
export function rueda({ r, a, rin, seg = 22, rayos = 5, estilo = 'rayos', hundido = 0.02, mr = 'rin', doble = false }) {
  if (doble) { // dos llantas gemelas: la de afuera completa y la de adentro solo hule
    const s = a * 0.48, d = a / 2 - s / 2, o = rueda({ r, a: s, rin, seg, rayos, estilo, hundido, mr }).mueve(d, 0, 0), h = s / 2;
    return o.une(torno([[rin * 0.9, -h * 0.80], [r * 0.93, -h], [r, -h * 0.68], [r, h * 0.68], [r * 0.93, h], [rin * 1.02, h * 0.94]], seg, 'llanta', -Math.PI / 2).filtra((m, f) => f.length < 6).une(torno([[0, -h * 0.70], [rin * 0.9, -h * 0.80]], seg, 'negro', -Math.PI / 2).filtra((m, f) => f.length < 6 && f.length > 2).conNormal([-1, 0, 0])).mueve(-d, 0, 0));
  }
  const h = a / 2, o = new Malla(), FA = -Math.PI / 2;
  // llanta: del talón interior al talón exterior
  o.une(torno([[rin * 0.9, -h * 0.80], [r * 0.93, -h], [r, -h * 0.68], [r, h * 0.68], [r * 0.93, h], [rin * 1.02, h * 0.94], [rin * 0.94, h * 0.70]],
    seg, ['llanta', 'llanta', 'llanta', 'llanta', 'llanta', mr], FA).filtra((m, f) => f.length < 6));
  const xf = h * 0.70, fondo = xf - Math.min(0.09, a * 0.45);
  // tapa interior
  o.une(torno([[0, -h * 0.70], [rin * 0.9, -h * 0.80]], seg, 'negro', FA).filtra((m, f) => f.length < 6 && f.length > 2).conNormal([-1, 0, 0]));
  if (estilo === 'rayos') {
    o.une(torno([[rin * 0.94, xf], [rin * 0.88, fondo], [0, fondo]], seg, [mr, 'negro'], FA).filtra((m, f) => f.length < 6).conNormalFn((c) => (Math.hypot(c[1], c[2]) > rin * 0.89 ? [0, -c[1], -c[2]] : [1, 0, 0])));
    for (let i = 0; i < rayos; i++) {
      const t = i / rayos * 2 * Math.PI + Math.PI / 2, R = rin * 0.93, w0 = rin * (rayos > 6 ? 0.075 : 0.13), w1 = rin * (rayos > 6 ? 0.09 : 0.19);
      const p = prismaBisel([[-w0, rin * 0.12], [w0, rin * 0.12], [w1, R], [-w1, R]], 'x', fondo - 0.004, xf - hundido * 0.4, 0.010, mr);
      o.une(p.filtra((m, f, q) => q.normalCara(f)[0] > -1e-7 || Math.abs(norm(q.normalCara(f))[0]) < 0.5).gira('x', t));
    }
    o.une(torno([[rin * 0.24, fondo], [rin * 0.22, xf - 0.002], [rin * 0.12, xf + 0.010], [0, xf + 0.010]], 10, [mr, mr, 'cromo']).filtra((m, f) => f.length < 6));
  } else if (estilo === 'copa') { // rin de acero con tapón cromado
    o.une(torno([[rin * 0.94, xf], [rin * 0.84, xf - 0.035], [rin * 0.58, xf - 0.012], [rin * 0.54, xf + 0.014], [rin * 0.30, xf + 0.036], [0, xf + 0.040]], seg, [mr, mr, 'cromo', 'cromo', 'cromo'], FA)
      .filtra((m, f) => f.length < 6).conNormal([1, 0, 0]));
    for (let i = 0; i < 8; i++) { const t = (i + 0.5) / 8 * 2 * Math.PI, R = rin * 0.72; o.une(prisma([[R - 0.014, -0.014], [R + 0.016, -0.026], [R + 0.016, 0.026], [R - 0.014, 0.014]], 'x', xf - 0.03, xf - 0.018, 'negro').filtra((m, f, q) => norm(q.normalCara(f))[0] > 0.9).gira('x', t)); }
  } else if (estilo === 'carga') { // rin de camión: plato hundido y mazo
    o.une(torno([[rin * 0.94, xf], [rin * 0.88, fondo], [rin * 0.45, fondo + 0.01], [rin * 0.40, xf - 0.01], [rin * 0.26, xf + 0.012], [0, xf + 0.012]], seg, [mr, mr, mr, 'cromo', 'cromo'], FA)
      .filtra((m, f) => f.length < 6).conNormal([1, 0, 0]));
    for (let i = 0; i < 6; i++) { const t = i / 6 * 2 * Math.PI, R = rin * 0.66; o.une(prisma(circulo(R, 0, rin * 0.09, 8), 'x', fondo, fondo + 0.012, 'negro').filtra((m, f, q) => q.normalCara(f)[0] > 0 && f.length > 4).gira('x', t)); }
  }
  return o;
}
// orienta cada cara hacia una dirección dada
Malla.prototype.conNormal = function (n) { this.f = this.f.map((f) => (dot(this.normalCara(f), n) < 0 ? f.slice().reverse() : f)); return this; };
Malla.prototype.conNormalFn = function (fn) { this.f = this.f.map((f) => { let c = [0, 0, 0]; for (const i of f) c = add(c, this.v[i]); c = mul(c, 1 / f.length); return dot(this.normalCara(f), fn(c)) < 0 ? f.slice().reverse() : f; }); return this; };

// ---------- piezas ----------
export function asiento(x, y, z, w = 0.48, alto = 0.62, m = 'interior') {
  const o = new Malla();
  o.une(caja([x, y, z + 0.07], [w, 0.50, 0.14], 0.035, m, 'x'));
  o.une(caja([0, 0, alto / 2], [w * 0.94, 0.12, alto], 0.035, m, 'z').gira('x', 0.22).mueve(x, y - 0.22, z + 0.08));
  o.une(caja([x, y - 0.22 - (alto + 0.12) * 0.22, z + alto + 0.17], [w * 0.5, 0.08, 0.15], 0.025, m, 'x'));
  return o;
}
export function banca(y, z, w, alto = 0.55, m = 'interior') {
  const o = new Malla();
  o.une(caja([0, y, z + 0.07], [w, 0.48, 0.14], 0.035, m, 'x'));
  o.une(caja([0, 0, alto / 2], [w, 0.12, alto], 0.035, m, 'x').gira('x', 0.25).mueve(0, y - 0.2, z + 0.08));
  return o;
}
// volante centrado en el origen; plano local XZ, la cara mira a -Y (hacia el conductor)
export function volante(r = 0.19, g = 0.017) {
  const o = new Malla();
  const ruta = Array.from({ length: 16 }, (_, i) => { const a = i / 16 * 2 * Math.PI; return [Math.cos(a) * r, 0, Math.sin(a) * r]; });
  o.une(barrido(ruta, circulo(0, 0, g, 5), 'negro', { cerrada: true, arriba: [0, 1, 0] }));
  for (const a of [Math.PI * 0.03, Math.PI * 0.97, Math.PI * 1.5]) o.une(caja([r * 0.52, 0.012, 0], [r * 0.92, 0.014, 0.034], 0, 'negro', 'x').gira('y', -a));
  o.une(caja([0, 0.0, 0], [r * 0.62, 0.045, r * 0.46], 0.014, 'negro', 'y'));
  o.une(caja([0, 0.16, -0.01], [0.05, 0.30, 0.05], 0, 'negro', 'y'));
  return o;
}
// espejo lateral derecho, anclado en p (sobre la puerta)
export function espejoLat(p, s = [0.17, 0.09, 0.12], m = 'pintura', brazo = 0.05) {
  const o = new Malla(), [a, b, c] = s, x = p[0] + brazo + a / 2;
  const perfil = redondea([[x - a / 2, p[2] + 0.01], [x + a / 2 - 0.01, p[2]], [x + a / 2, p[2] + c * 0.7], [x + a / 2 - 0.03, p[2] + c], [x - a / 2 + 0.01, p[2] + c * 0.92]], 0.015, 1);
  o.une(prismaBisel(perfil, 'y', p[1] - b * 0.35, p[1] + b * 0.65, 0.02, m));
  o.une(prisma(crece(perfil, -0.012), 'y', p[1] - b * 0.35 - 0.004, p[1] - b * 0.30, 'cromo'));
  o.une(caja([p[0] + brazo / 2 - 0.01, p[1] + 0.01, p[2] + 0.025], [brazo + 0.06, 0.05, 0.028], 0, 'negro', 'x'));
  return o;
}
export function manija(x, y, z, m = 'pintura', l = 0.17, incl = 0) {
  return prismaBisel(rect(-l / 2, -0.015, l / 2, 0.015), 'x', -0.012, 0.024, 0.008, m).gira('y', incl).mueve(x, y, z);
}
export function placa(y, z, dir, incl = 0, w = 0.32, h = 0.16) { // dir +1 frente, -1 atrás
  const o = new Malla();
  o.une(caja([0, 0, 0], [w, 0.012, h], 0, 'placa', 'y'));
  o.une(caja([0, dir * -0.007, 0], [w + 0.026, 0.010, h + 0.026], 0, 'negro', 'y'));
  // renglón de la matrícula (sin texto real)
  for (let i = 0; i < 6; i++) o.une(prisma(rect(-w * 0.36 + i * w * 0.125 + (i > 2 ? w * 0.03 : 0), -h * 0.24, -w * 0.36 + i * w * 0.125 + w * 0.075 + (i > 2 ? w * 0.03 : 0), h * 0.20), 'y', dir * 0.004, dir * 0.0085, 'negro').filtra((m, f, q) => q.normalCara(f)[1] * dir > 1e-6 && Math.abs(norm(q.normalCara(f))[1]) > 0.9));
  return o.gira('x', incl).mueve(0, y, z);
}
export function limpiador(a, b) { return barrido([a, b], [[-0.008, 0], [0.008, 0], [0.004, 0.018], [-0.004, 0.018]], 'negro'); }

// ---------- letras de trazos rectos (para letreros) ----------
const FUENTE = {
  A: [[0, 0, 0.5, 1], [0.5, 1, 1, 0], [0.2, 0.38, 0.8, 0.38]], C: [[1, 1, 0, 1], [0, 1, 0, 0], [0, 0, 1, 0]], E: [[1, 1, 0, 1], [0, 1, 0, 0], [0, 0, 1, 0], [0, 0.5, 0.8, 0.5]], I: [[0.5, 0, 0.5, 1]], L: [[0, 1, 0, 0], [0, 0, 1, 0]],
  N: [[0, 0, 0, 1], [0, 1, 1, 0], [1, 0, 1, 1]], O: [[0, 0, 0, 1], [0, 1, 1, 1], [1, 1, 1, 0], [1, 0, 0, 0]], R: [[0, 0, 0, 1], [0, 1, 1, 1], [1, 1, 1, 0.5], [1, 0.5, 0, 0.5], [0.4, 0.5, 1, 0]], T: [[0, 1, 1, 1], [0.5, 1, 0.5, 0]], U: [[0, 1, 0, 0], [0, 0, 1, 0], [1, 0, 1, 1]], X: [[0, 0, 1, 1], [0, 1, 1, 0]],
  0: [[0, 0, 0, 1], [0, 1, 1, 1], [1, 1, 1, 0], [1, 0, 0, 0]], 1: [[0.5, 0, 0.5, 1]], 2: [[0, 1, 1, 1], [1, 1, 1, 0.5], [1, 0.5, 0, 0.5], [0, 0.5, 0, 0], [0, 0, 1, 0]], 5: [[1, 1, 0, 1], [0, 1, 0, 0.5], [0, 0.5, 1, 0.5], [1, 0.5, 1, 0], [1, 0, 0, 0]], 7: [[0, 1, 1, 1], [1, 1, 0.4, 0]], '-': [[0.1, 0.5, 0.9, 0.5]],
};
// texto plano centrado en el origen, en el plano XZ, legible desde +Y; una sola capa
export function texto(t, alto, m = 'negro', grosor = 0.16, ancho = 0.6, paso = 0.95) {
  const o = new Malla(), W = (t.length - 1) * paso * alto + ancho * alto;
  [...t].forEach((c, i) => { for (const [a, b, d, e] of FUENTE[c] || []) {
    const X = (u) => -(-W / 2 + i * paso * alto + u * ancho * alto), Z = (v) => (v - 0.5) * alto, x0 = X(a), z0 = Z(b), x1 = X(d), z1 = Z(e), l = Math.hypot(x1 - x0, z1 - z0), ux = (x1 - x0) / l, uz = (z1 - z0) / l, g = grosor * alto / 2, n = o.v.length;
    o.v.push([x0 - ux * g - uz * g, 0, z0 - uz * g + ux * g], [x0 - ux * g + uz * g, 0, z0 - uz * g - ux * g], [x1 + ux * g + uz * g, 0, z1 + uz * g - ux * g], [x1 + ux * g - uz * g, 0, z1 + uz * g + ux * g]); o.cara([n, n + 1, n + 2, n + 3], m);
  } });
  return o.conNormal([0, 1, 0]);
}
// asiento sencillo de transporte: perfil en L extruido
export function asientoSimple(x, y, z, w, m = 'interior') { return prismaBisel([[y + 0.22, z], [y + 0.24, z + 0.12], [y - 0.12, z + 0.10], [y - 0.24, z + 0.66], [y - 0.32, z + 0.66], [y - 0.20, z]], 'x', x - w / 2, x + w / 2, 0.02, m, true); }

// ---------- normales, exportación y revisión ----------
// normales por esquina: promedio ponderado de las caras vecinas con menos de "ang" grados de diferencia
export function normales(ma, ang = 32) {
  const fn = ma.f.map((f) => ma.normalCara(f)), fu = fn.map(norm), porV = ma.v.map(() => []);
  ma.f.forEach((f, i) => f.forEach((v, k) => {
    const p = ma.v[v], a = norm(sub(ma.v[f[(k + 1) % f.length]], p)), b = norm(sub(ma.v[f[(k + f.length - 1) % f.length]], p));
    porV[v].push([i, Math.acos(clamp(dot(a, b), -1, 1))]);
  }));
  const cosA = Math.cos(ang * Math.PI / 180);
  return ma.f.map((f, i) => f.map((v) => {
    let n = [0, 0, 0];
    for (const [j, w] of porV[v]) if (j === i || (dot(fu[i], fu[j]) > cosA && ma.m[i] === ma.m[j])) n = add(n, mul(fn[j], w));
    return len(n) > 0 ? norm(n) : fu[i];
  }));
}
// normales tomadas de la superficie original sin cortes: el sombreado no se entera de ranuras ni ventanas
export function normalesRef(ma, ref, { ang = 32, dist = 0.018 } = {}) {
  const base = normales(ma, ang);
  if (!ref) return base;
  const t = limpia(ref, { angulo: 0, soldar: 0.0004 }), nt = normales(t, ang), ob = aObjeto(t);
  C.view_layer.update();
  const out = ma.f.map((f, i) => {
    if (ma.m[i] === 'negro' || ma.m[i] === 'interior') return base[i];
    const fn = norm(ma.normalCara(f)); let c = [0, 0, 0]; for (const v of f) c = add(c, ma.v[v]); c = mul(c, 1 / f.length);
    return f.map((v, k) => {
      const p0 = ma.v[v], dir = sub(c, p0), l = len(dir), p = l > 1e-6 ? add(p0, mul(dir, Math.min(0.12, 0.004 / l))) : p0;
      const [ok, loc, n, idx] = ob.closest_point_on_mesh(p);
      if (!ok || idx < 0) return base[i][k];
      const q = loc.toArray ? loc.toArray() : [loc[0], loc[1], loc[2]];
      if (len(sub(q, p)) > dist) return base[i][k];
      const T = t.f[idx]; if (dot(norm(t.normalCara(T)), fn) < 0.85) return base[i][k];
      const [a, b, d] = T.map((x) => t.v[x]), v0 = sub(b, a), v1 = sub(d, a), v2 = sub(q, a), d00 = dot(v0, v0), d01 = dot(v0, v1), d11 = dot(v1, v1), d20 = dot(v2, v0), d21 = dot(v2, v1), den = d00 * d11 - d01 * d01;
      if (Math.abs(den) < 1e-14) return base[i][k];
      const vv = (d11 * d20 - d01 * d21) / den, ww = (d00 * d21 - d01 * d20) / den, uu = 1 - vv - ww;
      const r = norm(add(add(mul(nt[idx][0], uu), mul(nt[idx][1], vv)), mul(nt[idx][2], ww)));
      return dot(r, fn) < 0.5 ? base[i][k] : r;
    });
  });
  borra(ob); return out;
}
// nodo: {nombre, malla, pos:[x,y,z], rot:[rx,ry,rz], padre}
export function nodo(nombre, malla, pos = [0, 0, 0], rot = [0, 0, 0], padre = null, op = {}) {
  const l = op.crudo ? malla : limpia(malla, op);
  const ob = aObjeto(l, nombre);
  ob.name = nombre;
  const nn = op.normales || normales(l, op.suavizado ?? 32), plano = [];
  for (const f of nn) for (const n of f) plano.push(n);
  ob.data.shade_smooth();
  ob.data.normals_split_custom_set(plano);
  ob.location = pos; ob.rotation_euler = rot;
  if (padre) ob.parent = padre;
  ob['tris'] = l.f.length;
  return ob;
}
// segundo objeto con la misma malla
export function instancia(nombre, ob, pos) { const o = D.objects.new(nombre, ob.data); C.scene.collection.objects.link(o); o.location = pos; o['tris'] = ob['tris']; return o; }
// ruedas de coche: derecha e izquierda (espejo) y nodos con nombre
export function cuatroRuedas(del, tras, { wb, viaD, viaT, rD, rT }) {
  const dd = nodo('rueda_dd', del, [viaD / 2, wb / 2, rD], [0, 0, 0], null, { angulo: 0 });
  const di = nodo('rueda_di', del.espejo(), [-viaD / 2, wb / 2, rD], [0, 0, 0], null, { angulo: 0 });
  let td, ti;
  if (tras === del) { td = instancia('rueda_td', dd, [viaT / 2, -wb / 2, rT]); ti = instancia('rueda_ti', di, [-viaT / 2, -wb / 2, rT]); } else {
    td = nodo('rueda_td', tras, [viaT / 2, -wb / 2, rT], [0, 0, 0], null, { angulo: 0 });
    ti = nodo('rueda_ti', tras.espejo(), [-viaT / 2, -wb / 2, rT], [0, 0, 0], null, { angulo: 0 });
  }
  return [di, dd, ti, td];
}
