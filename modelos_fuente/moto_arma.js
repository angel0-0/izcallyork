// Motos por ficha: cada modelo da medidas y siluetas; aquí se arman chasis, motor, escape, tren delantero y luces
import * as L from './lib.js';
import { casco, ruedaMoto, armaMoto, aLocal } from './moto_comun.js';
const { Malla } = L, caja = (p, t, m, b = 0.008, e = 'x') => L.caja(p, t, b, m, e);
const varilla = (a, b, m = 'negro', w = 0.008) => L.barrido([a, b], L.rect(-w, -w, w, w), m);
function motorDe(k, x) {
  const cil = (a, b, r, m) => { x.une(L.tubo([a, b], r, 10, m)); for (let i = 1; i < 5; i++) { const f = i / 5, p = a.map((v, j) => L.lerp(v, b[j], f)), q = a.map((v, j) => L.lerp(v, b[j], f + 0.07)); x.une(L.tubo([p, q], r * 1.22, 10, 'negro')); } };
  const tapa = (w, y, z, r = 0.09) => { const t = L.torno([[r, 0], [r, 0.022], [r * 0.7, 0.038], [0, 0.038]], 14, 'rin').filtra((m, f) => f.length < 6); x.une(t.clon().mueve(w, y, z)); x.une(t.espejo().mueve(-w, y, z)); };
  if (k === 'mono') { x.une(caja([0, 0, 0.38], [0.22, 0.38, 0.24], 'negro', 0.04)); cil([0, 0.08, 0.46], [0, 0.17, 0.70], 0.068, 'rin'); tapa(0.11, -0.06, 0.38, 0.082); }
  if (k === 'dos') { x.une(caja([0, 0, 0.39], [0.29, 0.42, 0.28], 'negro', 0.05)); x.une(caja([0, 0, 0], [0.30, 0.17, 0.30], 'rin', 0.03).gira('x', -0.45).mueve(0, 0.15, 0.58)); tapa(0.145, -0.08, 0.39); }
  if (k === 've') { x.une(caja([0, 0, 0.36], [0.27, 0.44, 0.24], 'negro', 0.05)); cil([0, 0.06, 0.42], [0, 0.23, 0.72], 0.085, 'rin'); cil([0, -0.05, 0.42], [0, -0.19, 0.70], 0.085, 'rin'); tapa(0.135, -0.02, 0.37, 0.11); }
  if (k === 'boxer') { x.une(caja([0, 0.02, 0.44], [0.28, 0.46, 0.30], 'negro', 0.05)); for (const s of [1, -1]) { cil([s * 0.12, 0.10 + s * 0.02, 0.43], [s * 0.34, 0.10 + s * 0.02, 0.43], 0.068, 'rin'); x.une(caja([s * 0.375, 0.10 + s * 0.02, 0.43], [0.07, 0.17, 0.19], 'rin', 0.02)); } }
}
function escapeDe(k, x, yt, rT) {
  const lado = (s, P, r, m = 'cromo', q = 0.032) => { const g = P.map(([a, b, c]) => [s * a, b, c]); x.une(L.tubo(L.suave(g.slice(0, -2), 2), q * 0.8, 8, 'cromo')); x.une(L.tubo([g.at(-3), g.at(-2), g.at(-1)], r, 10, m, { escalas: [0.6, 1, 0.92] })); const u = g.at(-1), v = g.at(-2), d = u.map((n, i) => n + (n - v[i]) * 0.02); x.une(L.tubo([u, d], r * 0.6, 8, 'negro')); };
  if (k === 'lado') lado(1, [[0.03, 0.24, 0.62], [0.06, 0.27, 0.32], [0.11, 0.02, 0.24], [0.15, -0.30, 0.28], [0.17, -0.45, 0.34], [0.20, -0.86, 0.48]], 0.055, 'negro');
  if (k === 'corto') lado(1, [[0.05, 0.22, 0.30], [0.09, 0.02, 0.20], [0.14, -0.22, 0.22], [0.16, -0.32, 0.27], [0.19, -0.58, 0.40]], 0.066, 'negro');
  if (k === 'abajo') { x.une(caja([0, -0.12, 0.20], [0.26, 0.42, 0.11], 'negro', 0.04)); for (const s of [1, -1]) lado(s, [[0.06, 0.02, 0.18], [0.09, -0.20, 0.18], [0.11, -0.30, 0.19], [0.13, -0.40, 0.21]], 0.03); }
  if (k === 'doble') for (const z of [0, 0.115]) lado(1, [[0.09, 0.26 - z, 0.62], [0.16, 0.24 - z, 0.36 + z], [0.19, 0.02, 0.24 + z], [0.19, -0.28, 0.25 + z], [0.195, -0.40, 0.26 + z], [0.20, -1.00, 0.30 + z]], 0.046, 'negro');
  if (k === 'pares') for (const s of [1, -1]) lado(s, [[0.08, 0.24, 0.34], [0.12, 0, 0.21], [0.17, -0.30, 0.26], [0.19, -0.42, 0.31], [0.22, -0.98, 0.45]], 0.066, 'cromo');
  if (k === 'alto') lado(-1, [[0.10, 0.26, 0.40], [0.13, 0.05, 0.27], [0.15, -0.25, 0.36], [0.17, -0.38, 0.45], [0.21, -0.86, 0.66]], 0.064, 'cromo');
}
export function armaPorFicha(c) {
  const { wb, rD, rT, rake = 0.42, P } = c, yd = wb / 2, yt = -wb / 2, x = new Malla(), M = c.man || {};
  for (const [est, m = 'pintura', f] of c.piel) x.une(casco(est, m, f));
  for (const [p, t, m, b] of c.cajas || []) { x.une(caja(p, t, m, b ?? 0.01)); if (p[0]) x.une(caja([-p[0], p[1], p[2]], t, m, b ?? 0.01)); }
  if (c.motor) motorDe(c.motor, x);
  // chasis, basculante, amortiguador y estriberas
  for (const s of [1, -1]) {
    if (c.motor) { x.une(L.barrido([[s * 0.04, P[1] - 0.02, P[2] - 0.08], [s * 0.125, 0.16, P[2] - 0.19], [s * 0.135, -0.14, 0.60], [s * 0.115, -0.26, 0.36]], L.redondea(L.rect(-0.016, -0.028, 0.016, 0.028), 0.008, 1), c.chasis || 'negro')); x.une(L.barrido([[s * 0.09, -0.14, 0.60], [s * 0.075, -0.60, c.zc ?? 0.80]], L.rect(-0.011, -0.013, 0.011, 0.013), 'negro')); }
    const q = c.aT / 2 + 0.035; x.une(L.barrido([[s * q * 0.95, -0.20, 0.38], [s * q, yt + 0.05, rT + 0.008], [s * q, yt - 0.06, rT]], L.redondea(L.rect(-0.014, -0.03, 0.014, 0.03), 0.008, 1), c.chasis || 'negro')); x.une(L.torno([[0.024, 0], [0.024, 0.018], [0, 0.018]], 8, 'cromo').escala(s, 1, 1).mueve(s * (q + 0.014), yt, rT));
    if (c.pies) { x.une(caja([s * 0.215, c.pies[0], c.pies[1]], [0.13, 0.03, 0.024], 'cromo', 0)); x.une(varilla([s * 0.12, c.pies[0], c.pies[1] + 0.02], [s * 0.2, c.pies[0], c.pies[1]])); }
    if (c.choques) { x.une(L.tubo([[s * (q + 0.03), yt + 0.05, rT + 0.05], [s * 0.12, yt + c.choques[0], c.choques[1]]], 0.03, 8, 'cromo')); }
    x.une(caja([s * 0.10, c.cola[0] + 0.03, c.cola[1] - 0.045], [0.10, 0.03, 0.028], 'direccional'));
  }
  if (!c.choques) x.une(L.tubo([[0, -0.24, 0.40], [0, -0.32, 0.62]], 0.032, 8, c.resorte || 'pintura'));
  escapeDe(c.escape, x, yt, rT);
  // luz trasera, portaplaca y salpicadera trasera
  x.une(caja([0, c.cola[0], c.cola[1]], [c.cola[2] || 0.13, 0.03, 0.036], 'calavera', 0.006)); const pz = Math.max(c.cola[1] - 0.2, rT + 0.2), py = Math.min(c.cola[0] - 0.05, yt - 0.22); x.une(L.barrido([[0, c.cola[0] + 0.06, c.cola[1] - 0.03], [0, py + 0.02, pz + 0.07], [0, py + 0.012, pz - 0.05]], L.rect(-0.04, -0.007, 0.04, 0.007), 'negro', { arriba: [0, 1, 0.2] })); x.une(L.placa(py, pz, -1, -0.28, 0.20, 0.12));
  const w = c.aT / 2 + 0.012, arco = (yo, zo, r, a0, a1, w, n = 7) => Array.from({ length: n + 1 }, (_, i) => { const a = L.lerp(a0, a1, i / n); return [0, yo + Math.cos(a) * r, zo + Math.sin(a) * r]; }), sec = w => [[-w, -0.05], [-w * 0.92, -0.01], [-w * 0.45, 0.012], [w * 0.45, 0.012], [w * 0.92, -0.01], [w, -0.05], [w * 0.88, -0.05], [w * 0.8, -0.012], [-w * 0.8, -0.012], [-w * 0.88, -0.05]];
  x.une(L.barrido(arco(yt, rT, rT + 0.03, c.salpT?.[0] ?? 0.55, c.salpT?.[1] ?? 1.9), sec(w), c.salpT ? 'pintura' : 'negro'));
  if (c.burbuja) { const v = c.burbuja, vm = new Malla(), F = v.map(([y, z, a, k, b]) => [-1, -0.72, -0.38, 0, 0.38, 0.72, 1].map(u => [u * a, y - k * u * u, z - b * u * u])); F.forEach(a => vm.v.push(...a)); for (let i = 0; i < F.length - 1; i++) for (let j = 0; j < 6; j++) vm.cara([i * 7 + j, i * 7 + j + 1, i * 7 + j + 8, i * 7 + j + 7], 'vidrio'); vm.conNormal([0, 0.6, 1]); x.une(vm); }
  const cu = L.limpia(x, { angulo: 0.5, soldar: 0.0003 }), N = L.normales(cu, 36);
  // tren delantero en su propio sistema
  const q = (a, b, d) => aLocal([a, b, d], P, rake), m = new Malla(), eje = q(0, yd, rD), hx = c.aD / 2 + 0.04, al = M.alto ?? 0.05, an = M.ancho ?? 0.34, at = M.atras ?? 0.10;
  for (const s of [1, -1]) {
    m.une(L.tubo([[s * hx, eje[1], 0.06], [s * hx, eje[1], -0.38]], c.invertida ? 0.027 : 0.021, 8, c.invertida ? (c.horquilla || 'cromo') : 'cromo')); m.une(L.tubo([[s * hx, eje[1], -0.32], [s * hx, eje[1], eje[2] - 0.03]], c.invertida ? 0.02 : 0.029, 8, c.invertida ? 'cromo' : 'negro'));
    m.une(L.tubo(L.suave([[s * 0.03, eje[1], 0.06], [s * 0.12, eje[1] - 0.01, 0.06 + al * 0.8], [s * (an - 0.12), eje[1] - at * 0.6, 0.06 + al], [s * an, eje[1] - at, 0.05 + al]], 1), 0.012, 6, 'negro')); m.une(L.tubo([[s * (an - 0.12), eje[1] - at * 0.66, 0.057 + al], [s * an, eje[1] - at, 0.05 + al]], 0.0185, 8, 'negro'));
    m.une(L.barrido([[s * (an - 0.16), eje[1] - at * 0.4, 0.058 + al], [s * (an - 0.02), eje[1] - at * 0.7, 0.05 + al]], L.rect(-0.006, -0.004, 0.006, 0.004), 'cromo'));
    if (M.espejos !== false) { const y0 = eje[1] - at * 0.5, z0 = 0.06 + al, k = M.bajos ? -1 : 1; m.une(L.tubo([[s * (an - 0.13), y0, z0], [s * (an - 0.05), y0 + 0.03, z0 + k * 0.13]], 0.006, 5, 'negro')); m.une(caja([s * (an - 0.03), y0 + 0.02, z0 + k * 0.16], [0.13, 0.025, 0.075], 'negro', 0.012)); m.une(caja([s * (an - 0.03), y0 + 0.006, z0 + k * 0.16], [0.11, 0.004, 0.058], 'cromo', 0)); }
    if (M.luces !== false) m.une(caja([s * 0.16, eje[1] + 0.05, -0.04], [0.09, 0.03, 0.03], 'direccional'));
    if (M.punos) m.une(caja([s * (an - 0.04), eje[1] - at * 0.4, 0.05 + al], [0.16, 0.05, 0.10], 'negro', 0.02));
  }
  for (const z of [0.035, -0.115]) m.une(L.prismaBisel(L.redondea([[-hx - 0.03, eje[1] - 0.02], [-0.05, -0.04], [0.05, -0.04], [hx + 0.03, eje[1] - 0.02], [hx + 0.015, eje[1] + 0.03], [-hx - 0.015, eje[1] + 0.03]], 0.012, 1), 'z', z - 0.013, z + 0.013, 0.004, c.motor ? 'rin' : 'negro'));
  m.une(L.tubo([[0, 0, -0.12], [0, 0, 0.05]], 0.025, 8, 'negro')); m.une(caja([0, eje[1] + 0.05, 0.08], [0.15, 0.07, 0.05], 'negro', 0.015));
  if (c.faro === 'redondo') { const F = [0, eje[1] + 0.13, -0.06]; m.une(L.torno([[0, -0.12], [0.07, -0.09], [0.095, 0], [0.098, 0.03], [0.088, 0.032]], 14, 'negro').gira('z', Math.PI / 2).gira('x', -rake).mueve(...F)); m.une(L.torno([[0.088, 0.03], [0.06, 0.045], [0, 0.05]], 14, 'faro').gira('z', Math.PI / 2).gira('x', -rake).mueve(...F)); }
  if (c.faro === 'mascara') { const h = new Malla().une(casco([[0.13, 0.05, -0.10, 0.02, 0.6], [0.09, 0.115, -0.17, 0.09, 0.6], [0.02, 0.14, -0.15, 0.12, 0.7], [-0.03, 0.12, -0.10, 0.12, 0.8]], 'pintura')); h.une(caja([0.055, 0.112, -0.055], [0.075, 0.05, 0.03], 'faro', 0.006)).une(caja([-0.055, 0.112, -0.055], [0.075, 0.05, 0.03], 'faro', 0.006)).une(caja([0, 0.112, -0.105], [0.07, 0.05, 0.035], 'faro', 0.006)); m.une(h.gira('x', -rake).mueve(0, eje[1] + 0.05, -0.02)); }
  const rf = rD + 0.02, F = arco(eje[1], eje[2], c.pico ? rD + 0.03 : rf, c.salpD?.[0] ?? 2.75, c.salpD?.[1] ?? 0.95); m.une(L.barrido(F, sec(c.aD / 2 + 0.014), c.salpD?.[2] || 'pintura', { escalas: F.map((_, i) => [i === 7 ? 0.55 : i === 0 ? 0.8 : 1, 1]) }));
  const nodos = armaMoto({ cuerpo: cu, normalesCuerpo: N, manubrio: m, posManubrio: P, lanzamiento: rake, del: ruedaMoto({ r: rD, a: c.aD, rin: c.rinD, disco: c.disco ?? 0.14, dobleDisco: !!c.dosDiscos, rayos: c.rayos || 5, mr: c.mr || 'rin' }), tras: ruedaMoto({ r: rT, a: c.aT, rin: c.rinT, disco: 0.10, rayos: c.rayos || 5, mr: c.mr || 'rin' }), wb, rD, rT });
  return { nodos, info: { wb, via: [0, 0], r: [rD, rT], cm: 0.55, masa: c.masa, ojos: c.ojos || [0, -0.12, 1.38], manubrio: { pos: P, rake } } };
}
