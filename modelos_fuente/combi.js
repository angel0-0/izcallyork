// Combi genérica de transporte público, dos tonos
import * as L from './lib.js';
import { coche, interiorCoche } from './coche.js';
const { Malla } = L;
export const colores = { pintura: [0.05, 0.52, 0.47], pintura2: [0.95, 0.94, 0.87] };
export default function combi() {
  const wb = 2.40, g = 0.013;
  const cab = {
    bf: 0.17, br: 0.12, cr: 0.09, tf: 0.89, tr: 0.92, lados: [0, 0.33, 0.66, 1],
    mat: (i) => (i < 0 ? 'negro' : i >= 3 ? 'pintura2' : 'pintura'),
    niveles: [
      { z: 0.30, f: 1.99, r: -2.08, w: 0.785 }, { z: 0.42, f: 2.09, r: -2.18, w: 0.835 }, { z: 0.78, f: 2.13, r: -2.21, w: 0.862 }, { z: 1.085, f: 2.10, r: -2.19, w: 0.862 }, { z: 1.115, f: 2.075, r: -2.175, w: 0.842 },
      { z: 1.62, f: 1.88, r: -2.07, w: 0.775 }, { z: 1.76, f: 1.76, r: -1.98, w: 0.715, arco: 0.01 }, { z: 1.865, f: 1.55, r: -1.80, w: 0.58, arco: 0.015 }, { z: 1.925, f: 1.15, r: -1.45, w: 0.34, arco: 0.01 }],
  };
  const vent = (a, b) => L.redondea([[a, 1.185], [b, 1.185], [b, 1.585], [a, 1.585]], 0.065, 2);
  const parches = [];
  for (const s of [1, -1]) {
    const q = (p) => (s > 0 ? p : L.espejo2(p));
    parches.push({ poly: q(L.redondea(L.rect(0.44, 1.005, 0.70, 1.062), 0.02, 1)), eje: 'y', a: 1.6, b: 2.4, mat: 'direccional', hundido: -0.004, borde: 0.010 });
    parches.push({ poly: q(L.redondea(L.rect(0.70, 0.78, 0.90, 1.02), 0.03, 2)), eje: 'y', a: -1.98, b: -2.5, mat: 'calavera', hundido: -0.004, borde: 0.013 });
    parches.push({ poly: q(L.redondea(L.rect(0.70, 0.70, 0.90, 0.765), [0.02, 0, 0, 0.02], 1)), eje: 'y', a: -1.98, b: -2.5, mat: 'direccional', hundido: -0.004, borde: 0.010 });
  }
  const rej = []; for (let i = 0; i < 3; i++) { const p = L.rect(-1.80 - i * 0.05, 1.24, -1.772 - i * 0.05, 1.52); rej.push(L.prisma(p, 'x', -1.2, 1.2, 'negro')); }
  return coche({
    wb, via: 1.42, r: 0.335, a: 0.185, cabina: cab, Wmax: 0.862, anchoEn: () => 0.862, holgura: 0.05, disuelve: 4, suavizado: 36,
    aleta: { ancho: 0.032, sale: 0.010, zmin: 0.33, bis: 0.012 },
    ranuras: () => [
      L.cinta(L.redondea([[1.70, 0.36], [1.735, 0.90], [1.72, 1.16], [1.56, 1.655], [0.83, 1.655], [0.83, 0.36]], [0.04, 0.1, 0.05, 0.07, 0.07, 0.04], 2), g, 'x', -1.2, 1.2),
      L.cinta(L.redondea([[0.76, 0.36], [0.76, 1.655], [-0.40, 1.655], [-0.40, 0.36]], 0.06, 2), g, 'x', 0.3, 1.2), L.cinta([[-0.42, 1.045], [-1.72, 1.045]], 0.022, 'x', 0.3, 1.2, false),
      L.cinta(L.redondea(L.rect(-0.46, 0.47, 0.46, 0.80), 0.05, 2), g, 'y', -1.9, -2.5), L.cinta(L.redondea(L.rect(-0.60, 1.14, 0.60, 1.645), 0.08, 2), g, 'y', -1.7, -2.5), ...rej,
      ...[0.945, 0.985, 1.025].map((z) => L.prisma(L.rect(-0.36, z - 0.009, 0.36, z + 0.009), 'y', 1.7, 2.4, 'negro')),
    ],
    parches,
    vidrios: () => [
      ...[[1.60, 0.90], [0.70, -0.34], [-0.46, -1.10], [-1.20, -1.71]].map(([a, b], i) => ({ poly: i ? vent(a, b) : L.redondea([[1.655, 1.185], [1.535, 1.585], [0.90, 1.585], [0.90, 1.185]], 0.06, 2), eje: 'x', a: -1.2, b: 1.2 })),
      { poly: L.redondea([[-0.70, 1.19], [0.70, 1.19], [0.645, 1.595], [-0.645, 1.595]], 0.11, 3), eje: 'y', a: 1.45, b: 2.5 },
      { poly: L.redondea([[-0.53, 1.20], [0.53, 1.20], [0.49, 1.575], [-0.49, 1.575]], 0.08, 2), eje: 'y', a: -1.7, b: -2.5 }],
    hueco: { recorta: true, w: 1, lado: [[2.2, 0.73], [2.2, 1.95], [-2.3, 1.95], [-2.3, 1.02], [-1.52, 1.02], [-1.52, 0.73]], niveles: [1, 3, 5, 7, 8], grueso: 0.05 },
    volante: { pos: [-0.40, 1.60, 1.12], r: 0.20, g: 0.014, incl: 0.95 },
    rueda: { rin: 0.21, estilo: 'copa', mr: 'pintura2' },
    extras: () => {
      const o = new Malla();
      o.une(interiorCoche({ yAs: 1.15, zAs: 0.74, xAs: 0.40, wAs: 0.48, alto: 0.52, banca: false, tab: { y0: 1.70, y1: 1.93, z: 1.12, w: 0.70, h: 0.30 } }));
      for (const y of [0.25, -0.55, -1.25]) o.une(L.banca(y, 0.74, 1.44, 0.50));
      // faros redondos
      const fa = L.torno([[0.118, -0.05], [0.130, 0.008], [0.106, 0.026]], 16, 'cromo').filtra((m, f) => f.length < 6).une(L.torno([[0.106, 0.022], [0.066, 0.046], [0, 0.055]], 16, 'faro').filtra((m, f) => f.length < 6).conNormal([1, 0, 0])).gira('z', Math.PI / 2).gira('z', -0.10).mueve(0.565, 2.055, 0.80); o.une(fa.conEspejo());
      // defensas blancas
      const per = [[-0.03, -0.065], [0.015, -0.065], [0.032, -0.04], [0.032, 0.04], [0.015, 0.065], [-0.03, 0.065]].map(([a, b]) => [-a, b]).reverse();
      o.une(L.barrido([[-0.885, 1.70, 0.44], [-0.86, 2.00, 0.44], [-0.72, 2.15, 0.44], [0, 2.195, 0.44], [0.72, 2.15, 0.44], [0.86, 2.00, 0.44], [0.885, 1.70, 0.44]].reverse(), per, 'pintura2'));
      o.une(L.barrido([[-0.88, -1.90, 0.44], [-0.84, -2.14, 0.44], [-0.72, -2.25, 0.44], [0.72, -2.25, 0.44], [0.84, -2.14, 0.44], [0.88, -1.90, 0.44]], per, 'pintura2'));
      o.une(L.placa(2.235, 0.44, 1, 0, 0.30, 0.12)); o.une(L.placa(-2.225, 0.92, -1)); o.une(L.caja([0, -2.225, 1.025], [0.20, 0.05, 0.03], 0.008, 'cromo', 'x'));
      // letrero de ruta: en el toldo y en el parabrisas
      o.une(L.prismaBisel(L.redondea([[-0.45, 1.842], [0.45, 1.842], [0.42, 2.04], [-0.42, 2.04]], 0.03, 1), 'y', 1.42, 1.56, 0.02, 'letrero')); o.une(L.texto('RUTA 27', 0.105).mueve(0, 1.5635, 1.945));
      o.une(L.caja([0.36, 1.845, 1.245], [0.42, 0.012, 0.15], 0, 'letrero', 'x')); o.une(L.texto('CENTRO', 0.06).mueve(0.36, 1.854, 1.245));
      // espejos, manijas, limpiadores, estribo y escape
      o.une(L.barrido([[0.80, 1.62, 1.16], [0.94, 1.66, 1.20], [0.95, 1.66, 1.42]], L.rect(-0.008, -0.008, 0.008, 0.008), 'cromo').une(L.caja([0.96, 1.665, 1.36], [0.10, 0.03, 0.21], 0.012, 'negro', 'z')).une(L.prisma(L.rect(0.92, 1.27, 1.0, 1.45), 'y', 1.6485, 1.652, 'cromo')).conEspejo());
      o.une(L.manija(0.858, 0.97, 1.0, 'cromo', 0.14).conEspejo()); o.une(L.manija(0.858, 0.62, 1.0, 'cromo', 0.14)); o.une(L.caja([0, -2.185, 1.12], [0.12, 0.05, 0.03], 0.008, 'cromo', 'x'));
      o.une(L.limpiador([-0.55, 2.02, 1.185], [-0.08, 2.035, 1.24])); o.une(L.limpiador([0.06, 2.07, 1.185], [0.55, 1.975, 1.24]));
      o.une(L.prismaBisel(L.rect(0.72, -0.40, 0.90, 0.76), 'z', 0.27, 0.315, 0.01, 'negro')); o.une(L.tubo([[-0.45, -2.05, 0.30], [-0.45, -2.30, 0.28]], 0.026, 8, 'cromo'));
      return o;
    },
    cm: 0.80, masa: 1400, ojos: [-0.40, 1.16, 1.47],
  });
}
