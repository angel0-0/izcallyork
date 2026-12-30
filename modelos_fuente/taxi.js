// Taxi: sedán compacto cuadrado, blanco con franja y copete
import * as L from './lib.js';
import { coche, interiorCoche } from './coche.js';
const { Malla } = L;
export const colores = { pintura: [0.96, 0.96, 0.93], pintura2: [0.62, 0.08, 0.20] };
export default function taxi() {
  const y1 = 2.00, y0 = -2.16, wb = 2.43, g = 0.013;
  const cab = {
    bf: 0.09, br: 0.07, cr: 0.05, tf: 0.95, tr: 0.95,
    niveles: [
      { z: 0.84, f: 0.95, r: -1.50, w: 0.755 }, { z: 0.95, f: 0.81, r: -1.42, w: 0.75 }, { z: 1.14, f: 0.57, r: -1.24, w: 0.69 },
      { z: 1.315, f: 0.34, r: -1.06, w: 0.62 }, { z: 1.365, f: 0.24, r: -0.97, w: 0.57, arco: 0.010 }, { z: 1.395, f: 0.06, r: -0.80, w: 0.42, arco: 0.010 }, { z: 1.402, f: -0.12, r: -0.62, w: 0.2 }],
  };
  const tina = {
    y0, y1, n: 9, escalon: 0.012, hombro: 0.955,
    w: [[y0, 0.745], [-2.12, 0.785], [-1.9, 0.815], [-1.2, 0.83], [1.2, 0.83], [1.7, 0.815], [1.92, 0.785], [y1, 0.735]],
    zb: [[y0, 0.42], [-1.95, 0.33], [-1.2, 0.235], [1.4, 0.225], [1.8, 0.24], [y1, 0.29]],
    zt: [[y0, 0.955], [-2.05, 0.985], [-1.5, 0.995], [-1.0, 0.97], [0.6, 0.955], [1.0, 0.94], [1.5, 0.885], [1.85, 0.82], [y1, 0.745]],
    zs: [[y0, 0.915], [-2.05, 0.945], [-1.4, 0.95], [0, 0.915], [0.9, 0.895], [1.4, 0.855], [1.85, 0.79], [y1, 0.715]],
    zc: [[y0, 0.66], [0, 0.66], [1.5, 0.63], [y1, 0.58]],
  };
  const espejados = (p) => [p, L.espejo2(p)];
  const lados = L.ventanasLado(cab, { zb: 0.945, zt: 1.285, mf: 0.155, mr: 0.19, cortes: [-0.24, -0.98], pilar: 0.065, r: 0.025 }).slice(0, 2);
  const pD = L.redondea([[0.77, 0.89], [0.80, 0.60], [0.76, 0.28], [-0.24, 0.28], [-0.24, 0.94]], [0, 0.08, 0.04, 0, 0], 2);
  const pT = L.redondea([[-0.24, 0.28], [-0.76, 0.28], [-0.80, 0.50], [-0.95, 0.70], [-1.02, 0.92]], [0, 0.05, 0.1, 0.1, 0], 2);
  const faroP = L.redondea([[0.42, 0.575], [0.70, 0.575], [0.70, 0.70], [0.42, 0.70]], 0.015, 1), cuarto = L.redondea([[0.725, 0.575], [0.90, 0.575], [0.90, 0.70], [0.725, 0.70]], [0.01, 0, 0, 0.01], 1);
  const calaP = L.redondea([[0.40, 0.70], [0.90, 0.70], [0.90, 0.875], [0.40, 0.875]], [0.02, 0, 0, 0.02], 1);
  const parches = [];
  for (const q of espejados(faroP)) parches.push({ poly: q, eje: 'y', a: 1.70, b: 2.4, mat: 'faro', hundido: 0.004, borde: 0.015 });
  for (const q of espejados(cuarto)) parches.push({ poly: q, eje: 'y', a: 1.70, b: 2.4, mat: 'direccional', hundido: 0.003, borde: 0.010 });
  for (const q of espejados(calaP)) parches.push({ poly: q, eje: 'y', a: -1.97, b: -2.5, mat: 'calavera', hundido: 0.003, borde: 0.013 });
  for (const q of espejados(L.redondea([[0.57, 0.70], [0.90, 0.70], [0.90, 0.755], [0.57, 0.755]], [0.0, 0, 0, 0.0], 1))) parches.push({ poly: q, eje: 'y', a: -1.97, b: -2.5, mat: 'direccional', hundido: -0.001, borde: 0.003 });
  // franja lateral a lo largo de toda la carrocería
  for (const s of [1, -1]) parches.push({ poly: [[1.72, 0.735], [1.72, 0.80], [-1.88, 0.865], [-1.88, 0.735]], eje: 'x', a: s * 0.55, b: s * 1.1, mat: 'pintura2', hundido: 0.0005, borde: 0.006 });
  const parrilla = L.redondea([[-0.385, 0.70], [0.385, 0.70], [0.385, 0.575], [-0.385, 0.575]], 0.012, 1);
  return coche({
    wb, via: 1.44, r: 0.295, a: 0.185, tina, cabina: cab, holgura: 0.048,
    aleta: { ancho: 0.028, sale: 0.010, zmin: 0.27, bis: 0.012 },
    ranuras: () => [
      L.cinta(pD, g, 'x', -1.2, 1.2, false), L.cinta(pT, g, 'x', -1.2, 1.2, false),
      L.cinta([[-0.68, 0.84], [-0.665, 1.83], [0.665, 1.83], [0.68, 0.84]], g, 'z', 0.72, 1.5, false),
      L.cinta([[-0.66, -1.40], [0.66, -1.40], [0.66, -2.09], [-0.66, -2.09]], g, 'z', 0.88, 1.5), L.cinta([[-0.37, 0.99], [-0.37, 0.62]], g, 'y', -2.0, -2.5, false), L.cinta([[0.37, 0.99], [0.37, 0.62]], g, 'y', -2.0, -2.5, false),
      L.prisma(parrilla, 'y', 1.8, 2.4, 'negro'), L.prisma(L.redondea([[-0.45, 0.375], [0.45, 0.375], [0.42, 0.30], [-0.42, 0.30]], 0.015, 1), 'y', 1.75, 2.4, 'negro'),
    ],
    parches,
    vidrios: () => [
      ...lados.map((p) => ({ poly: p, eje: 'x', a: -1.2, b: 1.2 })),
      { poly: L.ventanaFrente(cab, { zb: 0.99, zt: 1.305, margen: 0.05, k: 0.95, r: 0.035 }), eje: 'y', a: 0.05, b: 1.4 },
      { poly: L.ventanaFrente(cab, { zb: 1.035, zt: 1.30, margen: 0.06, k: 0.95, r: 0.035 }), eje: 'y', a: -0.80, b: -1.9 }],
    hueco: { w: 0.66, lado: [[0.70, 0.30], [0.70, 0.76], [0.55, 0.93], [-1.25, 0.93], [-1.25, 0.70], [-0.82, 0.70], [-0.82, 0.30]] },
    volante: { pos: [-0.34, 0.32, 0.86], r: 0.18, incl: 0.45 },
    rueda: { rin: 0.195, estilo: 'copa' },
    extras: () => {
      const o = new Malla();
      o.une(interiorCoche({ yAs: -0.14, zAs: 0.33, xAs: 0.34, wAs: 0.47, alto: 0.54, yBanca: -0.88, zBanca: 0.38, wBanca: 1.10, tab: { y0: 0.40, y1: 0.66, z: 0.93, w: 0.64 } }));
      for (const z of [0.605, 0.6375, 0.67]) o.une(L.caja([0, 1.985, z], [0.75, 0.014, 0.010], 0, 'cromo', 'x'));
      // defensas negras envolventes
      const per = [[-0.05, -0.075], [0.03, -0.075], [0.045, -0.05], [0.045, 0.045], [0.03, 0.07], [-0.05, 0.07]].map(([a, b]) => [-a, b]).reverse();
      o.une(L.barrido([[-0.835, 1.74, 0.46], [-0.82, 1.90, 0.46], [-0.70, 2.03, 0.46], [0.70, 2.025, 0.46], [0.82, 1.90, 0.46], [0.835, 1.74, 0.46]].reverse(), per, 'negro'));
      o.une(L.barrido([[-0.835, -1.80, 0.52], [-0.82, -2.08, 0.52], [-0.72, -2.19, 0.52], [0.72, -2.19, 0.52], [0.82, -2.08, 0.52], [0.835, -1.80, 0.52]], per, 'negro'));
      o.une(L.placa(2.086, 0.46, 1, 0, 0.30, 0.12)); o.une(L.placa(-2.175, 0.77, -1));
      // copete
      o.une(L.prismaBisel(L.redondea([[-0.23, 1.415], [0.23, 1.415], [0.185, 1.565], [-0.185, 1.565]], 0.03, 1), 'y', -0.22, -0.40, 0.022, 'letrero', true)); o.une(L.caja([0, -0.31, 1.408], [0.52, 0.22, 0.026], 0.006, 'negro', 'x'));
      // "TAXI" con barras rectas, al frente y atrás
      const tr = (x0, z0, x1, z1) => [[x0, z0], [x1, z1]], u = 0.030, h = 0.072, zb = 1.452, letras = [
        [tr(-u, h, u, h), tr(0, 0, 0, h)], [tr(-u, 0, 0, h), tr(0, h, u, 0), tr(-u * 0.6, h * 0.34, u * 0.6, h * 0.34)], [tr(-u, 0, u, h), tr(-u, h, u, 0)], [tr(0, 0, 0, h)]], xs = [-0.112, -0.036, 0.042, 0.106];
      for (const s of [1, -1]) letras.forEach((le, i) => le.forEach(([[a, b], [c, d]]) => { const l = Math.hypot(c - a, d - b), px = -(d - b) / l * 0.0065, pz = (c - a) / l * 0.0065, X = (q) => s * -(xs[i] + q); o.une(L.prisma([[X(a + px), zb + b + pz], [X(c + px), zb + d + pz], [X(c - px), zb + d - pz], [X(a - px), zb + b - pz]], 'y', -0.31 + s * 0.085, -0.31 + s * 0.0925, 'negro').filtra((m, f, q) => L.vec.norm(q.normalCara(f))[1] * s > 0.9)); }));
      o.une(L.espejoLat([0.775, 0.60, 0.905], [0.15, 0.08, 0.11], 'negro', 0.04).conEspejo());
      for (const [y, z] of [[-0.10, 0.70], [-0.72, 0.70]]) o.une(L.manija(0.82, y, z, 'negro', 0.15).conEspejo());
      o.une(L.limpiador([-0.50, 0.80, 0.965], [0.0, 0.80, 0.995])); o.une(L.limpiador([0.04, 0.83, 0.965], [0.52, 0.73, 0.995]));
      o.une(L.tubo([[0.42, -2.0, 0.30], [0.42, -2.22, 0.29]], 0.026, 8, 'cromo'));
      return o;
    },
    cm: 0.50, masa: 1000, ojos: [-0.34, -0.14, 1.15],
  });
}
