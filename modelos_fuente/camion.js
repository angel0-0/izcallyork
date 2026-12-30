// Camión de carga genérico: cabina sobre motor y caja seca
import * as L from './lib.js';
import { coche, interiorCoche } from './coche.js';
const { Malla } = L;
export const colores = { pintura: [0.93, 0.52, 0.07], pintura2: [0.92, 0.92, 0.89] };
export default function camion() {
  const wb = 3.80, g = 0.018, W = 1.08;
  const cab = {
    bf: 0.15, br: 0.05, cr: 0.07, tf: 0.93, tr: 0.985, lados: [0, 0.5, 1], mat: (i) => (i < 0 ? 'negro' : 'pintura'),
    niveles: [
      { z: 0.52, f: 2.86, r: 1.28, w: 1.02 }, { z: 0.66, f: 2.94, r: 1.25, w: 1.065 }, { z: 1.40, f: 2.95, r: 1.25, w: W }, { z: 1.44, f: 2.92, r: 1.25, w: 1.055 },
      { z: 2.17, f: 2.71, r: 1.27, w: 0.995 }, { z: 2.36, f: 2.60, r: 1.30, w: 0.93 }, { z: 2.47, f: 2.42, r: 1.38, w: 0.79, arco: 0.01 }, { z: 2.52, f: 2.15, r: 1.55, w: 0.48, arco: 0.01 }],
  };
  const esp = (p) => [p, L.espejo2(p)], parches = [];
  for (const q of esp(L.redondea(L.rect(0.58, 0.80, 0.87, 0.99), 0.03, 1))) parches.push({ poly: q, eje: 'y', a: 2.6, b: 3.2, mat: 'faro', hundido: -0.004, borde: 0.02 });
  for (const q of esp(L.redondea(L.rect(0.905, 0.80, 1.09, 0.99), [0.02, 0, 0, 0.02], 1))) parches.push({ poly: q, eje: 'y', a: 2.66, b: 3.2, mat: 'direccional', hundido: -0.004, borde: 0.016 });
  // caja seca con costillas y puertas traseras
  const caja = () => {
    const y0 = -3.55, y1 = 1.08, x = 1.17, z0 = 1.06, z1 = 3.30, o = new Malla();
    let c = L.prismaBisel(L.redondea(L.rect(-x, z0, x, z1), [0, 0, 0.05, 0.05], 1), 'y', y0, y1, 0.02, 'pintura2', true);
    const f = -3.55 + 0.014, t = -3.7;
    for (const q of [L.rect(-1.09, 1.14, -0.008, 3.20), L.rect(0.008, 1.14, 1.09, 3.20)]) c = L.resta(c, L.cinta(q, 0.022, 'y', f, t));
    o.une(c);
    for (let i = 0; i < 9; i++) { const y = 0.68 - i * 0.48; for (const s of [1, -1]) o.une(L.prisma([[y - 0.028, z0 + 0.10], [y + 0.028, z0 + 0.10], [y + 0.028, z1 - 0.10], [y - 0.028, z1 - 0.10]], 'x', s * x, s * (x + 0.020), 'pintura2').filtra((m, q, k) => L.vec.norm(k.normalCara(q))[0] * s > -0.5)); }
    for (const s of [1, -1]) { // molduras
      for (const z of [z0 + 0.05, z1 - 0.055]) o.une(L.caja([s * (x + 0.006), (y0 + y1) / 2, z], [0.05, y1 - y0 + 0.02, 0.095], 0.012, 'cromo', 'y'));
      o.une(L.caja([s * (x + 0.002), y0 + 0.02, (z0 + z1) / 2], [0.05, 0.075, z1 - z0], 0.012, 'cromo', 'z')); o.une(L.caja([s * (x + 0.002), y1 - 0.02, (z0 + z1) / 2], [0.05, 0.075, z1 - z0], 0.012, 'cromo', 'z'));
      for (const xb of [0.28, 0.72]) { o.une(L.tubo([[s * xb, y0 - 0.022, 1.12], [s * xb, y0 - 0.022, 3.22]], 0.016, 6, 'cromo')); o.une(L.caja([s * (xb + 0.05), y0 - 0.026, 1.72], [0.16, 0.022, 0.035], 0, 'negro', 'x')); }
      for (const z of [1.45, 2.18, 2.92]) o.une(L.caja([s * 1.10, y0 - 0.006, z], [0.12, 0.022, 0.05], 0, 'negro', 'x'));
      o.une(L.caja([s * 0.95, y0 - 0.012, z1 - 0.045], [0.14, 0.03, 0.045], 0, 'calavera', 'x')); o.une(L.caja([s * 0.95, y1 + 0.012, z1 - 0.045], [0.14, 0.03, 0.045], 0, 'direccional', 'x'));
      for (const y of [0.9, -1.2, -3.3]) o.une(L.caja([s * (x + 0.036), y, z0 + 0.05], [0.014, 0.10, 0.04], 0, 'direccional', 'y'));
    }
    return o;
  };
  return coche({
    wb, via: 1.78, viaT: 1.70, r: 0.46, a: 0.26, aT: 0.50, cabina: cab, Wmax: W, anchoEn: () => W, holgura: 0.075, disuelve: 4, suavizado: 36,
    aletaMat: 'negro', aleta: { ancho: 0.055, sale: 0.03, zmin: 0.54, bis: 0.018, soloDel: true },
    ranuras: () => [
      L.cinta(L.redondea([[2.66, 2.25], [2.78, 1.46], [2.76, 1.12], [2.40, 1.04], [1.52, 1.04], [1.52, 2.25]], [0.06, 0.1, 0.06, 0.1, 0.04, 0.05], 2), g, 'x', -1.4, 1.4),
      L.prisma(L.redondea(L.rect(-0.62, 1.10, 0.62, 1.33), 0.04, 1), 'y', 2.6, 3.4, 'negro'), L.cinta([[-0.98, 1.06], [0.98, 1.06]], g, 'y', 2.6, 3.4, false),
    ],
    parches,
    vidrios: () => [
      { poly: L.redondea([[2.60, 1.52], [2.49, 2.12], [1.62, 2.12], [1.62, 1.44], [2.30, 1.44]], [0.05, 0.06, 0.05, 0.05, 0.08], 2), eje: 'x', a: -1.4, b: 1.4 },
      { poly: L.redondea([[-0.93, 1.52], [0.93, 1.52], [0.87, 2.13], [-0.87, 2.13]], 0.09, 2), eje: 'y', a: 2.3, b: 3.3 }],
    hueco: { recorta: true, w: 1.3, lado: [[3.1, 1.04], [3.1, 2.6], [1.34, 2.6], [1.34, 1.04]], niveles: [1, 3, 4, 6, 7], grueso: 0.055 },
    volante: { pos: [-0.50, 2.30, 1.58], r: 0.235, g: 0.016, incl: 0.90 },
    rueda: { rin: 0.275, estilo: 'carga', mr: 'pintura2' }, ruedaT: { doble: true },
    extras: () => {
      const o = new Malla();
      o.une(interiorCoche({ yAs: 1.80, zAs: 1.12, xAs: 0.50, wAs: 0.54, alto: 0.58, banca: false, tab: { y0: 2.42, y1: 2.74, z: 1.52, w: 0.86, h: 0.42 } }));
      o.une(caja());
      // bastidor, travesaños, tanque, baterías
      for (const s of [1, -1]) { o.une(L.prisma([[1.6, 0.66], [1.6, 0.90], [-3.45, 0.90], [-3.45, 0.70], [-2.5, 0.66]], 'x', s * 0.36, s * 0.45, 'negro')); o.une(L.caja([s * 0.40, -1.2, 0.98], [0.10, 4.5, 0.17], 0, 'negro', 'y')); }
      for (const y of [1.05, 0.2, -0.9, -2.9, -3.42]) o.une(L.caja([0, y, 0.95], [2.2, 0.08, 0.16], 0, 'negro', 'x'));
      o.une(L.tubo([[-0.80, 0.95, 0.72], [-0.80, -0.25, 0.72]], 0.235, 14, 'cromo')); for (const y of [0.70, 0.0]) o.une(L.torno([[0.243, -0.025], [0.243, 0.025]], 14, 'negro').filtra((m, f) => f.length < 6).gira('z', Math.PI / 2).mueve(-0.80, y, 0.72));
      o.une(L.caja([0.80, 0.55, 0.72], [0.44, 0.80, 0.40], 0.03, 'negro', 'y')); o.une(L.tubo([[-0.7, -wb / 2, 0.46], [0.7, -wb / 2, 0.46]], 0.07, 8, 'negro')); o.une(L.elipsoide([0, -wb / 2, 0.46], [0.20, 0.17, 0.17], 10, 5, 'negro'));
      // salpicaderas y loderas traseras
      for (const s of [1, -1]) { o.une(L.caja([s * 0.84, -2.55, 0.56], [0.54, 0.018, 0.60], 0, 'negro', 'x')); o.une(L.caja([s * 0.86, -3.50, 0.80], [0.34, 0.05, 0.12], 0.01, 'negro', 'x')); o.une(L.caja([s * 0.93, -3.53, 0.80], [0.16, 0.04, 0.09], 0.008, 'calavera', 'x')); o.une(L.caja([s * 0.77, -3.53, 0.80], [0.11, 0.04, 0.09], 0.008, 'direccional', 'x')); }
      o.une(L.caja([0, -3.50, 0.52], [2.10, 0.07, 0.11], 0.012, 'cromo', 'x')); for (const s of [1, -1]) o.une(L.caja([s * 0.5, -3.47, 0.70], [0.07, 0.05, 0.34], 0, 'negro', 'z'));
      o.une(L.placa(-3.54, 0.80, -1));
      // frente: defensa, parrilla, visera, escalones
      const per = [[-0.05, -0.13], [0.03, -0.13], [0.06, -0.09], [0.06, 0.09], [0.03, 0.13], [-0.05, 0.13]].map(([a, b]) => [-a, b]).reverse();
      o.une(L.barrido([[-1.12, 2.50, 0.58], [-1.09, 2.80, 0.58], [-0.94, 2.96, 0.58], [0, 3.02, 0.58], [0.94, 2.96, 0.58], [1.09, 2.80, 0.58], [1.12, 2.50, 0.58]].reverse(), per, 'negro')); o.une(L.placa(3.088, 0.58, 1));
      for (const z of [1.155, 1.215, 1.275]) o.une(L.caja([0, 2.938, z], [1.18, 0.022, 0.024], 0, 'cromo', 'x'));
      for (const x of [-0.72, 0.72]) o.une(L.caja([x, 3.0, 0.58], [0.20, 0.05, 0.08], 0.01, 'faro', 'x').mueve(0, 0.045, 0));
      o.une(L.piel([[-1.0, 2.50, 0.10], [-0.92, 2.60, 0.16], [-0.55, 2.68, 0.19], [0, 2.71, 0.20], [0.55, 2.68, 0.19], [0.92, 2.60, 0.16], [1.0, 2.50, 0.10]].map(([x, y, s]) => [[x, y - 0.05, 2.275], [x, y + s, 2.215], [x, y + s, 2.192], [x, y - 0.05, 2.235]]), 'negro'));
      for (const s of [1, -1]) { o.une(L.caja([s * 1.0, 1.36, 0.66], [0.16, 0.30, 0.05], 0.01, 'negro', 'y')); for (const x of [0.25, 0.62]) o.une(L.caja([s * x, 2.40, 2.475], [0.11, 0.06, 0.05], 0.012, 'direccional', 'x')); }
      o.une(L.caja([0, 2.40, 2.495], [0.11, 0.06, 0.05], 0.012, 'direccional', 'x'));
      // deflector
      o.une(L.piel([[0.78, 2.02, 1.42, 2.455, 2.44, 0.035], [0.78, 1.74, 1.40, 2.72, 2.72, 0], [0.72, 1.46, 1.36, 2.98, 2.98, 0]].map(([x, a, b, za, zb, c]) => [[-x, a, za], [-0.4, a, za + c], [0.4, a, za + c], [x, a, za], [x, b, zb], [0.4, b, zb + c], [-0.4, b, zb + c], [-x, b, zb]]), 'pintura'));
      // espejos, manijas, limpiadores
      o.une(L.barrido([[1.00, 2.66, 2.10], [1.27, 2.74, 2.08], [1.29, 2.74, 1.46], [1.04, 2.70, 1.44]], L.rect(-0.012, -0.012, 0.012, 0.012), 'negro').une(L.caja([1.30, 2.745, 1.78], [0.20, 0.055, 0.44], 0.02, 'negro', 'z')).une(L.prisma(L.rect(1.215, 1.58, 1.385, 1.98), 'y', 2.7155, 2.719, 'cromo')).conEspejo());
      o.une(L.manija(1.068, 1.64, 1.28, 'negro', 0.18).conEspejo()); o.une(L.limpiador([-0.80, 2.80, 1.50], [-0.12, 2.90, 1.60])); o.une(L.limpiador([0.06, 2.92, 1.50], [0.72, 2.78, 1.60]));
      return o;
    },
    cm: 1.25, masa: 5200, ojos: [-0.50, 1.80, 1.90],
  });
}
