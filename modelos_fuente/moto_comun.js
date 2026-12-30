// Piezas y armado comunes de motos: ruedas por los dos lados, sección ovalada, armado de nodos
import * as L from './lib.js';
const { Malla } = L;
// piel a lo largo de Y. est: [[y, medio ancho, z abajo, z arriba, (ancho relativo abajo), (altura del punto más ancho 0..1)], ...]
export function casco(est, m, fondo = null) {
  const an = est.map(([y, w, a, b, k = 0.5, c = 0.5]) => {
    const h = b - a, p = [[0, a], [w * k, a], [w * L.lerp(k, 1, 0.7), a + h * c * 0.45], [w, a + h * c], [w * 0.93, a + h * L.lerp(c, 1, 0.5)], [w * 0.62, b - h * 0.07], [0, b]];
    return [...p.map(([x, z]) => [x, y, z]), ...p.slice(1, -1).reverse().map(([x, z]) => [-x, y, z])];
  });
  return L.piel(an, (i, j) => (fondo && i >= 1 && i < est.length && (j === 0 || j === 11) ? fondo : m));
}
export function ruedaMoto({ r, a, rin, seg = 24, rayos = 5, disco = 0, dobleDisco = false, mr = 'rin', tapa = false }) {
  const h = a / 2, o = new Malla(), F = -Math.PI / 2, c = h * 0.62;
  o.une(L.torno([[rin * 0.98, -c], [r - a * 0.42, -h], [r - a * 0.13, -h * 0.62], [r, 0], [r - a * 0.13, h * 0.62], [r - a * 0.42, h], [rin * 0.98, c]], seg, 'llanta', F).filtra((m, f) => f.length < 6));
  // aro (abierto por dentro hacia el centro)
  o.une(L.torno([[rin * 0.98, -c], [rin * 0.84, -c * 0.7], [rin * 0.84, c * 0.7], [rin * 0.98, c]], seg, mr, F).filtra((m, f) => f.length < 6).conNormalFn((q) => (Math.abs(q[0]) > c * 0.75 ? [Math.sign(q[0]), 0, 0] : [0, -q[1], -q[2]])));
  if (tapa) o.une(L.torno([[rin * 0.85, -c * 0.4], [rin * 0.5, -c * 0.8], [0, -c * 0.8]], seg, mr, F).filtra((m, f) => f.length < 6).conNormal([-1, 0, 0])).une(L.torno([[rin * 0.85, c * 0.4], [rin * 0.5, c * 0.8], [0, c * 0.8]], seg, mr, F).filtra((m, f) => f.length < 6).conNormal([1, 0, 0]));
  else for (let i = 0; i < rayos; i++) { const w0 = 0.026, w1 = 0.017; o.une(L.prisma([[-w0, rin * 0.12], [w0, rin * 0.12], [w1, rin * 0.86], [-w1, rin * 0.86]], 'x', -c * 0.45, c * 0.45, mr).filtra((m, f, q) => Math.abs(L.vec.norm(q.normalCara(f))[2]) < 0.9).gira('x', i / rayos * 2 * Math.PI)); }
  o.une(L.torno([[0, -h * 0.85], [0.030, -h * 0.85], [0.040, -h * 0.4], [0.040, h * 0.4], [0.030, h * 0.85], [0, h * 0.85]], 10, 'negro'));
  for (const s of disco ? (dobleDisco ? [-1, 1] : [1]) : []) { const x = s * (h * 0.78); o.une(L.torno([[disco * 0.70, x - 0.003], [disco, x - 0.003], [disco, x + 0.003], [disco * 0.70, x + 0.003]], 18, 'cromo', F).filtra((m, f) => f.length < 6)); }
  return o;
}
export function armaMoto({ cuerpo, normalesCuerpo, manubrio, posManubrio, lanzamiento, del, tras, wb, rD, rT }) {
  const c = L.nodo('carroceria', cuerpo, [0, 0, 0], [0, 0, 0], null, { crudo: true, normales: normalesCuerpo });
  c['casco'] = cuerpo.f.length;
  const m = L.nodo('manubrio', manubrio, posManubrio, [lanzamiento, 0, 0], null, { angulo: 0.5 });
  const d = L.nodo('rueda_d', del, [0, wb / 2, rD], [0, 0, 0], null, { angulo: 0 }), t = L.nodo('rueda_t', tras, [0, -wb / 2, rT], [0, 0, 0], null, { angulo: 0 });
  return [c, m, d, t];
}
// pasa un punto del mundo al sistema del manubrio
export function aLocal(p, pos, rake) { const [x, y, z] = [p[0], p[1] - pos[1], p[2] - pos[2]], c = Math.cos(rake), s = Math.sin(rake); return [x, y * c + z * s, -y * s + z * c]; }
