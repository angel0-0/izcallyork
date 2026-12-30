// Motoneta genérica tipo italiano: escudo, piso plano, cofres redondos
import * as L from './lib.js';
import { casco, ruedaMoto, armaMoto, aLocal } from './moto_comun.js';
const { Malla } = L;
export const colores = { pintura: [0.35, 0.78, 0.72], interior: [0.48, 0.24, 0.12] };
export default function motoneta() {
  const wb = 1.27, r = 0.228, yd = wb / 2, yt = -wb / 2, rake = 0.31, P = [0, 0.405, 0.93], g = 0.009;
  const cuerpoT = casco([[0.02, 0.085, 0.31, 0.68, 0.7], [-0.07, 0.150, 0.27, 0.735, 0.7], [-0.25, 0.205, 0.225, 0.765, 0.6, 0.45], [-0.50, 0.228, 0.22, 0.775, 0.55, 0.42], [-0.72, 0.205, 0.30, 0.765, 0.55, 0.45], [-0.87, 0.145, 0.42, 0.735, 0.55, 0.5], [-0.945, 0.075, 0.52, 0.69, 0.6]], 'pintura', 'negro');
  const piso = L.prismaBisel(L.redondea([[-0.175, 0.44], [0.175, 0.44], [0.205, 0.20], [0.190, -0.12], [-0.190, -0.12], [-0.205, 0.20]], 0.04, 1), 'z', 0.225, 0.295, 0.014, 'pintura', true);
  // escudo: lámina curva
  const esc = [[0.235, 0.350, 0.165, 0.02], [0.36, 0.390, 0.212, 0.05], [0.55, 0.432, 0.232, 0.075], [0.74, 0.420, 0.215, 0.085], [0.90, 0.375, 0.165, 0.07], [0.955, 0.350, 0.11, 0.04]].map(([z, y, w, c]) => {
    const u = [-1, -0.6, 0, 0.6, 1], f = u.map((k) => [k * w, y - c * k * k, z]), a = u.slice().reverse().map((k) => [k * (w - 0.004), y - 0.034 - c * 0.85 * k * k, z]); return [...f, ...a]; });
  const escudo = L.piel(esc, 'pintura');
  // nariz: cubre la columna de dirección
  const quilla = L.piel([[0.56, 0.058], [0.62, 0.064], [0.70, 0.062], [0.84, 0.054], [0.945, 0.040]].map(([z, w]) => { const yc = 0.405 + (0.93 - z) * 0.32, ys = 0.36; return [[0, yc + 0.052, z], [w * 0.62, yc + 0.034, z], [w, yc - 0.02, z], [w, ys, z], [-w, ys, z], [-w, yc - 0.02, z], [-w * 0.62, yc + 0.034, z]]; }), 'pintura');
  const solido = (d) => L.sumaTodo([cuerpoT, piso, escudo, quilla].map((x) => (d ? x.encoge(d) : x.clon())));
  const esp = (p) => [p, L.espejo2(p)], parches = [{ poly: L.redondea(L.rect(-0.055, 0.585, 0.055, 0.665), 0.02, 1), eje: 'y', a: -0.80, b: -1.1, mat: 'calavera', hundido: -0.006, borde: 0.010 }];
  for (const q of esp(L.redondea([[0.095, 0.60], [0.150, 0.60], [0.140, 0.655], [0.095, 0.655]], 0.012, 1))) parches.push({ poly: q, eje: 'y', a: -0.78, b: -1.1, mat: 'direccional', hundido: -0.005, borde: 0.008 });
  for (const q of esp(L.redondea([[0.115, 0.76], [0.180, 0.745], [0.170, 0.80], [0.115, 0.81]], 0.012, 1))) parches.push({ poly: q, eje: 'y', a: 0.30, b: 0.6, mat: 'direccional', hundido: -0.005, borde: 0.008 });
  const cofre = L.redondea([[-0.10, 0.42], [-0.16, 0.62], [-0.42, 0.695], [-0.72, 0.66], [-0.86, 0.555], [-0.74, 0.40], [-0.50, 0.30], [-0.22, 0.30]], 0.09, 2);
  let cu = L.carroceria({
    solido, prof: 0.007, parches,
    ranuras: [
      L.cinta(cofre, g, 'x', 0.09, 0.4), L.cinta(cofre, g, 'x', -0.09, -0.4),
      ...[0, 1, 2].flatMap((i) => [1, -1].map((s) => L.prisma(L.redondea([[-0.20 - i * 0.05, 0.42], [-0.225 - i * 0.05, 0.42], [-0.235 - i * 0.05, 0.56], [-0.21 - i * 0.05, 0.56]], 0, 1), 'x', s * 0.1, s * 0.4, 'negro'))),
      ...[-0.10, -0.05, 0, 0.05, 0.10].map((x) => L.prisma(L.rect(x - 0.009, 0.045, x + 0.009, 0.31), 'z', 0.28, 0.40, 'negro')), // tiras de hule del piso
    ],
    pasos: [L.prisma(L.circulo(yt, r, r + 0.045, 22, r + 0.045, Math.PI / 22), 'x', -0.085, 0.085, 'negro'), L.prisma(L.circulo(yd, r + 0.01, r + 0.052, 22, r + 0.052, Math.PI / 22), 'x', -0.3, 0.3, 'negro')],
  });
  cu = L.limpia(cu, { angulo: 3, soldar: 0.0008 });
  const nor = L.normalesRef(cu, solido(0), { ang: 40, dist: 0.012 }), x = new Malla();
  // asiento de dos plazas con ribete
  x.une(casco([[0.0, 0.075, 0.735, 0.785, 0.8], [-0.08, 0.130, 0.745, 0.825, 0.8, 0.45], [-0.28, 0.150, 0.755, 0.845, 0.8, 0.45], [-0.40, 0.146, 0.76, 0.85, 0.8, 0.45], [-0.62, 0.142, 0.76, 0.87, 0.8, 0.45], [-0.76, 0.100, 0.755, 0.845, 0.8, 0.45]], 'interior'));
  x.une(L.barrido([[-0.152, -0.10, 0.765], [-0.158, -0.40, 0.772], [-0.150, -0.62, 0.774], [-0.10, -0.775, 0.772], [0.10, -0.775, 0.772], [0.150, -0.62, 0.774], [0.158, -0.40, 0.772], [0.152, -0.10, 0.765]], L.rect(-0.006, -0.008, 0.006, 0.008), 'cromo'));
  // parrilla trasera
  x.une(L.tubo(L.suave([[-0.09, -0.80, 0.74], [-0.10, -0.90, 0.80], [-0.09, -1.02, 0.81], [0.09, -1.02, 0.81], [0.10, -0.90, 0.80], [0.09, -0.80, 0.74]], 2), 0.010, 6, 'cromo')); for (const u of [-0.92, -0.97]) x.une(L.tubo([[-0.098, u, 0.803], [0.098, u, 0.803]], 0.007, 5, 'cromo'));
  // ribete del escudo
  x.une(L.barrido(esc.map((a) => a[4]).map(([a, b, c]) => [a + 0.002, b - 0.014, c]).concat(esc.map((a) => a[0]).reverse().map(([a, b, c]) => [a - 0.002, b - 0.014, c])), L.circulo(0, 0, 0.010, 5), 'cromo'));
  x.une(L.caja([0, 0, 0], [0.016, 0.012, 0.20], 0.004, 'cromo', 'z').gira('x', 0.31).mueve(0, 0.532, 0.70)); x.une(L.tubo([[0, 0.30, 0.66], [0, 0.25, 0.655], [0, 0.245, 0.68]], 0.007, 5, 'cromo'));
  // motor, basculante, escape y caballete
  x.une(L.caja([0.10, -0.42, 0.25], [0.10, 0.36, 0.14], 0.03, 'negro', 'y')); x.une(L.caja([-0.085, -0.45, 0.235], [0.045, 0.46, 0.09], 0.015, 'rin', 'y'));
  x.une(L.tubo([[0.14, -0.30, 0.17], [0.155, -0.44, 0.165], [0.160, -0.50, 0.165], [0.170, -0.80, 0.20], [0.170, -0.84, 0.205]], 0.048, 10, 'cromo', { escalas: [0.4, 0.4, 1, 1, 0.6] })); x.une(L.tubo([[0.170, -0.83, 0.204], [0.171, -0.93, 0.215]], 0.016, 6, 'negro'));
  x.une(L.barrido([[0.10, -0.16, 0.23], [0.13, -0.27, 0.075], [-0.13, -0.27, 0.075], [-0.10, -0.16, 0.23]], L.rect(-0.009, -0.009, 0.009, 0.009), 'negro'));
  x.une(L.placa(-0.925, 0.475, -1, -0.22, 0.20, 0.12)); x.une(L.caja([0, -0.885, 0.50], [0.10, 0.08, 0.10], 0, 'negro', 'x'));
  const ex = L.limpia(x, { angulo: 0.5, soldar: 0.0003 }), N = nor.concat(L.normales(ex, 40)); cu.une(ex);
  // --- manubrio
  const q = (a, b, c) => aLocal([a, b, c], P, rake), m = new Malla(), e = q(0, yd, r);
  // cabeza con faro redondo
  m.une(casco([[-0.075, 0.060, 0.045, 0.105, 0.7], [-0.03, 0.090, 0.02, 0.135, 0.7], [0.05, 0.095, 0.005, 0.150, 0.7], [0.115, 0.078, 0.012, 0.150, 0.7]], 'pintura').gira('x', -rake));
  m.une(L.torno([[0.070, -0.02], [0.080, 0.006], [0.064, 0.020]], 14, 'cromo').filtra((mm, f) => f.length < 6).une(L.torno([[0.064, 0.016], [0.040, 0.030], [0, 0.036]], 14, 'faro').filtra((mm, f) => f.length < 6).conNormal([1, 0, 0])).gira('z', Math.PI / 2).mueve(0, 0.118, 0.082).gira('x', -rake));
  m.une(L.prisma(L.circulo(0, 0.0, 0.040, 12), 'z', 0.135, 0.150, 'cromo', 'placa').gira('x', -rake + 0.25));
  for (const s of [1, -1]) {
    const G = (a, b, c) => { const cc = Math.cos(-rake), ss = Math.sin(-rake); return [a, b * cc - c * ss, b * ss + c * cc]; };
    m.une(L.tubo([G(s * 0.06, 0.02, 0.085), G(s * 0.18, -0.005, 0.105), G(s * 0.235, -0.030, 0.108)], 0.030, 8, 'pintura', { escalas: [1.35, 0.95, 0.75] })); m.une(L.tubo([G(s * 0.232, -0.028, 0.108), G(s * 0.345, -0.075, 0.105)], 0.0185, 8, 'negro'));
    m.une(L.barrido([G(s * 0.20, 0.028, 0.105), G(s * 0.25, 0.035, 0.100), G(s * 0.345, -0.015, 0.098)], L.rect(-0.006, -0.004, 0.006, 0.004), 'cromo'));
    m.une(L.tubo([G(s * 0.17, -0.01, 0.12), G(s * 0.225, -0.005, 0.26)], 0.006, 5, 'cromo')); const es = L.torno([[0.02, -0.022], [0.052, -0.002], [0.055, 0.008]], 12, 'cromo').gira('z', -Math.PI / 2).gira('x', -rake); const c = G(s * 0.235, -0.008, 0.29); m.une(es.mueve(...c));
  }
  // tubo de dirección y horquilla
  m.une(L.tubo([[0, 0, 0.02], [0, 0, -0.42]], 0.028, 8, 'rin')); for (const s of [1, -1]) m.une(L.barrido([[s * 0.02, 0, -0.38], [s * 0.066, 0, -0.44], [s * 0.066, e[1], e[2] - 0.02]], L.rect(-0.010, -0.022, 0.010, 0.022), 'rin', { arriba: [0, 1, 0] }));
  // salpicadera delantera (gota), cortada por la rueda
  let sal = L.elipsoide([0, 0, 0], [1, 1, 1], 16, 8, 'pintura').mapea(([a, b, c]) => [a * 0.092 * (b < 0 ? 1 : 1 - 0.25 * b * b), b * (b < 0 ? 0.285 : 0.30), c * (c > 0 ? 0.300 : 0.20)]);
  sal = L.resta(sal, L.prisma(L.rect(-1, -1, 1, 0.02), 'y', -1, 1, 'negro')); sal = L.resta(sal, L.prisma(L.circulo(0, 0, r + 0.032, 22, r + 0.032, Math.PI / 22), 'x', -0.066, 0.066, 'negro'));
  m.une(sal.gira('x', -rake).mueve(0, e[1], e[2]));
  const nodos = armaMoto({ cuerpo: cu, normalesCuerpo: N, manubrio: m, posManubrio: P, lanzamiento: rake, del: ruedaMoto({ r, a: 0.100, rin: 0.150, seg: 22, tapa: true, mr: 'rin' }), tras: ruedaMoto({ r, a: 0.105, rin: 0.150, seg: 22, tapa: true, mr: 'rin' }), wb, rD: r, rT: r });
  return { nodos, info: { wb, via: [0, 0], r: [r, r], cm: 0.48, masa: 110, ojos: [0, -0.22, 1.45], manubrio: { pos: P, rake } } };
}
