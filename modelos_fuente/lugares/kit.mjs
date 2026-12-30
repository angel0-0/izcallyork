// Caja de herramientas para armar lugares: geometría plana por material y datos de colisión.
// Ejes de trabajo: x este, y norte, z arriba, en metros locales absolutos (los mismos de aXY).
import fs from 'fs'; import path from 'path'; import earcutLib from 'earcut';
const earcut = earcutLib.default || earcutLib;
export const COLORES = {
  concreto: '#a9a6a0', concreto_claro: '#cfcac0', concreto_oscuro: '#6f6c6c', blanco: '#eceae2', blanco_calido: '#f3e6cf', crema: '#ecd9b0', arena: '#d9bd86', gris: '#8d9096', gris_oscuro: '#4a4b55', negro: '#24212b', metal: '#b9bfc9', metal_oscuro: '#5b6070',
  junta: '#8f8d8a', persiana: '#8b929d', ladrillo: '#c2643a', ladrillo_oscuro: '#9c4a2a', naranja: '#f0852f', rojo: '#d8322f', rojo_oscuro: '#8f1f2a', vino: '#6d1f35', rosa: '#ec5f9a', amarillo: '#f6c12c', dorado: '#dc9f22', verde: '#3f9e4d', verde_oscuro: '#24613a', verde_lima: '#9acb3b', azul: '#2568c8', azul_oscuro: '#1d2f6f', celeste: '#54b7e6', turquesa: '#22a79c', morado: '#6d45b5', madera: '#a8693a', madera_oscura: '#6b3f28', piedra: '#cdb894', piedra_oscura: '#8d7a5e', cantera: '#dba877', cantera_clara: '#efcfa2', cantera_sombra: '#a9744a',
  piso_crema: '#eadfc6', piso_banda: '#4b4550', piso_plaza: '#c9b59a', piso_plaza2: '#a56a4c', pasto: '#7dbb42', follaje: '#4f9a3c', follaje_oscuro: '#2f7038', tronco: '#6d4a35', tierra: '#a87d4e', asfalto: '#5a5a63', linea: '#f4efdf', piel: '#c98d62', bronce: '#8a6a3a',
  vidrio_claro: '#a9dcec', vidrio_verde: '#1f8f78', vidrio_azul: '#4a8fc0', vidrio_ahumado: '#3e5666', vidrio_domo: '#8fd0f2', agua: '#2fa3c4', agua_espuma: '#d8f3f7', luz_calida: '#ffe9a8', luz_blanca: '#fffbea', luz_neon: '#ff5fa8', luz_pantalla: '#7fd8ff', letrero_fondo: '#ffffff',
};
const lin = c => { c /= 255; return c <= .04045 ? c / 12.92 : ((c + .055) / 1.055) ** 2.4; };
export const area = p => { let s = 0; for (let i = 0; i < p.length; i++) { const a = p[i], b = p[(i + 1) % p.length]; s += a[0] * b[1] - b[0] * a[1]; } return s / 2; };
export const ccw = p => area(p) < 0 ? [...p].reverse() : p;
export const mezcla = (a, b, t) => a.map((v, i) => v + (b[i] - v) * t);
export const dist = (a, b) => Math.hypot(b[0] - a[0], b[1] - a[1]);
export const circulo = (cx, cy, r, n = 24, g0 = 0) => Array.from({ length: n }, (_, i) => { const a = g0 + i / n * 2 * Math.PI; return [cx + r * Math.cos(a), cy + r * Math.sin(a)]; });
export const dentro = (p, q) => { let r = false; for (let i = 0, j = q.length - 1; i < q.length; j = i++) if ((q[i][1] > p[1]) !== (q[j][1] > p[1]) && p[0] < (q[j][0] - q[i][0]) * (p[1] - q[i][1]) / (q[j][1] - q[i][1]) + q[i][0]) r = !r; return r; };
export const semilla = s => () => (s = (s * 16807) % 2147483647) / 2147483647;

export class Lugar {
  constructor({ id, nombre, ancla, colores = {} }) { Object.assign(this, { id, nombre, ancla }); this.col = { ...COLORES, ...colores }; this.grupos = {}; this.dz = 0; this.ciz = () => 0; this.g('exterior'); this.pisos = []; this.escaleras = []; this.paredes = []; this.entradas = []; this.quitar = []; this.aplanar = []; }
  g(n) { this.G = this.grupos[n] ||= { cols: {}, uv: /letrero/.test(n) }; return this; }
  // cara plana: puntos en sentido antihorario vistos desde afuera
  cara(mat, pts, uv) { const M = this.G.cols[mat] ||= { p: [], f: [], n: [], u: [] }; const i0 = M.p.length / 3; for (const q of pts) M.p.push(q[0], q[1], q[2] + this.dz + this.ciz(q[0], q[1])); for (let i = 0; i < pts.length; i++) M.f.push(i0 + i); M.n.push(pts.length); if (uv) for (const t of uv) M.u.push(t[0], t[1]); return this; }
  // polígono horizontal con huecos
  plano(mat, poly, z, { huecos = [], abajo = false } = {}) {
    if (!huecos.length && poly.length <= 4) { const p = ccw(poly).map(q => [q[0], q[1], z]); return this.cara(mat, abajo ? p.reverse() : p); }
    const all = [ccw(poly), ...huecos.map(h => ccw(h).reverse())], v = [], hi = []; for (const [k, r] of all.entries()) { if (k) hi.push(v.length / 2); for (const q of r) v.push(q[0], q[1]); }
    const t = earcut(v, hi); const M = this.G.cols[mat] ||= { p: [], f: [], n: [], u: [] }; const i0 = M.p.length / 3; for (let i = 0; i < v.length; i += 2) M.p.push(v[i], v[i + 1], z + this.dz + this.ciz(v[i], v[i + 1]));
    for (let i = 0; i < t.length; i += 3) { let [a, b, c] = [t[i], t[i + 1], t[i + 2]]; const s = (v[b * 2] - v[a * 2]) * (v[c * 2 + 1] - v[a * 2 + 1]) - (v[c * 2] - v[a * 2]) * (v[b * 2 + 1] - v[a * 2 + 1]); if (s < 0) [b, c] = [c, b]; if (Math.abs(s) < 1e-7) continue; if (abajo) [b, c] = [c, b]; M.f.push(i0 + a, i0 + b, i0 + c); M.n.push(3); }
    return this;
  }
  lados(mat, poly, z0, z1, { dentro: d = false, abierto = false } = {}) { const p = ccw(poly), n = p.length; for (let i = 0; i < n - (abierto ? 1 : 0); i++) { const a = p[i], b = p[(i + 1) % n]; const q = [[a[0], a[1], z0], [b[0], b[1], z0], [b[0], b[1], z1], [a[0], a[1], z1]]; this.cara(mat, d ? q.reverse() : q); } return this; }
  prisma(mat, poly, z0, z1, { tapa = mat, base = null } = {}) { this.lados(mat, poly, z0, z1); if (tapa) this.plano(tapa, poly, z1); if (base) this.plano(base, poly, z0, { abajo: true }); return this; }
  // losa con huecos; deja canto visible también en los huecos
  losa(poly, huecos, z, g, { arriba, abajo, canto }) { this.plano(arriba, poly, z, { huecos }); if (abajo) this.plano(abajo, poly, z - g, { huecos, abajo: true }); if (canto) { this.lados(canto, poly, z - g, z); for (const h of huecos) this.lados(canto, h, z - g, z, { dentro: true }); } return this; }
  caja(mat, x0, y0, z0, x1, y1, z1, op = {}) { return this.prisma(mat, [[x0, y0], [x1, y0], [x1, y1], [x0, y1]], z0, z1, op); }
  // caja orientada: L a lo largo del ángulo, W a lo ancho
  cajaO(mat, c, ang, L, W, z0, z1, op = {}) { const u = [Math.cos(ang), Math.sin(ang)], v = [-u[1], u[0]]; const P = (a, b) => [c[0] + u[0] * a + v[0] * b, c[1] + u[1] * a + v[1] * b]; return this.prisma(mat, [P(-L / 2, -W / 2), P(L / 2, -W / 2), P(L / 2, W / 2), P(-L / 2, W / 2)], z0, z1, op); }
  cil(mat, x, y, z0, z1, r0, r1 = r0, n = 10, { tapa = mat, base = null } = {}) { const A = circulo(x, y, r0, n), B = circulo(x, y, r1, n); for (let i = 0; i < n; i++) { const j = (i + 1) % n; if (r1 < 1e-6) this.cara(mat, [[...A[i], z0], [...A[j], z0], [x, y, z1]]); else if (r0 < 1e-6) this.cara(mat, [[x, y, z0], [...B[j], z1], [...B[i], z1]]); else this.cara(mat, [[...A[i], z0], [...A[j], z0], [...B[j], z1], [...B[i], z1]]); } if (tapa && r1 > 1e-6) this.plano(tapa, B, z1); if (base && r0 > 1e-6) this.plano(base, A, z0, { abajo: true }); return this; }
  // casquete / esfera achatada por anillos: perfil [[r,z],...] de abajo hacia arriba
  torno(mat, x, y, perfil, n = 16, g0 = 0) { for (let k = 0; k + 1 < perfil.length; k++) { const [r0, z0] = perfil[k], [r1, z1] = perfil[k + 1]; const A = circulo(x, y, r0, n, g0), B = circulo(x, y, r1, n, g0); for (let i = 0; i < n; i++) { const j = (i + 1) % n; const q = []; q.push([...A[i], z0]); if (r0 > 1e-6) q.push([...A[j], z0]); if (r1 > 1e-6) q.push([...B[j], z1]); q.push([...B[i], z1]); if (q.length > 2) this.cara(mat, q); } } return this; }
  // viga entre dos puntos 3D con sección w x h
  viga(mat, a, b, w, h = w) { const d = [b[0] - a[0], b[1] - a[1], b[2] - a[2]], L = Math.hypot(...d) || 1; const u = d.map(v => v / L); let s = Math.abs(u[2]) > .98 ? [1, 0, 0] : [u[1], -u[0], 0]; const m = Math.hypot(...s); s = s.map(v => v / m); const t = [s[1] * u[2] - s[2] * u[1], s[2] * u[0] - s[0] * u[2], s[0] * u[1] - s[1] * u[0]];
    const P = (o, i, j) => [0, 1, 2].map(k => o[k] + s[k] * w / 2 * i + t[k] * h / 2 * j); const A = [P(a, -1, -1), P(a, 1, -1), P(a, 1, 1), P(a, -1, 1)], B = [P(b, -1, -1), P(b, 1, -1), P(b, 1, 1), P(b, -1, 1)];
    const orient = (q, c) => { const n = [(q[1][1] - q[0][1]) * (q[2][2] - q[0][2]) - (q[1][2] - q[0][2]) * (q[2][1] - q[0][1]), (q[1][2] - q[0][2]) * (q[2][0] - q[0][0]) - (q[1][0] - q[0][0]) * (q[2][2] - q[0][2]), (q[1][0] - q[0][0]) * (q[2][1] - q[0][1]) - (q[1][1] - q[0][1]) * (q[2][0] - q[0][0])]; const f = [0, 1, 2].map(k => q.reduce((r, p) => r + p[k], 0) / 4 - c[k]); return n[0] * f[0] + n[1] * f[1] + n[2] * f[2] < 0 ? [...q].reverse() : q; };
    const c = [0, 1, 2].map(k => (a[k] + b[k]) / 2); for (let i = 0; i < 4; i++) { const j = (i + 1) % 4; this.cara(mat, orient([A[i], A[j], B[j], B[i]], c)); } this.cara(mat, orient(A, c)); this.cara(mat, orient(B, c)); return this; }
  // muro con espesor hacia los dos lados; huecos {d0,d1,z0,z1}. Registra pared de colisión salvo pared:false
  muro(mat, a, b, z0, z1, esp = .2, { huecos = [], pared = true, mat2 = null, cz = null } = {}) {
    const L = dist(a, b); if (L < .01) return this; const u = [(b[0] - a[0]) / L, (b[1] - a[1]) / L]; const ang = Math.atan2(u[1], u[0]); const H = [...huecos].sort((p, q) => p.d0 - q.d0); let d = 0;
    const tramo = (d0, d1, za, zb, col) => { if (d1 - d0 < .01 || zb - za < .01) return; const m = (d0 + d1) / 2; this.cajaO(mat, [a[0] + u[0] * m, a[1] + u[1] * m], ang, d1 - d0, esp, za, zb); if (pared && col) this.pared(a[0] + u[0] * d0, a[1] + u[1] * d0, a[0] + u[0] * d1, a[1] + u[1] * d1, za, zb); };
    for (const h of H) { tramo(d, h.d0, z0, z1, true); tramo(h.d0, h.d1, z0, h.z0 ?? z0, true); tramo(h.d0, h.d1, h.z1 ?? z1, z1, (h.z1 ?? z1) - z0 < 2.1); d = h.d1; } tramo(d, L, z0, z1, true); return this;
  }
  pared(x1, y1, x2, y2, z0, z1) { const c0 = this.ciz(x1, y1), c1 = this.ciz(x2, y2); this.paredes.push([x1, y1, x2, y2, z0 + this.dz + Math.min(c0, c1), z1 + this.dz + Math.max(c0, c1)].map(v => +v.toFixed(2))); return this; }
  piso(poly, altura, extra = {}) { this.pisos.push({ poligono: ccw(poly).map(q => q.map(v => +v.toFixed(2))), altura: +(altura + this.dz).toFixed(2), ...extra }); return this; }
  // letrero: plano con UV; n = ángulo de la normal (hacia donde mira)
  letrero(texto, c, n, w, h) { const G = this.G; this.g('letreros'); const u = [-Math.sin(n), Math.cos(n)]; const x = (a, b) => [c[0] + u[0] * a * w / 2, c[1] + u[1] * a * w / 2, c[2] + b * h / 2]; this.cara('letrero_' + texto, [x(-1, -1), x(1, -1), x(1, 1), x(-1, 1)], [[0, 0], [1, 0], [1, 1], [0, 1]]); this.G = G; return this; }
  // barandal de vidrio con pasamanos y postes
  baranda(pts, z, { cerrada = false, alto = 1.05, vidrio = 'vidrio_claro', metal = 'metal', paso = 2.4, pared = true } = {}) {
    const n = pts.length; for (let i = 0; i < n - (cerrada ? 0 : 1); i++) { const a = pts[i], b = pts[(i + 1) % n], L = dist(a, b); if (L < .05) continue; const ang = Math.atan2(b[1] - a[1], b[0] - a[0]), m = [(a[0] + b[0]) / 2, (a[1] + b[1]) / 2];
      if (vidrio) this.cajaO(vidrio, m, ang, L, .03, z + .1, z + alto - .1); this.cajaO(metal, m, ang, L + .05, .09, z + alto - .04, z + alto + .04, { base: metal }); const k = Math.max(1, Math.round(L / paso)); for (let j = 0; j < k; j++) { const p = mezcla(a, b, j / k); this.cajaO(metal, p, ang, .07, .07, z, z + alto, { tapa: null }); } if (pared) this.pared(...a, ...b, z, z + alto); } return this;
  }
  // escalera de peldaños desde p0 (abajo) a p1 (arriba), ambos [x,y,z]
  escalera(mat, p0, p1, ancho, { peldano = .17, baranda = true, costado = mat, macizo = true, metal = 'metal' } = {}) {
    const L = dist(p0, p1), H = p1[2] - p0[2], n = Math.max(2, Math.round(H / peldano)), ang = Math.atan2(p1[1] - p0[1], p1[0] - p0[0]), u = [Math.cos(ang), Math.sin(ang)], v = [-u[1], u[0]];
    for (let i = 0; i < n; i++) { const d = (i + .5) / n * L; const z1 = p0[2] + (i + 1) / n * H; this.cajaO(mat, [p0[0] + u[0] * d, p0[1] + u[1] * d], ang, L / n, ancho, macizo ? p0[2] : z1 - H / n - .12, z1, macizo ? {} : { base: costado }); }
    if (baranda) for (const s of [-1, 1]) { const o = [v[0] * s * ancho / 2, v[1] * s * ancho / 2]; this.viga(metal, [p0[0] + o[0], p0[1] + o[1], p0[2] + .95], [p1[0] + o[0], p1[1] + o[1], p1[2] + .95], .07); const k = Math.max(2, Math.round(L / 1.6)); for (let i = 0; i <= k; i++) { const t = i / k; this.cajaO(metal, [p0[0] + o[0] + u[0] * L * t, p0[1] + o[1] + u[1] * L * t], ang, .05, .05, p0[2] + H * t, p0[2] + H * t + .95, { tapa: null }); } this.pared(p0[0] + o[0], p0[1] + o[1], p1[0] + o[0], p1[1] + o[1], p0[2], p1[2] + 1); }
    return this.rampa(p0, p1, ancho);
  }
  // plano inclinado caminable, sin geometría
  rampa(p0, p1, ancho) { const f = p => [p[0], p[1], p[2] + this.dz + this.ciz(p[0], p[1])].map(v => +v.toFixed(2)); this.escaleras.push({ desde: f(p0), hasta: f(p1), ancho }); return this; }
  // dibuja algo rígido apoyado a la altura dz
  en(dz, f) { const d = this.dz; this.dz = d + dz; f(); this.dz = d; return this; }
  // dibuja algo inclinado: fn(x,y) = lo que sube cada punto
  sesga(fn, f) { const c = this.ciz; this.ciz = fn; f(); this.ciz = c; return this; }
  // árbol caricaturesco de bajo polígono
  arbol(x, y, z, h = 6, r = 2, { mat = 'follaje', n = 7, copas = 2 } = {}) { this.cil('tronco', x, y, z, z + h * .5, h * .035 + .08, h * .02 + .06, 6, { tapa: null }); for (let k = 0; k < copas; k++) { const zz = z + h * (.34 + .26 * k), rr = r * (1 - .22 * k), a = h * .42; this.torno(k % 2 ? 'follaje_oscuro' : mat, x + (k ? .25 * r : 0), y, [[0, zz], [rr * .85, zz + a * .22], [rr, zz + a * .5], [rr * .62, zz + a * .85], [0, zz + a]], n, k); } return this; }
  arbusto(x, y, z, r = .7, mat = 'follaje') { return this.torno(mat, x, y, [[r * .8, z], [r, z + r * .5], [r * .6, z + r * 1.1], [0, z + r * 1.35]], 7); }
  banca(c, ang, z, L = 1.8, { mat = 'madera_oscura', pata = 'metal_oscuro' } = {}) { this.cajaO(mat, c, ang, L, .45, z + .4, z + .48, { base: mat }); const u = [Math.cos(ang), Math.sin(ang)]; for (const s of [-.38, .38]) this.cajaO(pata, [c[0] + u[0] * L * s, c[1] + u[1] * L * s], ang, .08, .4, z, z + .4, { tapa: null }); return this; }
  tris() { let t = 0; for (const g of Object.values(this.grupos)) for (const m of Object.values(g.cols)) for (const n of m.n) t += n - 2; return t; }
  // escribe malla intermedia para Baku y devuelve la ficha para lugares.json
  guardar(dir, ficha = {}) {
    const [ax, ay] = this.ancla, idx = { id: this.id, grupos: [], materiales: {}, tris: this.tris() }; const bufs = []; let off = 0; const pon = t => { const b = Buffer.from(t.buffer, t.byteOffset, t.byteLength); bufs.push(b); const r = [off, t.length]; off += b.length; return r; };
    for (const [gn, g] of Object.entries(this.grupos)) { const mats = Object.keys(g.cols); if (!mats.length) continue; const P = [], F = [], N = [], I = [], U = []; mats.forEach((m, k) => { const c = g.cols[m], b = P.length / 3; const hex = /^letrero_(?!fondo)/.test(m) ? this.col.letrero_fondo : this.col[m]; if (!hex) throw Error('sin color ' + m); idx.materiales[m] = [1, 3, 5].map(i => lin(parseInt(hex.slice(i, i + 2), 16))); for (let i = 0; i < c.p.length; i += 3) P.push(c.p[i] - ax, c.p[i + 1] - ay, c.p[i + 2]); for (const f of c.f) F.push(f + b); for (const n of c.n) { N.push(n); I.push(k); } if (g.uv) for (const u of c.u) U.push(u); });
      for (const v of P) if (!Number.isFinite(v)) throw Error('NaN en ' + gn); idx.grupos.push({ nombre: `${this.id}_${gn}`, mats, p: pon(Float32Array.from(P)), f: pon(Int32Array.from(F)), n: pon(Int32Array.from(N)), i: pon(Int32Array.from(I)), u: U.length ? pon(Float32Array.from(U)) : null }); }
    fs.mkdirSync(path.join(dir, 'intermedio'), { recursive: true }); fs.writeFileSync(path.join(dir, 'intermedio', this.id + '.bin'), Buffer.concat(bufs)); fs.writeFileSync(path.join(dir, 'intermedio', this.id + '.json'), JSON.stringify(idx));
    const rd = p => p.map(q => q.map(v => +v.toFixed(2))); const f = { id: this.id, nombre: this.nombre, archivo: `modelos/lugares/${this.id}.glb`, x: ax, y: ay, giro: 0, quitar: this.quitar.map(rd), aplanar: this.aplanar.map(a => ({ ...a, poligono: rd(a.poligono) })), pisos: this.pisos, escaleras: this.escaleras, paredes: this.paredes, entradas: this.entradas, ...ficha };
    fs.writeFileSync(path.join(dir, 'intermedio', this.id + '.ficha.json'), JSON.stringify(f)); console.log(this.id, 'triángulos', idx.tris, 'grupos', idx.grupos.length, 'materiales', Object.keys(idx.materiales).length, 'pisos', this.pisos.length, 'paredes', this.paredes.length, 'escaleras', this.escaleras.length); return f;
  }
}
