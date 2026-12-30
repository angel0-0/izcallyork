// Camioneta SUV genérica de cuatro puertas
import * as L from './lib.js';
import { coche, interiorCoche } from './coche.js';
const { Malla } = L;
export const colores = { pintura: [0.20, 0.26, 0.36] };
export default function suv() {
  const y1 = 2.26, y0 = -2.34, wb = 2.74, g = 0.014;
  const cab = {
    bf: 0.13, br: 0.10, cr: 0.06, tf: 0.92, tr: 0.92,
    niveles: [
      { z: 0.98, f: 1.10, r: -2.26, w: 0.86 }, { z: 1.12, f: 0.93, r: -2.22, w: 0.855 }, { z: 1.36, f: 0.62, r: -2.10, w: 0.80 },
      { z: 1.585, f: 0.33, r: -1.95, w: 0.735 }, { z: 1.665, f: 0.20, r: -1.87, w: 0.665, arco: 0.018 }, { z: 1.705, f: 0.02, r: -1.72, w: 0.50, arco: 0.018 }, { z: 1.715, f: -0.25, r: -1.45, w: 0.25 }],
  };
  const tina = {
    y0, y1, n: 9, escalon: 0.02, hombro: 0.945,
    w: [[y0, 0.82], [-2.28, 0.875], [-2.1, 0.91], [-1.37, 0.935], [-0.6, 0.915], [0.6, 0.915], [1.37, 0.935], [1.85, 0.905], [2.10, 0.84], [2.21, 0.75], [y1, 0.62]],
    zb: [[y0, 0.44], [-2.0, 0.35], [-1.3, 0.29], [1.6, 0.29], [2.1, 0.31], [y1, 0.36]],
    zt: [[y0, 1.05], [-2.2, 1.09], [-1.0, 1.10], [0.7, 1.095], [1.05, 1.09], [1.6, 1.04], [2.0, 0.965], [2.18, 0.89], [y1, 0.80]],
    zs: [[y0, 1.00], [-2.1, 1.06], [-1.2, 1.065], [0.4, 1.045], [1.0, 1.03], [1.6, 0.98], [2.0, 0.90], [2.18, 0.82], [y1, 0.73]],
    zc: [[y0, 0.76], [-1.4, 0.80], [0.5, 0.76], [1.6, 0.74], [2.1, 0.66], [y1, 0.60]],
  };
  const espejados = (p) => [p, L.espejo2(p)];
  const lados = L.ventanasLado(cab, { zb: 1.115, zt: 1.555, mf: 0.20, mr: 0.19, cortes: [-0.34, -1.28], pilar: 0.08, r: 0.045 });
  const pD = L.redondea([[0.88, 1.02], [0.93, 0.72], [0.86, 0.35], [-0.34, 0.35], [-0.34, 1.10]], [0, 0.1, 0.05, 0, 0], 2);
  const pT = L.redondea([[-0.34, 0.35], [-0.88, 0.35], [-0.93, 0.58], [-1.10, 0.82], [-1.27, 1.07]], [0, 0.05, 0.1, 0.1, 0], 2);
  const faroP = L.redondea([[0.45, 0.715], [0.96, 0.745], [0.96, 0.865], [0.78, 0.855], [0.50, 0.81]], [0.03, 0, 0, 0.05, 0.03], 2);
  const calaP = L.redondea([[0.62, 0.80], [0.97, 0.80], [0.97, 1.02], [0.80, 1.045], [0.66, 0.96]], [0.03, 0, 0, 0.02, 0.04], 2);
  const parches = [];
  for (const q of espejados(faroP)) parches.push({ poly: q, eje: 'y', a: 1.80, b: 2.6, mat: 'faro', hundido: 0.004, borde: 0.017 });
  for (const q of espejados(calaP)) parches.push({ poly: q, eje: 'y', a: -2.05, b: -2.7, mat: 'calavera', hundido: 0.003, borde: 0.014 });
  for (const q of espejados(L.redondea([[0.64, 0.745], [0.97, 0.745], [0.97, 0.785], [0.64, 0.785]], [0.01, 0, 0, 0.01], 1))) parches.push({ poly: q, eje: 'y', a: -2.05, b: -2.7, mat: 'direccional', hundido: 0.003, borde: 0.006 });
  for (const q of espejados(L.redondea([[0.58, 0.45], [0.76, 0.46], [0.76, 0.53], [0.60, 0.53]], 0.02, 1))) parches.push({ poly: q, eje: 'y', a: 1.85, b: 2.6, mat: 'direccional', hundido: 0.005, borde: 0.018 });
  const parrilla = L.redondea([[-0.38, 0.815], [0.38, 0.815], [0.34, 0.60], [0.26, 0.56], [-0.26, 0.56], [-0.34, 0.60]], 0.03, 1);
  const toma = L.redondea([[-0.50, 0.485], [0.50, 0.485], [0.56, 0.38], [-0.56, 0.38]], 0.02, 1);
  return coche({
    wb, via: 1.60, r: 0.365, a: 0.245, tina, cabina: cab, holgura: 0.056, aletaMat: 'negro',
    aleta: { ancho: 0.050, sale: 0.018, zmin: 0.36, bis: 0.018 },
    ranuras: () => [
      L.cinta(pD, g, 'x', -1.2, 1.2, false), L.cinta(pT, g, 'x', -1.2, 1.2, false),
      L.cinta([[-0.73, 0.92], [-0.70, 1.6], [-0.60, 2.03], [0.60, 2.03], [0.70, 1.6], [0.73, 0.92]], g, 'z', 0.86, 1.6, false),
      L.cinta(L.redondea([[-0.58, 1.62], [-0.60, 0.62], [0.60, 0.62], [0.58, 1.62]], [0, 0.04, 0.04, 0], 2), g, 'y', -1.85, -2.7, false),
      L.prisma(parrilla, 'y', 2.0, 2.7, 'negro'), L.prisma(toma, 'y', 1.95, 2.7, 'negro'),
    ],
    parches,
    vidrios: () => [
      ...lados.map((p) => ({ poly: p, eje: 'x', a: -1.2, b: 1.2 })),
      { poly: L.ventanaFrente(cab, { zb: 1.155, zt: 1.58, margen: 0.06, panza: 0.02 }), eje: 'y', a: 0.05, b: 1.6 },
      { poly: L.ventanaFrente(cab, { zb: 1.16, zt: 1.555, margen: 0.08, k: 0.93 }), eje: 'y', a: -1.75, b: -2.6 }],
    hueco: { w: 0.76, df: 0.07, dr: 0.04, grueso: 0.05, lado: [[0.80, 0.38], [0.80, 0.90], [0.64, 1.07], [-2.10, 1.07], [-2.10, 0.86], [-0.92, 0.86], [-0.92, 0.38]] },
    volante: { pos: [-0.39, 0.36, 1.03], r: 0.19, incl: 0.45 },
    rueda: { rin: 0.245, estilo: 'rayos', rayos: 5 },
    extras: () => {
      const o = new Malla();
      o.une(interiorCoche({ yAs: -0.18, zAs: 0.50, xAs: 0.39, wAs: 0.53, alto: 0.60, yBanca: -0.98, zBanca: 0.56, wBanca: 1.22, tab: { y0: 0.42, y1: 0.72, z: 1.07, w: 0.74, h: 0.30 } }));
      for (const z of [0.62, 0.69, 0.76]) { const w = 0.36; o.une(L.barrido([[-w, 2.185, z], [-w * 0.55, 2.245, z], [w * 0.55, 2.245, z], [w, 2.185, z]], L.rect(-0.014, -0.010, 0.014, 0.010), 'cromo')); }
      // protección inferior
      o.une(L.barrido([[-0.52, 2.19, 0.355], [-0.36, 2.245, 0.355], [0.36, 2.245, 0.355], [0.52, 2.19, 0.355]], L.rect(-0.02, -0.022, 0.02, 0.022), 'cromo'));
      o.une(L.barrido([[-0.86, -2.20, 0.50], [-0.80, -2.345, 0.50], [0.80, -2.345, 0.50], [0.86, -2.20, 0.50]], L.rect(-0.025, -0.075, 0.025, 0.075), 'negro'));
      // barras del techo y alerón
      for (const s of [1, -1]) o.une(L.barrido([[s * 0.625, -0.02, 1.655], [s * 0.625, -0.14, 1.735], [s * 0.625, -1.52, 1.735], [s * 0.625, -1.66, 1.655]], L.rect(-0.017, -0.013, 0.017, 0.013), 'cromo'));
      o.une(L.prismaBisel([[-1.78, 1.62], [-1.78, 1.690], [-2.05, 1.668], [-2.05, 1.640]], 'x', -0.60, 0.60, 0.012, 'pintura', true));
      o.une(L.placa(2.272, 0.525, 1, 0, 0.30, 0.13)); o.une(L.placa(-2.352, 0.86, -1, 0, 0.32, 0.15)); o.une(L.caja([0, -2.35, 0.965], [0.50, 0.03, 0.035], 0.01, 'cromo', 'x'));
      o.une(L.espejoLat([0.87, 0.70, 1.09], [0.18, 0.10, 0.15], 'pintura', 0.05).conEspejo());
      for (const [y, z] of [[-0.18, 0.945], [-1.02, 0.96]]) o.une(L.manija(0.905, y, z, 'cromo', 0.17).conEspejo());
      o.une(L.limpiador([-0.58, 0.93, 1.135], [0.0, 0.92, 1.165])); o.une(L.limpiador([0.05, 0.97, 1.135], [0.62, 0.84, 1.165])); o.une(L.limpiador([-0.02, -2.245, 1.145], [0.36, -2.235, 1.165]));
      o.une(L.tubo([[0.55, -2.1, 0.40], [0.55, -2.37, 0.39]], 0.034, 8, 'cromo').conEspejo());
      return o;
    },
    cm: 0.68, masa: 1700, ojos: [-0.39, -0.18, 1.38],
  });
}
