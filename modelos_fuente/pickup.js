// Pickup genérica de cabina sencilla con caja
import * as L from './lib.js';
import { coche, interiorCoche } from './coche.js';
const { Malla } = L;
export const colores = { pintura: [0.78, 0.22, 0.10] };
export default function pickup() {
  const y1 = 2.50, y0 = -2.62, wb = 3.20, g = 0.015;
  const cab = {
    bf: 0.12, br: 0.05, cr: 0.05, tf: 0.93, tr: 0.97,
    niveles: [
      { z: 1.02, f: 1.10, r: -0.64, w: 0.86 }, { z: 1.16, f: 0.93, r: -0.63, w: 0.855 }, { z: 1.40, f: 0.66, r: -0.60, w: 0.80 },
      { z: 1.63, f: 0.40, r: -0.56, w: 0.735 }, { z: 1.705, f: 0.29, r: -0.51, w: 0.67, arco: 0.012 }, { z: 1.745, f: 0.13, r: -0.42, w: 0.50, arco: 0.012 }, { z: 1.755, f: 0.0, r: -0.30, w: 0.25 }],
  };
  const tina = {
    y0, y1, n: 10, escalon: 0.018, hombro: 0.95,
    extra: [-0.66], w: [[y0, 0.905], [-2.5, 0.93], [-1.6, 0.94], [-0.6, 0.93], [0.6, 0.93], [1.6, 0.955], [2.05, 0.94], [2.32, 0.87], [2.45, 0.76], [y1, 0.62]],
    zb: [[y0, 0.50], [-2.2, 0.42], [-1.0, 0.36], [1.5, 0.36], [2.2, 0.36], [y1, 0.40]],
    zt: [[y0, 1.125], [-0.7, 1.13], [0.7, 1.14], [1.1, 1.15], [1.7, 1.115], [2.2, 1.055], [2.42, 0.99], [y1, 0.90]],
    zs: [[y0, 1.10], [-0.7, 1.10], [0.6, 1.10], [1.1, 1.095], [1.7, 1.055], [2.2, 0.985], [2.42, 0.91], [y1, 0.83]],
    zc: [[y0, 0.80], [1.6, 0.80], [2.3, 0.74], [y1, 0.70]],
  };
  const espejados = (p) => [p, L.espejo2(p)];
  const lados = L.ventanasLado(cab, { zb: 1.165, zt: 1.60, mf: 0.19, mr: 0.10, r: 0.04 });
  const pD = L.redondea([[0.92, 1.09], [0.97, 0.80], [0.93, 0.42], [-0.46, 0.42], [-0.50, 1.12]], [0, 0.1, 0.06, 0.06, 0], 2);
  const faroP = L.redondea([[0.56, 0.735], [0.97, 0.755], [0.97, 0.93], [0.56, 0.905]], [0.03, 0, 0, 0.03], 2);
  const parches = [];
  for (const q of espejados(faroP)) parches.push({ poly: q, eje: 'y', a: 2.14, b: 2.8, mat: 'faro', hundido: 0.004, borde: 0.020 });
  for (const q of espejados(L.redondea([[0.60, 0.685], [0.97, 0.70], [0.97, 0.73], [0.60, 0.71]], [0.01, 0, 0, 0.01], 1))) parches.push({ poly: q, eje: 'y', a: 2.10, b: 2.8, mat: 'direccional', hundido: 0.004, borde: 0.004 });
  for (const q of espejados(L.redondea([[0.76, 0.70], [1.0, 0.70], [1.0, 1.04], [0.76, 1.04]], [0.02, 0, 0, 0.02], 1))) parches.push({ poly: q, eje: 'y', a: -2.50, b: -2.9, mat: 'calavera', hundido: 0.003, borde: 0.014 });
  for (const q of espejados(L.redondea([[0.78, 0.82], [1.0, 0.82], [1.0, 0.90], [0.78, 0.90]], [0.01, 0, 0, 0.01], 1))) parches.push({ poly: q, eje: 'y', a: -2.50, b: -2.9, mat: 'direccional', hundido: -0.002, borde: 0.004 });
  const parrilla = L.redondea([[-0.50, 0.90], [0.50, 0.90], [0.50, 0.70], [0.42, 0.665], [-0.42, 0.665], [-0.50, 0.70]], 0.03, 1);
  const toma = L.redondea([[-0.46, 0.535], [0.46, 0.535], [0.40, 0.43], [-0.40, 0.43]], 0.02, 1);
  return coche({
    wb, via: 1.62, r: 0.385, a: 0.255, tina, cabina: cab, holgura: 0.062, aletaMat: 'negro',
    aleta: { ancho: 0.055, sale: 0.028, zmin: 0.44, bis: 0.020 },
    ranuras: () => [
      L.cinta(pD, g, 'x', -1.2, 1.2, false),
      L.cinta([[-0.70, 0.3], [-0.70, 1.3]], 0.030, 'x', -1.2, 1.2, false), // separación cabina-caja
      L.cinta([[-0.74, 0.98], [-0.72, 1.7], [-0.60, 2.33], [0.60, 2.33], [0.72, 1.7], [0.74, 0.98]], g, 'z', 0.94, 1.6, false),
      L.cinta(L.redondea([[-0.72, 1.3], [-0.72, 0.62], [0.72, 0.62], [0.72, 1.3]], [0, 0.02, 0.02, 0], 1), g, 'y', -2.4, -2.9, false),
      L.cinta([[-0.95, 1.0], [-2.45, 1.0]], g, 'x', -1.2, 1.2, false),
      L.prisma(parrilla, 'y', 2.2, 2.9, 'negro'), L.prisma(toma, 'y', 2.2, 2.9, 'negro'),
      L.cinta(L.redondea(L.rect(-1.10, 0.86, -0.92, 0.97), 0.03, 1), 0.011, 'x', -0.3, -1.2),
    ],
    parches,
    vidrios: () => [
      ...lados.map((p) => ({ poly: p, eje: 'x', a: -1.2, b: 1.2 })),
      { poly: L.ventanaFrente(cab, { zb: 1.205, zt: 1.625, margen: 0.06, panza: 0.02 }), eje: 'y', a: 0.15, b: 1.6 },
      { poly: L.ventanaFrente(cab, { zb: 1.22, zt: 1.60, margen: 0.10, k: 0.95 }), eje: 'y', a: -0.40, b: -0.8 }],
    hueco: { w: 0.78, df: 0.07, dr: 0.03, grueso: 0.05, lado: [[0.86, 0.46], [0.86, 0.95], [0.68, 1.12], [-0.57, 1.12], [-0.57, 0.46]] },
    cortes: () => [L.prisma(L.redondea([[-0.77, -0.80], [0.77, -0.80], [0.77, -2.55], [-0.77, -2.55]], 0.02, 1), 'z', 0.86, 1.5, 'negro')],
    volante: { pos: [-0.40, 0.36, 1.10], r: 0.20, incl: 0.45 },
    rueda: { rin: 0.245, estilo: 'rayos', rayos: 6 },
    extras: () => {
      const o = new Malla();
      o.une(interiorCoche({ yAs: -0.13, zAs: 0.56, xAs: 0.40, wAs: 0.56, alto: 0.58, banca: false, tab: { y0: 0.42, y1: 0.76, z: 1.12, w: 0.76, h: 0.32 } }));
      // parrilla: dos barras y marco
      for (const z of [0.745, 0.82]) o.une(L.barrido([[-0.50, 2.40, z], [-0.30, 2.475, z], [0.30, 2.475, z], [0.50, 2.40, z]], L.rect(-0.016, -0.014, 0.016, 0.014), 'cromo'));
      // defensas
      o.une(L.barrido([[-0.955, 2.20, 0.60], [-0.86, 2.41, 0.60], [-0.60, 2.535, 0.60], [0.60, 2.535, 0.60], [0.86, 2.41, 0.60], [0.955, 2.20, 0.60]].reverse(), [[-0.05, -0.065], [0.02, -0.065], [0.045, -0.035], [0.045, 0.035], [0.02, 0.065], [-0.05, 0.065]].map(([a, b]) => [-a, b]).reverse(), 'cromo'));
      o.une(L.barrido([[-0.95, -2.46, 0.58], [-0.93, -2.70, 0.58], [0.93, -2.70, 0.58], [0.95, -2.46, 0.58]], [[-0.05, -0.075], [0.04, -0.075], [0.055, -0.05], [0.055, 0.05], [0.04, 0.075], [-0.05, 0.075]].map(([a, b]) => [-a, b]).reverse(), 'cromo'));
      o.une(L.caja([0, -2.70, 0.665], [0.90, 0.12, 0.012], 0, 'negro', 'x'));
      o.une(L.placa(2.59, 0.60, 1, 0, 0.32, 0.13)); o.une(L.placa(-2.765, 0.58, -1, 0, 0.32, 0.13));
      // caja: pasamanos y pasos de rueda
      for (const s of [1, -1]) { o.une(L.caja([s * 0.84, -1.66, 1.135], [0.12, 1.84, 0.035], 0.010, 'negro', 'y')); o.une(L.caja([s * 0.69, -1.60, 0.95], [0.18, 0.86, 0.22], 0.04, 'negro', 'x')); }
      o.une(L.caja([0, -2.60, 1.135], [1.60, 0.07, 0.03], 0.008, 'negro', 'x')); o.une(L.caja([0, -2.625, 1.03], [0.22, 0.025, 0.05], 0.01, 'negro', 'x'));
      // barra antivuelco
      o.une(L.tubo([[-0.70, -0.90, 0.88], [-0.70, -0.88, 1.60], [-0.58, -0.88, 1.74], [0.58, -0.88, 1.74], [0.70, -0.88, 1.60], [0.70, -0.90, 0.88]], 0.036, 8, 'negro')); for (const s of [1, -1]) o.une(L.tubo([[s * 0.70, -0.89, 1.55], [s * 0.70, -1.75, 0.90]], 0.030, 6, 'negro'));
      for (const x of [-0.36, 0.36]) o.une(L.torno([[0.085, -0.05], [0.10, 0.0], [0.10, 0.02]], 12, 'negro').filtra((m, f) => f.length < 6 || true).une(L.torno([[0.088, 0.021], [0, 0.032]], 12, 'faro').filtra((m, f) => f.length < 6).conNormal([1, 0, 0])).gira('z', Math.PI / 2).mueve(x, -0.84, 1.865));
      // estribos, espejos, manijas
      o.une(L.prismaBisel([[0.80, 0.98], [1.00, 0.94], [1.00, -0.62], [0.80, -0.66]], 'z', 0.33, 0.385, 0.012, 'negro').conEspejo());
      o.une(L.espejoLat([0.88, 0.72, 1.14], [0.19, 0.10, 0.20], 'negro', 0.07).conEspejo()); o.une(L.manija(0.925, -0.34, 0.985, 'cromo', 0.18).conEspejo());
      o.une(L.limpiador([-0.60, 0.92, 1.185], [-0.02, 0.92, 1.215])); o.une(L.limpiador([0.04, 0.965, 1.185], [0.62, 0.84, 1.215]));
      o.une(L.tubo([[0.62, -2.3, 0.44], [0.62, -2.68, 0.42]], 0.036, 8, 'cromo'));
      return o;
    },
    cm: 0.70, masa: 1900, ojos: [-0.40, -0.12, 1.45],
  });
}
