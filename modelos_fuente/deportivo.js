// Deportivo genérico: cofre largo, caderas anchas, alerón
import * as L from './lib.js';
import { coche, interiorCoche } from './coche.js';
const { Malla } = L;
export default function deportivo() {
  const y1 = 2.23, y0 = -2.19, wb = 2.62, g = 0.013;
  const cab = {
    bf: 0.16, br: 0.14, cr: 0.05, tf: 0.92, tr: 0.86,
    niveles: [
      { z: 0.70, f: 0.98, r: -1.80, w: 0.745 }, { z: 0.82, f: 0.74, r: -1.64, w: 0.74 }, { z: 0.99, f: 0.35, r: -1.27, w: 0.675 },
      { z: 1.115, f: 0.04, r: -0.92, w: 0.585 }, { z: 1.16, f: -0.08, r: -0.76, w: 0.51, arco: 0.012 }, { z: 1.19, f: -0.22, r: -0.60, w: 0.37, arco: 0.012 }, { z: 1.198, f: -0.32, r: -0.48, w: 0.18 }],
  };
  const tina = {
    y0, y1, n: 10, escalon: [[y0, 0.012], [-1.2, 0.03], [0.8, 0.03], [1.6, 0.01], [y1, 0.005]], hombro: 0.925,
    w: [[y0, 0.80], [-2.12, 0.895], [-1.9, 0.955], [-1.31, 0.99], [-0.65, 0.905], [0.2, 0.885], [0.8, 0.91], [1.31, 0.968], [1.72, 0.93], [2.0, 0.84], [2.15, 0.69], [y1, 0.50]],
    zb: [[y0, 0.32], [-1.95, 0.22], [-1.3, 0.14], [1.9, 0.14], [y1, 0.17]],
    zt: [[y0, 0.86], [-2.12, 0.91], [-1.75, 0.925], [-1.0, 0.88], [0.5, 0.81], [1.0, 0.765], [1.5, 0.695], [1.9, 0.60], [2.12, 0.525], [y1, 0.47]],
    zs: [[y0, 0.80], [-1.95, 0.87], [-1.31, 0.885], [-0.6, 0.80], [0.3, 0.75], [0.9, 0.752], [1.31, 0.772], [1.7, 0.71], [2.0, 0.59], [y1, 0.445]],
    zc: [[y0, 0.56], [-1.3, 0.60], [0, 0.50], [1.3, 0.50], [2.0, 0.40], [y1, 0.34]],
  };
  const espejados = (p) => [p, L.espejo2(p)];
  const lados = L.ventanasLado(cab, { zb: 0.805, zt: 1.085, mf: 0.24, mr: 0.50, cortes: [-0.60], pilar: 0.06, r: 0.03, incl: -0.10 });
  lados[1] = L.redondea([[-0.655, 0.84], [-0.68, 1.065], [-0.82, 1.03], [-1.09, 0.90]], [0.02, 0.03, 0.03, 0.02], 2);
  const pD = L.redondea([[0.74, 0.745], [0.80, 0.50], [0.72, 0.19], [-0.48, 0.19], [-0.58, 0.42], [-0.62, 0.79]], [0, 0.1, 0.06, 0.08, 0.15, 0], 2);
  const faroP = L.redondea([[0.46, 0.505], [0.98, 0.60], [0.98, 0.70], [0.86, 0.665], [0.56, 0.575]], [0.03, 0, 0, 0.05, 0.03], 2);
  const calaP = L.redondea([[0.30, 0.70], [1.0, 0.685], [1.0, 0.79], [0.34, 0.775]], [0.03, 0, 0, 0.03], 2);
  const parches = [];
  for (const q of espejados(faroP)) parches.push({ poly: q, eje: 'y', a: 1.62, b: 2.6, mat: 'faro', hundido: 0.004, borde: 0.018 });
  for (const q of espejados(calaP)) parches.push({ poly: q, eje: 'y', a: -1.88, b: -2.6, mat: 'calavera', hundido: 0.004, borde: 0.018 });
  for (const q of espejados(L.redondea([[0.64, 0.60], [0.88, 0.60], [0.88, 0.635], [0.65, 0.635]], 0.01, 1))) parches.push({ poly: q, eje: 'y', a: -1.88, b: -2.6, mat: 'direccional', hundido: 0.003, borde: 0.010 });
  for (const q of espejados(L.redondea([[0.62, 0.40], [0.80, 0.42], [0.80, 0.455], [0.63, 0.435]], 0.01, 1))) parches.push({ poly: q, eje: 'y', a: 1.6, b: 2.6, mat: 'direccional', hundido: 0.004, borde: 0.010 });
  const boca = L.redondea([[-0.36, 0.415], [0.36, 0.415], [0.47, 0.20], [-0.47, 0.20]], 0.04, 2);
  const bocaL = L.redondea([[0.56, 0.355], [0.80, 0.375], [0.84, 0.22], [0.60, 0.205]], 0.03, 2);
  const difusor = L.redondea([[-0.52, 0.42], [0.52, 0.42], [0.62, 0.20], [-0.62, 0.20]], [0.03, 0.03, 0, 0], 2);
  return coche({
    wb, via: 1.66, viaT: 1.65, r: 0.335, a: 0.245, rT: 0.35, aT: 0.29, tina, cabina: cab, holgura: 0.045,
    aleta: { ancho: 0.036, sale: 0.012, zmin: 0.20, bis: 0.016 },
    ranuras: () => [
      L.cinta(pD, g, 'x', -1.2, 1.2, false),
      L.cinta([[-0.60, 0.82], [-0.60, 1.93], [-0.42, 2.03], [0.42, 2.03], [0.60, 1.93], [0.60, 0.82]], g, 'z', 0.42, 1.5, false),
      L.cinta(L.redondea([[-0.60, -1.72], [-0.64, -2.09], [0.64, -2.09], [0.60, -1.72]], [0, 0.05, 0.05, 0], 2), g, 'z', 0.80, 1.5),
      L.cinta([[-0.95, 0.52], [0.95, 0.52]], g, 'y', -1.95, -2.6, false),
      ...espejados(L.redondea([[0.16, 1.42], [0.42, 1.34], [0.40, 1.20], [0.18, 1.28]], 0.02, 1)).map((p) => L.prisma(p, 'z', 0.5, 1.5, 'negro')),
      L.prisma(boca, 'y', 1.8, 2.6, 'negro'), L.prisma(difusor, 'y', -1.9, -2.6, 'negro'), ...espejados(bocaL).map((p) => L.prisma(p, 'y', 1.7, 2.6, 'negro')),
    ],
    parches,
    vidrios: () => [
      ...lados.map((p) => ({ poly: p, eje: 'x', a: -1.2, b: 1.2 })),
      { poly: L.ventanaFrente(cab, { zb: 0.862, zt: 1.11, margen: 0.055, k: 0.92, panza: 0.02 }), eje: 'y', a: -0.10, b: 1.6 },
      { poly: L.ventanaFrente(cab, { zb: 0.955, zt: 1.11, margen: 0.09, k: 0.88 }), eje: 'y', a: -0.80, b: -2.0 }],
    hueco: { w: 0.67, niveles: [{ z: 0.77, f: 0.76, r: -1.45, w: 0.735 }, 3, 5], lado: [[0.62, 0.22], [0.62, 0.62], [0.48, 0.80], [-0.76, 0.80], [-0.76, 0.22]] },
    // tomas de aire laterales, hondas
    cortes: () => { const p = L.prisma(L.redondea([[-0.70, 0.64], [-0.93, 0.70], [-0.90, 0.40], [-0.74, 0.34]], 0.03, 1), 'x', 0.80, 1.3, 'negro'); return [p, p.espejo()]; },
    volante: { pos: [-0.36, 0.16, 0.74], r: 0.165, incl: 0.30 },
    rueda: { rin: 0.25, estilo: 'rayos', rayos: 5 }, ruedaT: { rin: 0.262 },
    extras: () => {
      const o = new Malla();
      o.une(interiorCoche({ yAs: -0.34, zAs: 0.20, xAs: 0.36, wAs: 0.50, alto: 0.50, banca: false, tab: { y0: 0.24, y1: 0.55, z: 0.80, w: 0.64 } }));
      for (const z of [0.265, 0.335]) { const w = L.lerp(0.46, 0.38, (z - 0.2) / 0.215); o.une(L.barrido([[-w, 2.13, z], [-w * 0.55, 2.205, z], [w * 0.55, 2.205, z], [w, 2.13, z]], L.rect(-0.01, -0.007, 0.01, 0.007), 'cromo')); }
      // labio delantero, estribos y aletas del difusor
      o.une(L.prisma([[-0.92, 1.80], [-0.86, 2.06], [-0.55, 2.24], [0, 2.285], [0.55, 2.24], [0.86, 2.06], [0.92, 1.80]], 'z', 0.115, 0.145, 'negro'));
      const est = L.prisma([[0.80, 0.82], [0.935, 0.80], [0.955, -0.80], [0.80, -0.82]], 'z', 0.12, 0.195, 'negro'); o.une(est.conEspejo());
      for (const x of [-0.33, -0.11, 0.11, 0.33]) o.une(L.prisma([[-2.08, 0.18], [-2.235, 0.20], [-2.20, 0.36], [-2.08, 0.38]], 'x', x - 0.01, x + 0.01, 'negro'));
      o.une(L.torno([[0.050, 0.03], [0.050, 0], [0.064, 0], [0.064, 0.20]], 12, 'cromo').filtra((m, f) => f.length < 6).une(L.torno([[0, 0.03], [0.05, 0.03]], 12, 'negro').filtra((m, f) => f.length < 6).conNormal([-1, 0, 0])).gira('z', Math.PI / 2).mueve(0.46, -2.255, 0.345).conEspejo());
      // alerón
      const ala = [[-0.17, 0.0], [-0.12, 0.028], [0.03, 0.022], [0.15, -0.012], [0.03, -0.006], [-0.10, 0.0]];
      o.une(L.barrido([[-0.88, -2.02, 1.155], [-0.55, -2.02, 1.175], [0.55, -2.02, 1.175], [0.88, -2.02, 1.155]], ala, 'pintura', { arriba: [0, 0, 1] }).gira('z', 0).mapea((p) => p));
      const tapa = L.prismaBisel(L.redondea([[-1.86, 1.10], [-1.84, 1.17], [-2.20, 1.225], [-2.22, 1.08]], 0.02, 1), 'x', 0.875, 0.90, 0.006, 'pintura'); o.une(tapa.conEspejo());
      const pie = L.prisma([[-1.93, 0.88], [-1.98, 1.165], [-2.09, 1.17], [-2.06, 0.86]], 'x', 0.46, 0.49, 'negro'); o.une(pie.conEspejo());
      o.une(L.placa(2.245, 0.445, 1, 0, 0.30, 0.10)); o.une(L.placa(-2.205, 0.605, -1, 0, 0.32, 0.13));
      o.une(L.espejoLat([0.79, 0.50, 0.79], [0.16, 0.09, 0.10], 'pintura', 0.07).conEspejo());
      o.une(L.manija(0.885, -0.42, 0.665, 'negro', 0.16).conEspejo());
      o.une(L.limpiador([-0.50, 0.74, 0.85], [0.02, 0.76, 0.875])); o.une(L.limpiador([0.05, 0.82, 0.845], [0.52, 0.66, 0.875]));
      return o;
    },
    cm: 0.44, masa: 1450, ojos: [-0.36, -0.34, 0.98],
  });
}
export const colores = { pintura: [0.90, 0.13, 0.09] };
