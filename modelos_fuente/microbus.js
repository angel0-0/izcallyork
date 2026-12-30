// Microbús urbano genérico (pesero): puertas a la derecha, letrero de ruta, filas de asientos
import * as L from './lib.js';
import { coche, interiorCoche } from './coche.js';
const { Malla } = L;
export const colores = { pintura: [0.08, 0.50, 0.27], pintura2: [0.90, 0.90, 0.86] };
export default function microbus() {
  const wb = 3.80, g = 0.018, W = 1.10;
  const cab = {
    bf: 0.17, br: 0.12, cr: 0.09, tf: 0.92, tr: 0.94, lados: [0, 0.5, 1],
    mat: (i) => (i < 0 ? 'negro' : i >= 4 ? 'pintura2' : i === 3 ? 'pintura2' : 'pintura'),
    niveles: [
      { z: 0.42, f: 3.14, r: -3.90, w: 1.03 }, { z: 0.56, f: 3.23, r: -3.98, w: 1.09 }, { z: 1.24, f: 3.23, r: -3.98, w: W }, { z: 1.27, f: 3.205, r: -3.96, w: 1.082 },
      { z: 2.27, f: 3.03, r: -3.92, w: 1.03 }, { z: 2.50, f: 2.93, r: -3.84, w: 0.975 }, { z: 2.65, f: 2.74, r: -3.68, w: 0.84, arco: 0.01 }, { z: 2.73, f: 2.35, r: -3.35, w: 0.52, arco: 0.01 }],
  };
  const vent = (a, b, z0 = 1.40, z1 = 2.18) => L.redondea([[a, z0], [b, z0], [b, z1], [a, z1]], 0.06, 2);
  const esp = (p) => [p, L.espejo2(p)], parches = [];
  for (const q of esp(L.redondea(L.rect(0.60, 0.80, 0.86, 1.00), 0.03, 1))) parches.push({ poly: q, eje: 'y', a: 2.8, b: 3.5, mat: 'faro', hundido: -0.004, borde: 0.02 });
  for (const q of esp(L.redondea(L.rect(0.895, 0.80, 1.10, 1.00), [0.02, 0, 0, 0.02], 1))) parches.push({ poly: q, eje: 'y', a: 2.95, b: 3.5, mat: 'direccional', hundido: -0.004, borde: 0.016 });
  for (const q of esp(L.redondea(L.rect(0.80, 0.86, 1.10, 1.16), [0.02, 0, 0, 0.02], 1))) parches.push({ poly: q, eje: 'y', a: -3.80, b: -4.3, mat: 'calavera', hundido: -0.004, borde: 0.018 });
  for (const q of esp(L.redondea(L.rect(0.80, 0.74, 1.10, 0.835), [0.02, 0, 0, 0.02], 1))) parches.push({ poly: q, eje: 'y', a: -3.80, b: -4.3, mat: 'direccional', hundido: -0.004, borde: 0.014 });
  // franja lateral
  for (const s of [1, -1]) parches.push({ poly: [[2.40, 1.06], [2.40, 1.14], [-2.58, 1.14], [-2.58, 1.06]], eje: 'x', a: s * 0.8, b: s * 1.4, mat: 'letrero', hundido: 0.0005, borde: 0.007 });
  const [D1, D2] = [[2.93, 2.45], [-2.62, -3.42]];
  const puerta = (a, b) => { const m = (a + b) / 2, inc = a > 0 ? 0.15 : 0; return [[a, m + 0.022], [m - 0.022, b]].map(([p, q]) => ({ poly: L.redondea([[p - 0.035, 0.80], [q + 0.035, 0.80], [q + 0.035, 2.12], [p - 0.035 - (p === a ? inc : 0), 2.12]], 0.04, 1), eje: 'x', a: 0.7, b: 1.4 })); };
  return coche({
    wb, via: 1.78, viaT: 1.66, r: 0.42, a: 0.23, aT: 0.46, cabina: cab, Wmax: W, anchoEn: () => W, holgura: 0.07, disuelve: 4, suavizado: 36,
    aleta: { ancho: 0.05, sale: 0.012, zmin: 0.46, bis: 0.014 }, aletaMat: 'negro',
    ranuras: () => [
      ...[D1, D2].map(([a, b]) => L.cinta(L.redondea([[a, 0.50], [b, 0.50], [b, 2.24], [a - (a > 0 ? 0.17 : 0), 2.24]], 0.04, 1), 0.024, 'x', 0.6, 1.4)),
      ...[[2.75, 0.52], [0.8, 0.52], [-0.9, 0.52]].map(([a]) => L.cinta([[a > 2 ? 2.46 : a, 0.3], [a > 2 ? 2.46 : a, 1.05]], g, 'x', -0.6, -1.4, false)), ...[0.8, -0.9].map((a) => L.cinta([[a, 0.3], [a, 1.05]], g, 'x', 0.6, 1.4, false)),
      L.prisma(L.redondea(L.rect(-0.48, 0.76, 0.48, 1.05), 0.04, 1), 'y', 2.9, 3.6, 'negro'), L.cinta(L.redondea(L.rect(-0.62, 0.66, 0.62, 1.20), 0.05, 1), g, 'y', -3.7, -4.4),
      ...[0.74, 0.80, 0.86].map((z) => L.prisma(L.rect(-0.42, z - 0.012, 0.42, z + 0.012), 'y', -3.7, -4.4, 'negro')),
    ],
    parches,
    vidrios: () => [
      ...[[1.55, 0.50], [0.42, -0.63], [-0.71, -1.60], [-1.68, -2.50]].map(([a, b]) => ({ poly: vent(a, b), eje: 'x', a: -1.4, b: 1.4 })),
      { poly: vent(2.36, 1.66), eje: 'x', a: 0.6, b: 1.4 }, { poly: L.redondea([[2.88, 1.40], [2.76, 2.18], [1.66, 2.18], [1.66, 1.40]], 0.06, 2), eje: 'x', a: -0.6, b: -1.4 }, { poly: vent(-2.62, -3.56), eje: 'x', a: -0.6, b: -1.4 },
      ...puerta(...D1), ...puerta(...D2),
      ...esp(L.redondea([[0.022, 1.40], [0.93, 1.40], [0.88, 2.20], [0.022, 2.20]], [0.03, 0.09, 0.09, 0.03], 2)).map((poly) => ({ poly, eje: 'y', a: 2.6, b: 3.6 })),
      { poly: L.redondea(L.rect(-0.72, 1.46, 0.72, 2.14), 0.08, 2), eje: 'y', a: -3.6, b: -4.4 }],
    hueco: { recorta: true, w: 1.3, lado: [[3.4, 0.94], [3.4, 2.75], [-4.1, 2.75], [-4.1, 0.94]], niveles: [1, 3, 4, 6, 7], grueso: 0.055 },
    // escalones: hueco de las puertas hasta el estribo
    cortes: () => [D1, D2].map(([a, b]) => L.prisma(L.rect(a - 0.05, 0.58, b + 0.05, 0.96), 'x', 0.62, 0.97, 'interior')),
    volante: { pos: [-0.52, 2.58, 1.44], r: 0.25, g: 0.016, incl: 0.95 },
    rueda: { rin: 0.25, estilo: 'carga', mr: 'pintura2' }, ruedaT: { doble: true, seg: 20 },
    extras: () => {
      const o = new Malla();
      o.une(L.asiento(-0.52, 2.02, 1.02, 0.52, 0.56)); o.une(L.caja([-0.52, 2.0, 0.98], [0.36, 0.36, 0.08], 0, 'negro', 'x'));
      const t = interiorCoche({ yAs: 9, xAs: 0.52, banca: false, tab: { y0: 2.72, y1: 2.99, z: 1.40, w: 0.86, h: 0.42 } }); o.une(t.filtra((m, f, q) => q.v[f[0]][1] < 5));
      for (const y of [1.25, 0.50, -0.30, -1.15]) for (const x of [-0.60, 0.60]) o.une(L.asientoSimple(x, y, 0.97, 0.72));
      o.une(L.asientoSimple(0, -3.48, 0.97, 1.7)); o.une(L.asientoSimple(-0.60, -1.95, 0.97, 0.72)); o.une(L.asientoSimple(0.60, -1.95, 0.97, 0.72)); o.une(L.asientoSimple(-0.58, -2.65, 0.97, 0.70));
      for (const s of [1, -1]) o.une(L.tubo([[s * 0.34, 1.5, 2.44], [s * 0.34, -3.3, 2.44]], 0.018, 6, 'cromo')); for (const y of [2.40, -2.55]) o.une(L.tubo([[0.52, y, 0.96], [0.52, y, 2.46]], 0.020, 6, 'cromo'));
      // letreros
      o.une(L.prismaBisel([[3.06, 2.36], [3.06, 2.605], [3.035, 2.63], [2.755, 2.63], [2.895, 2.51], [2.975, 2.36]], 'x', -0.66, 0.66, 0.02, 'letrero', true)); o.une(L.texto('RUTA 27', 0.165).mueve(0, 3.0635, 2.495));
      o.une(L.caja([0.46, 3.06, 1.50], [0.62, 0.014, 0.17], 0, 'letrero', 'x')); o.une(L.texto('CENTRO', 0.09).mueve(0.46, 3.07, 1.50));
      // parrilla, defensas, placas
      for (const z of [0.85, 0.96]) o.une(L.caja([0, 3.232, z], [0.94, 0.02, 0.022], 0, 'cromo', 'x'));
      const per = [[-0.05, -0.11], [0.03, -0.11], [0.055, -0.08], [0.055, 0.08], [0.03, 0.11], [-0.05, 0.11]].map(([a, b]) => [-a, b]).reverse();
      o.une(L.barrido([[-1.11, 2.72, 0.55], [-1.09, 3.05, 0.55], [-0.92, 3.25, 0.55], [0, 3.31, 0.55], [0.92, 3.25, 0.55], [1.09, 3.05, 0.55], [1.11, 2.72, 0.55]].reverse(), per, 'cromo')); o.une(L.barrido([[-1.09, -3.70, 0.55], [-1.05, -3.95, 0.55], [-0.92, -4.04, 0.55], [0.92, -4.04, 0.55], [1.05, -3.95, 0.55], [1.09, -3.70, 0.55]], per, 'negro'));
      o.une(L.placa(3.375, 0.55, 1)); o.une(L.placa(-4.005, 1.03, -1));
      // espejos grandes, limpiadores, luces de gálibo, escape
      o.une(L.barrido([[0.98, 3.02, 2.20], [1.20, 3.16, 2.18], [1.22, 3.16, 1.62]], L.rect(-0.012, -0.012, 0.012, 0.012), 'negro').une(L.caja([1.23, 3.165, 1.86], [0.18, 0.05, 0.36], 0.02, 'negro', 'z')).une(L.prisma(L.rect(1.155, 1.70, 1.305, 2.02), 'y', 3.1385, 3.142, 'cromo')).conEspejo());
      o.une(L.limpiador([-0.75, 3.13, 1.40], [-0.25, 3.12, 1.62])); o.une(L.limpiador([0.18, 3.205, 1.40], [0.66, 3.06, 1.62]));
      for (const x of [-0.76, 0.76]) { o.une(L.caja([x, 2.70, 2.635], [0.12, 0.06, 0.05], 0, 'direccional', 'x')); o.une(L.caja([x * 0.8, -3.69, 2.63], [0.12, 0.06, 0.05], 0, 'calavera', 'x')); }
      o.une(L.caja([0, -0.6, 2.75], [0.70, 0.90, 0.10], 0.03, 'pintura2', 'y')); o.une(L.tubo([[-0.60, -3.6, 0.40], [-0.60, -4.08, 0.38]], 0.045, 8, 'negro'));
      return o;
    },
    cm: 1.10, masa: 5500, ojos: [-0.52, 2.04, 1.80],
  });
}
