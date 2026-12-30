// Escarabajo clásico genérico: cuerpo angosto, salpicaderas sueltas, estribos y defensas cromadas
import * as L from './lib.js';
import { coche, interiorCoche } from './coche.js';
const { Malla } = L;
export default function vocho() {
  const y1 = 1.70, y0 = -1.74, wb = 2.40, g = 0.013, r = 0.325, a = 0.165, via = 1.31;
  const cab = {
    bf: 0.07, br: 0.22, cr: 0.07, tf: 0.90, tr: 0.74,
    niveles: [
      { z: 0.80, f: 0.68, r: -1.36, w: 0.665 }, { z: 0.95, f: 0.60, r: -1.20, w: 0.665 }, { z: 1.14, f: 0.44, r: -0.98, w: 0.615 },
      { z: 1.31, f: 0.26, r: -0.72, w: 0.53 }, { z: 1.42, f: 0.125, r: -0.55, w: 0.435, arco: 0.015 }, { z: 1.475, f: 0.03, r: -0.43, w: 0.31, arco: 0.012 }, { z: 1.495, f: -0.06, r: -0.32, w: 0.16 }],
  };
  const w = L.curva([[y0, 0.24], [-1.66, 0.36], [-1.45, 0.49], [-1.05, 0.60], [-0.5, 0.66], [0.3, 0.665], [0.7, 0.62], [1.1, 0.555], [1.42, 0.47], [1.60, 0.375], [y1, 0.24]]);
  const zt = L.curva([[y0, 0.50], [-1.66, 0.66], [-1.48, 0.855], [-1.25, 1.01], [-1.05, 1.09], [-0.88, 1.11], [-0.7, 1.05], [0, 0.97], [0.55, 0.99], [0.9, 0.965], [1.2, 0.895], [1.45, 0.78], [1.62, 0.63], [y1, 0.49]]);
  const zb = L.curva([[y0, 0.36], [-1.4, 0.29], [1.3, 0.27], [y1, 0.37]]);
  const tina = {
    y0, y1, w: [[-1, 0.70], [1, 0.70]], est: [y0, -1.69, -1.58, -1.42, -1.22, -0.98, -0.65, -0.2, 0.3, 0.68, 0.98, 1.25, 1.45, 1.59, 1.665, y1], filasNegras: 1,
    seccion: (y) => { const W = w(y), b = zb(y), t = zt(y), h = t - b; return [[0, b], [W * 0.86, b], [W * 0.975, b + h * 0.10], [W, b + h * 0.36], [W * 0.985, b + h * 0.60], [W * 0.925, b + h * 0.78], [W * 0.80, b + h * 0.90], [W * 0.52, b + h * 0.975], [0, t]]; },
  };
  tina.zb = tina.zt = tina.zs = tina.zc = 0.5;
  const espejados = (p) => [p, L.espejo2(p)];
  // salpicadera: gota más larga hacia atrás (delantera) o hacia adelante (trasera)
  const salpicadera = (yc, delante) => {
    const e = L.elipsoide([0, 0, 0], [1, 1, 1], 15, 7, 'pintura');
    e.mapea(([x, y, z]) => { const ry = y > 0 ? (delante ? 0.50 : 0.56) : (delante ? 0.60 : 0.50); const k = 1 - 0.10 * Math.max(0, delante ? -y : y); return [0.585 + x * 0.215 * k, yc + y * ry, 0.375 + (z > 0 ? z * 0.395 : z * 0.36)]; });
    return L.resta(e, L.prisma(L.rect(-3, -1, 3, 0.235), 'y', -3, 3, 'negro'));
  };
  const fd = salpicadera(wb / 2, true), ft = salpicadera(-wb / 2, false);
  // concha del faro, un poco inclinada hacia arriba
  const concha = L.torno([[0.075, -0.24], [0.118, -0.06], [0.122, 0.0], [0.112, 0.012]], 14, 'pintura').gira('z', Math.PI / 2).gira('x', 0.22).mueve(0.585, 1.575, 0.625);
  const lados = L.ventanasLado(cab, { zb: 0.955, zt: 1.285, mf: 0.145, mr: 0.36, cortes: [-0.26], pilar: 0.085, r: 0.075 });
  const pD = L.redondea([[0.54, 0.93], [0.585, 0.62], [0.50, 0.30], [-0.27, 0.30], [-0.285, 0.62], [-0.26, 1.30]], [0, 0.15, 0.08, 0.08, 0.15, 0], 2);
  const cofre = L.redondea([[-0.42, 0.66], [-0.43, 1.12], [-0.30, 1.44], [-0.17, 1.655], [0.17, 1.655], [0.30, 1.44], [0.43, 1.12], [0.42, 0.66]], [0.06, 0.2, 0.1, 0.05, 0.05, 0.1, 0.2, 0.06], 2);
  const motor = L.redondea([[-0.32, 0.93], [0.32, 0.93], [0.37, 0.72], [0.24, 0.475], [-0.24, 0.475], [-0.37, 0.72]], [0.08, 0.08, 0.1, 0.08, 0.08, 0.1], 2);
  const rejillas = [];
  for (let i = 0; i < 4; i++) for (const s of [-1, 1]) { const x = s * (0.065 + i * 0.055); rejillas.push(L.prisma(L.rect(x - 0.012, 0.975, x + 0.012, 1.055), 'y', -1.0, -1.6, 'negro')); }
  return coche({
    wb, via, r, a, tina, cabina: cab, holgura: 0.052, disuelve: 6, suavizado: 38,
    volumenes: () => [fd, fd.espejo(), ft, ft.espejo(), concha, concha.espejo()].map((x) => x.clon()),
    ranuras: () => [
      L.cinta(pD, g, 'x', 0.45, 1.2, false), L.cinta(pD, g, 'x', -0.45, -1.2, false),
      L.cinta(cofre, g, 'z', 0.52, 1.5), L.cinta(motor, g, 'y', -1.15, -2.2), ...rejillas,
    ],
    parches: [
      { poly: L.rect(-1.02, 0.79, 1.12, 0.808), eje: 'x', a: 0.40, b: 1.0, mat: 'cromo', hundido: -0.003, borde: 0.001 },
      { poly: L.rect(-1.02, 0.79, 1.12, 0.808), eje: 'x', a: -0.40, b: -1.0, mat: 'cromo', hundido: -0.003, borde: 0.001 },
      { poly: L.rect(-0.012, 0.8, 0.012, 1.61), eje: 'z', a: 0.6, b: 1.2, mat: 'cromo', hundido: -0.003, borde: 0.004 },
    ],
    vidrios: () => [
      ...lados.map((p) => ({ poly: p, eje: 'x', a: -1.2, b: 1.2 })),
      { poly: L.ventanaFrente(cab, { zb: 1.02, zt: 1.285, margen: 0.055, k: 0.90, r: 0.07 }), eje: 'y', a: 0.0, b: 1.2 },
      { poly: L.redondea([[-0.33, 1.135], [0.33, 1.135], [0.26, 1.33], [-0.26, 1.33]], 0.09, 3), eje: 'y', a: -0.45, b: -1.6 }],
    hueco: { w: 0.56, grueso: 0.04, df: 0.05, dr: 0.10, lado: [[0.54, 0.32], [0.54, 0.80], [0.48, 0.93], [-0.70, 0.93], [-0.76, 0.76], [-0.76, 0.32]] },
    volante: { pos: [-0.31, 0.20, 0.91], r: 0.19, g: 0.013, incl: 0.45 },
    rueda: { rin: 0.205, estilo: 'copa', mr: 'pintura' },
    extras: () => {
      const o = new Malla();
      o.une(interiorCoche({ yAs: -0.16, zAs: 0.36, xAs: 0.30, wAs: 0.46, alto: 0.48, yBanca: -0.72, zBanca: 0.46, wBanca: 1.04 }));
      o.une(L.prisma([[0.53, 0.70], [0.51, 0.945], [0.40, 0.95], [0.37, 0.93], [0.38, 0.74], [0.42, 0.70]], 'x', -0.58, 0.58, 'pintura'));
      o.une(L.caja([-0.31, 0.375, 0.86], [0.15, 0.03, 0.12], 0.02, 'cromo', 'y'));
      // estribos
      const es = new Malla(); es.une(L.prismaBisel([[0.60, 0.76], [0.765, 0.72], [0.765, -0.72], [0.60, -0.76]], 'z', 0.265, 0.315, 0.008, 'negro')); es.une(L.caja([0.768, 0, 0.292], [0.014, 1.40, 0.022], 0, 'cromo', 'y')); o.une(es.conEspejo());
      // faros
      const fa = L.torno([[0.120, -0.01], [0.128, 0.012], [0.104, 0.030]], 14, 'cromo').filtra((m, f) => f.length < 6).une(L.torno([[0.104, 0.026], [0.066, 0.052], [0, 0.062]], 14, 'faro').filtra((m, f) => f.length < 6).conNormal([1, 0, 0])).gira('z', Math.PI / 2).gira('x', 0.22).mueve(0.585, 1.575, 0.625); o.une(fa.conEspejo());
      // direccionales sobre la salpicadera
      const di = L.prismaBisel([[-0.026, -0.075], [0.026, -0.075], [0.036, 0.02], [0, 0.075], [-0.036, 0.02]], 'z', 0, 0.045, 0.014, 'direccional').gira('x', -0.42).mueve(0.60, 1.40, 0.728); o.une(di.conEspejo());
      // calaveras ovaladas
      const ca = L.prismaBisel(L.circulo(0, 0, 0.066, 12, 0.105), 'y', 0.04, -0.035, 0.02, 'calavera').une(L.prisma(L.circulo(0, 0, 0.078, 12, 0.118), 'y', 0.06, -0.006, 'cromo')).une(L.prismaBisel(L.circulo(0, 0.052, 0.040, 8, 0.030), 'y', -0.02, -0.042, 0.006, 'direccional')).gira('x', -0.30).mueve(0.60, -1.625, 0.605); o.une(ca.conEspejo());
      // defensas cromadas con topes y arco
      const per = [[-0.018, -0.046], [0.012, -0.046], [0.028, -0.016], [0.028, 0.016], [0.012, 0.046], [-0.018, 0.046]];
      const def = (yc, s) => {
        const ruta = [[-0.74, yc - s * 0.26, 0.40], [-0.68, yc - s * 0.10, 0.40], [-0.40, yc - s * 0.015, 0.40], [0, yc, 0.40], [0.40, yc - s * 0.015, 0.40], [0.68, yc - s * 0.10, 0.40], [0.74, yc - s * 0.26, 0.40]];
        o.une(L.barrido(s > 0 ? ruta : ruta.map(([x, y, z]) => [-x, y, z]), per.map(([u, v]) => [-u, v]).reverse(), 'cromo'));
        for (const x of [-0.30, 0.30]) o.une(L.prismaBisel(L.rect(x - 0.025, 0.325, x + 0.025, 0.525), 'y', yc - s * 0.02, yc + s * 0.055, 0.014, 'cromo'));
        o.une(L.tubo([[-0.30, yc, 0.525], [0.30, yc, 0.525]], 0.013, 5, 'cromo'));
        for (const x of [-0.34, 0.34]) o.une(L.caja([x, yc - s * 0.17, 0.39], [0.04, 0.32, 0.05], 0, 'negro', 'y'));
      };
      def(1.90, 1); def(-1.90, -1);
      o.une(L.placa(1.945, 0.40, 1, 0, 0.30, 0.13)); o.une(L.placa(-1.705, 0.66, -1, -0.45, 0.32, 0.15)); o.une(L.caja([0, -1.665, 0.775], [0.13, 0.09, 0.045], 0.012, 'cromo', 'x'));
      o.une(L.tubo([[0.17, -1.60, 0.30], [0.17, -1.93, 0.285]], 0.022, 8, 'cromo').conEspejo());
      o.une(L.manija(0.655, -0.17, 0.845, 'cromo', 0.15).conEspejo());
      o.une(L.caja([0, 1.625, 0.66], [0.10, 0.03, 0.03], 0.008, 'cromo', 'x').gira('x', 0));
      // espejos redondos
      const e = L.torno([[0.02, -0.03], [0.062, 0.0], [0.066, 0.014]], 10, 'cromo').gira('z', -Math.PI / 2).mueve(0.80, 0.50, 1.02).une(L.tubo([[0.62, 0.52, 0.93], [0.78, 0.52, 1.01]], 0.010, 5, 'cromo')); o.une(e.conEspejo());
      o.une(L.limpiador([-0.42, 0.575, 1.025], [-0.06, 0.60, 1.045])); o.une(L.limpiador([0.02, 0.60, 1.025], [0.38, 0.575, 1.05]));
      o.une(L.tubo([[-0.55, 0.72, 0.88], [-0.60, 0.42, 1.52]], 0.006, 4, 'cromo'));
      return o;
    },
    cm: 0.52, masa: 820, ojos: [-0.31, -0.18, 1.18],
  });
}
export const colores = { pintura: [0.98, 0.76, 0.14] };
