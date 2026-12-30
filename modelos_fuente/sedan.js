// Sedán mediano genérico
import * as L from './lib.js';
import { coche, interiorCoche } from './coche.js';
const { Malla } = L;
export default function sedan() {
  const y1 = 2.20, y0 = -2.34, wb = 2.66;
  const cab = {
    bf: 0.13, br: 0.10, cr: 0.05,
    niveles: [
      { z: 0.84, f: 1.05, r: -1.72, w: 0.80 }, { z: 0.96, f: 0.86, r: -1.62, w: 0.795 }, { z: 1.17, f: 0.53, r: -1.36, w: 0.73 },
      { z: 1.375, f: 0.19, r: -1.08, w: 0.645 }, { z: 1.43, f: 0.07, r: -0.96, w: 0.58, arco: 0.015 }, { z: 1.462, f: -0.10, r: -0.80, w: 0.42, arco: 0.015 }, { z: 1.47, f: -0.25, r: -0.62, w: 0.2 }],
  };
  const tina = {
    y0, y1, n: 13,
    w: [[y0, 0.70], [-2.30, 0.785], [-2.18, 0.845], [-1.8, 0.875], [-1.33, 0.895], [-0.6, 0.88], [0.6, 0.88], [1.33, 0.895], [1.7, 0.872], [1.95, 0.825], [2.11, 0.75], [y1, 0.62]],
    zb: [[y0, 0.40], [-2.2, 0.33], [-1.8, 0.25], [-1.2, 0.21], [1.5, 0.20], [2.0, 0.215], [y1, 0.26]],
    zt: [[y0, 0.93], [-2.29, 1.005], [-2.15, 1.035], [-1.55, 1.045], [-1.0, 1.0], [0.6, 0.98], [1.0, 0.965], [1.5, 0.90], [1.9, 0.81], [2.1, 0.735], [y1, 0.665]],
    zs: [[y0, 0.86], [-2.25, 0.945], [-1.9, 0.965], [-1.2, 0.95], [0, 0.915], [0.9, 0.89], [1.4, 0.845], [1.8, 0.785], [2.05, 0.705], [y1, 0.62]],
    zc: [[y0, 0.66], [-1.9, 0.725], [0, 0.68], [1.5, 0.635], [2.0, 0.55], [y1, 0.50]],
  };
  const lados = L.ventanasLado(cab, { zb: 0.955, zt: 1.35, mf: 0.20, mr: 0.30, cortes: [-0.36], pilar: 0.075, r: 0.035 });
  // contornos de puertas (y,z)
  const pD = L.redondea([[0.80, 0.27], [0.86, 0.60], [0.80, 0.93], [0.20, 1.39], [-0.36, 1.40], [-0.36, 0.27]], [0.05, 0.1, 0.05, 0.06, 0, 0.04], 2);
  const pT = L.redondea([[-0.36, 0.27], [-0.36, 1.40], [-0.93, 1.385], [-1.14, 1.00], [-1.02, 0.72], [-0.90, 0.50], [-0.86, 0.27]], [0.04, 0, 0.06, 0.05, 0.08, 0.08, 0.04], 2);
  const cofre = [[-0.70, 1.02], [-0.655, 1.7], [-0.56, 1.99], [0.56, 1.99], [0.655, 1.7], [0.70, 1.02]];
  const cajuela = L.redondea([[-0.64, -1.56], [0.64, -1.56], [0.655, -2.30], [-0.655, -2.30]], [0.05, 0.05, 0, 0], 2);
  const cajuelaA = L.redondea([[-0.60, 1.1], [0.60, 1.1], [0.56, 0.62], [-0.56, 0.62]], [0, 0, 0.05, 0.05], 2);
  const g = 0.013;
  const faroP = L.redondea([[0.40, 0.555], [0.92, 0.60], [0.92, 0.735], [0.74, 0.725], [0.47, 0.66]], [0.03, 0, 0, 0.05, 0.03], 2);
  const calaP = L.redondea([[0.50, 0.755], [0.95, 0.735], [0.95, 0.90], [0.52, 0.875]], [0.03, 0, 0, 0.04], 2);
  const calaD = L.redondea([[0.50, 0.70], [0.95, 0.68], [0.95, 0.715], [0.50, 0.735]], [0.01, 0, 0, 0.01], 1);
  const par = [];
  for (const s of [1, -1]) {
    const q = (p) => (s > 0 ? p : L.espejo2(p));
    par.push({ poly: q(faroP), eje: 'y', a: 1.72, b: 2.6, mat: 'faro', hundido: 0.004, borde: 0.016 });
    par.push({ poly: q(calaP), eje: 'y', a: -2.02, b: -2.6, mat: 'calavera', hundido: 0.002, borde: 0.013 });
    par.push({ poly: q(calaD), eje: 'y', a: -2.02, b: -2.6, mat: 'direccional', hundido: 0.002, borde: 0.004 });
    par.push({ poly: q(L.redondea([[0.58, 0.315], [0.76, 0.33], [0.76, 0.40], [0.60, 0.40]], 0.02, 2)), eje: 'y', a: 1.8, b: 2.6, mat: 'direccional', hundido: 0.006, borde: 0.02 });
  }
  const parrilla = L.redondea([[-0.36, 0.665], [0.36, 0.665], [0.30, 0.545], [-0.30, 0.545]], 0.03, 2);
  const toma = L.redondea([[-0.48, 0.41], [0.48, 0.41], [0.54, 0.285], [-0.54, 0.285]], 0.03, 2);
  return coche({
    wb, via: 1.55, r: 0.33, a: 0.215, tina, cabina: cab, holgura: 0.052,
    aleta: { ancho: 0.034, sale: 0.010, zmin: 0.25, bis: 0.014 },
    ranuras: () => [
      L.cinta(pD, g, 'x', -1.2, 1.2), L.cinta(pT, g, 'x', -1.2, 1.2),
      L.cinta(cofre, g, 'z', 0.70, 1.5, false), L.cinta([[-0.56, 1.99], [0.56, 1.99]], g, 'z', 0.68, 1.5, false),
      L.cinta(cajuela, g, 'z', 0.92, 1.5, false), L.cinta(cajuelaA.slice(1, -1), g, 'y', -2.1, -2.7, false),
      L.cinta([[1.86, 0.10], [1.86, 0.55], [1.80, 0.60]], g, 'x', -1.2, 1.2, false), L.cinta([[-1.86, 0.10], [-1.86, 0.58], [-1.98, 0.64], [-2.6, 0.64]], g, 'x', -1.2, 1.2, false),
      // hueco negro de parrilla y toma de aire
      L.prisma(parrilla, 'y', 1.95, 2.6, 'negro'), L.prisma(toma, 'y', 1.95, 2.6, 'negro'),
      L.cinta(L.circulo(-1.52, 0.80, 0.075, 12), 0.010, 'x', 0.3, 1.2),
    ],
    parches: par,
    vidrios: () => [
      ...lados.map((p) => ({ poly: p, eje: 'x', a: -1.2, b: 1.2 })),
      { poly: L.ventanaFrente(cab, { zb: 1.015, zt: 1.37, margen: 0.06, panza: 0.02 }), eje: 'y', a: -0.2, b: 1.6 },
      { poly: L.ventanaFrente(cab, { zb: 1.09, zt: 1.365, margen: 0.07, k: 0.92 }), eje: 'y', a: -0.6, b: -2.0 }],
    hueco: { w: 0.70, lado: [[0.80, 0.28], [0.80, 0.93], [-1.45, 0.93], [-1.45, 0.76], [-0.93, 0.76], [-0.93, 0.28]] },
    volante: { pos: [-0.37, 0.34, 0.86], r: 0.18, incl: 0.42 },
    rueda: { rin: 0.225, estilo: 'rayos', rayos: 5 },
    extras: () => {
      const o = new Malla();
      o.une(interiorCoche({ yAs: -0.20, zAs: 0.30, wBanca: 1.16, yBanca: -0.98, zBanca: 0.42, tab: { y0: 0.42, y1: 0.80, z: 0.93, w: 0.69 } }));
      // barras de la parrilla
      for (const z of [0.575, 0.605, 0.635]) { const w = L.lerp(0.31, 0.35, (z - 0.545) / 0.12); o.une(L.barrido([[-w, 2.10, z], [-w * 0.5, 2.165, z], [w * 0.5, 2.165, z], [w, 2.10, z]], L.rect(-0.012, -0.007, 0.012, 0.007), 'cromo')); }
      for (const z of [0.325, 0.365]) o.une(L.barrido([[-0.50, 2.06, z], [-0.25, 2.15, z], [0.25, 2.15, z], [0.50, 2.06, z]], L.rect(-0.01, -0.006, 0.01, 0.006), 'negro'));
      o.une(L.placa(2.212, 0.475, 1)); o.une(L.placa(-2.352, 0.76, -1));
      for (const s of [1, -1]) {
        const e = L.espejoLat([0.83, 0.62, 0.92]); o.une(s > 0 ? e : e.espejo());
        for (const [y, z] of [[-0.20, 0.80], [-0.84, 0.82]]) { const m = L.manija(0.872, y, z, 'cromo'); o.une(s > 0 ? m : m.espejo()); }
      }
      o.une(L.limpiador([-0.52, 0.86, 0.985], [0.02, 0.80, 1.035])); o.une(L.limpiador([0.05, 0.93, 0.985], [0.56, 0.78, 1.035]));
      o.une(L.tubo([[0.45, -2.1, 0.30], [0.45, -2.36, 0.29]], 0.033, 10, 'cromo'));
      o.une(L.tubo([[0, -0.80, 1.42], [0, -0.92, 1.50]], 0.008, 5, 'negro'));
      return o;
    },
    cm: 0.52, masa: 1250, ojos: [-0.37, -0.20, 1.16],
  });
}
