// Moto deportiva genérica
import * as L from './lib.js';
import { casco, ruedaMoto, armaMoto, aLocal } from './moto_comun.js';
const { Malla } = L;
export default function moto() {
  const wb = 1.42, rD = 0.305, rT = 0.32, yd = wb / 2, yt = -wb / 2, rake = 0.42, P = [0, 0.385, 0.90], g = 0.009;
  const espejados = (p) => [p, L.espejo2(p)];
  // volúmenes principales
  const carenado = casco([
    [0.90, 0.045, 0.765, 0.835, 0.6], [0.865, 0.105, 0.735, 0.875, 0.6], [0.78, 0.165, 0.68, 0.925, 0.55], [0.66, 0.205, 0.58, 0.955, 0.5, 0.55], [0.50, 0.225, 0.40, 0.955, 0.5, 0.62],
    [0.34, 0.225, 0.235, 0.90, 0.55, 0.66], [0.16, 0.215, 0.175, 0.80, 0.55, 0.66], [-0.04, 0.200, 0.165, 0.66, 0.55, 0.6], [-0.20, 0.175, 0.175, 0.50, 0.55, 0.5], [-0.32, 0.13, 0.20, 0.36, 0.6, 0.5]], 'pintura', 'negro');
  const tanque = casco([[0.335, 0.085, 0.78, 0.90, 0.8], [0.27, 0.145, 0.75, 0.965, 0.8, 0.55], [0.12, 0.170, 0.72, 1.01, 0.8, 0.55], [-0.04, 0.155, 0.70, 0.985, 0.8, 0.55], [-0.16, 0.105, 0.70, 0.90, 0.8, 0.5], [-0.23, 0.085, 0.70, 0.83, 0.8]], 'pintura');
  const colin = casco([[-0.17, 0.090, 0.625, 0.80, 0.8], [-0.30, 0.110, 0.67, 0.815, 0.8], [-0.44, 0.130, 0.735, 0.865, 0.75], [-0.62, 0.135, 0.79, 0.94, 0.7], [-0.80, 0.110, 0.86, 0.985, 0.65], [-0.95, 0.070, 0.92, 1.005, 0.65], [-1.01, 0.045, 0.945, 0.995, 0.65]], 'pintura');
  const solido = (d) => L.sumaTodo([carenado, tanque, colin].map((x) => (d ? x.encoge(d) : x.clon())));
  const faro = L.redondea([[0.028, 0.79], [0.17, 0.835], [0.20, 0.885], [0.16, 0.885], [0.05, 0.835]], 0.012, 2);
  const parches = [];
  for (const q of espejados(faro)) parches.push({ poly: q, eje: 'y', a: 0.60, b: 1.2, mat: 'faro', hundido: 0.002, borde: 0.010 });
  parches.push({ poly: L.redondea([[-0.075, 0.945], [0.075, 0.945], [0.06, 0.985], [-0.06, 0.985]], 0.008, 1), eje: 'y', a: -0.85, b: -1.2, mat: 'calavera', hundido: 0.002, borde: 0.008 });
  // ventanas del carenado (se ve el motor) y franja
  const vent = L.redondea([[0.30, 0.60], [0.02, 0.56], [-0.10, 0.40], [0.16, 0.42]], 0.03, 2);
  const vent2 = L.redondea([[0.40, 0.44], [0.26, 0.37], [0.24, 0.28], [0.33, 0.29]], 0.02, 1);
  let cu = L.carroceria({
    solido, prof: 0.008, parches,
    ranuras: [
      L.cinta([[0.62, 0.86], [0.36, 0.72], [0.14, 0.72], [-0.02, 0.60]], g, 'x', -1, 1, false), L.cinta([[0.30, 0.335], [0.02, 0.30], [-0.40, 0.31]], g, 'x', -1, 1, false),
      L.cinta(L.circulo(0, 0.10, 0.042, 10), 0.008, 'z', 0.9, 1.2), L.cinta([[-0.42, 0.90], [-0.66, 0.855], [-0.98, 0.965]], g, 'x', -1, 1, false),
      L.prisma(vent, 'x', -1, 1, 'negro'), L.prisma(vent2, 'x', -1, 1, 'negro'),
      L.prisma(L.redondea([[-0.030, 0.755], [0.030, 0.755], [0.022, 0.80], [-0.022, 0.80]], 0.006, 1), 'y', 0.75, 1.2, 'negro'),
    ],
    pasos: [L.prisma(L.circulo(yd, rD, rD + 0.055, 26, rD + 0.055, Math.PI / 26), 'x', -1, 1, 'negro')],
    cortesFinales: [L.prisma(L.redondea([[0.24, 0.575], [0.04, 0.54], [-0.06, 0.42], [0.12, 0.44]], 0.02, 1), 'x', 0.10, 1, 'negro'), L.prisma(L.redondea([[0.24, 0.575], [0.04, 0.54], [-0.06, 0.42], [0.12, 0.44]], 0.02, 1), 'x', -0.10, -1, 'negro')],
  });
  cu = L.limpia(cu, { angulo: 3, soldar: 0.0008 });
  const nor = L.normalesRef(cu, solido(0), { ang: 36, dist: 0.012 });
  const x = new Malla();
  // parabrisas burbuja
  const vid = []; for (const [y, z, w, curv, sube] of [[0.735, 0.925, 0.135, 0.17, 0.03], [0.60, 1.03, 0.150, 0.16, 0.045], [0.455, 1.105, 0.140, 0.12, 0.045]]) vid.push([-1, -0.72, -0.38, 0, 0.38, 0.72, 1].map((u) => [u * w, y - curv * u * u, z - sube * u * u - (Math.abs(u) === 1 ? 0.02 : 0)]));
  const vm = new Malla(); vid.forEach((a) => vm.v.push(...a)); for (let i = 0; i < 2; i++) for (let j = 0; j < 6; j++) vm.cara([i * 7 + j, i * 7 + j + 1, i * 7 + j + 8, i * 7 + j + 7], 'vidrio'); vm.conNormal([0, 0.6, 1]); x.une(vm);
  x.une(L.barrido(vid[2].map(([a, b, c]) => [a, b, c]), L.rect(-0.006, -0.005, 0.006, 0.005), 'negro'));
  // asiento y colín
  x.une(casco([[-0.16, 0.075, 0.78, 0.845, 0.8], [-0.26, 0.130, 0.775, 0.850, 0.8], [-0.42, 0.140, 0.80, 0.872, 0.8], [-0.52, 0.115, 0.83, 0.915, 0.8]], 'negro'));
  x.une(L.prismaBisel([[-0.09, -0.56], [0.09, -0.56], [0.065, -0.80], [-0.065, -0.80]], 'z', 0.93, 0.985, 0.018, 'negro').mapea(([a, b, c]) => [a, b, c + (-0.56 - b) * 0.18 - 0.005]));
  // motor, cubierta y tapa de embrague
  x.une(L.caja([0, 0.02, 0.40], [0.30, 0.40, 0.30], 0.05, 'negro', 'x')); x.une(L.caja([0, 0, 0], [0.31, 0.17, 0.30], 0.03, 'rin', 'x').gira('x', -0.5).mueve(0, 0.17, 0.56));
  const tapa = L.torno([[0.095, 0], [0.095, 0.028], [0.07, 0.045], [0, 0.045]], 14, 'rin').filtra((m, f) => f.length < 6); x.une(tapa.clon().mueve(0.15, -0.09, 0.40)); x.une(tapa.espejo().mueve(-0.15, -0.09, 0.40));
  // chasis de doble viga, basculante y amortiguador
  for (const s of [1, -1]) {
    x.une(L.barrido([[s * 0.045, 0.40, 0.84], [s * 0.150, 0.20, 0.72], [s * 0.165, -0.06, 0.62], [s * 0.145, -0.24, 0.44], [s * 0.125, -0.25, 0.33]], L.redondea(L.rect(-0.018, -0.045, 0.018, 0.045), 0.01, 1), 'rin'));
    x.une(L.barrido([[s * 0.115, -0.20, 0.42], [s * 0.125, -0.42, 0.42], [s * 0.128, yt + 0.05, rT + 0.01], [s * 0.128, yt - 0.06, rT]], L.redondea(L.rect(-0.016, -0.034, 0.016, 0.034), 0.01, 1), 'rin'));
    x.une(L.torno([[0.024, 0], [0.024, 0.018], [0, 0.018]], 8, 'cromo').escala(s, 1, 1).mueve(s * 0.142, yt, rT));
    // subchasis, estribera, espejo y direccionales
    x.une(L.barrido([[s * 0.10, -0.20, 0.60], [s * 0.085, -0.62, 0.80]], L.rect(-0.012, -0.015, 0.012, 0.015), 'negro'));
    x.une(L.caja([s * 0.215, -0.31, 0.40], [0.11, 0.028, 0.022], 0, 'cromo', 'x')); x.une(L.prisma([[-0.24, 0.47], [-0.20, 0.42], [-0.33, 0.37], [-0.34, 0.41]], 'x', s * 0.15, s * 0.165, 'negro'));
    x.une(L.barrido([[s * 0.15, 0.62, 0.93], [s * 0.25, 0.60, 1.06]], L.rect(-0.007, -0.012, 0.007, 0.012), 'negro'));
    const es = L.prismaBisel(L.redondea([[0.215, 1.045], [0.36, 1.065], [0.365, 1.105], [0.24, 1.115]], 0.015, 1), 'y', 0.575, 0.635, 0.018, 'pintura').une(L.prisma([[0.232, 1.054], [0.348, 1.071], [0.352, 1.098], [0.246, 1.105]], 'y', 0.571, 0.577, 'cromo')); x.une(s > 0 ? es : es.espejo());
    x.une(L.caja([s * 0.090, -0.955, 0.845], [0.10, 0.03, 0.028], 0.008, 'direccional', 'x')); const d2 = L.caja([0.235, 0.60, 0.80], [0.05, 0.075, 0.026], 0.008, 'direccional', 'x'); x.une(s > 0 ? d2 : d2.espejo());
  }
  x.une(L.tubo([[0, -0.26, 0.40], [0, -0.33, 0.62]], 0.034, 8, 'pintura')); x.une(L.torno([[0.06, 0], [0.06, 0.01]], 14, 'negro').mueve(-0.105, yt, rT));
  x.une(L.barrido([[-0.112, -0.12, 0.46], [-0.112, yt, rT + 0.058]], L.rect(-0.006, -0.009, 0.006, 0.009), 'negro')); x.une(L.barrido([[-0.112, -0.12, 0.38], [-0.112, yt, rT - 0.058]], L.rect(-0.006, -0.009, 0.006, 0.009), 'negro'));
  // escape
  x.une(L.tubo(L.suave([[0.07, 0.12, 0.17], [0.10, -0.12, 0.175], [0.155, -0.34, 0.25], [0.175, -0.50, 0.36]], 2), 0.026, 8, 'cromo'));
  x.une(L.tubo([[0.176, -0.47, 0.335], [0.186, -0.54, 0.385], [0.205, -0.86, 0.565], [0.207, -0.90, 0.585]], 0.052, 10, 'cromo', { escalas: [0.55, 1, 1, 0.8] })); x.une(L.tubo([[0.2072, -0.895, 0.583], [0.2076, -0.905, 0.588]], 0.030, 8, 'negro'));
  // portaplaca y tolva
  x.une(L.barrido([[0, -0.88, 0.90], [0, -1.02, 0.80], [0, -1.06, 0.66]], L.rect(-0.045, -0.008, 0.045, 0.008), 'negro', { arriba: [0, 1, 0.2] })); x.une(L.placa(-1.068, 0.705, -1, -0.28, 0.20, 0.12));
  x.une(L.barrido([[0, yt + 0.32, rT + 0.13], [0, yt + 0.24, rT + 0.25], [0, yt + 0.10, rT + 0.34]], [[-0.085, -0.03], [-0.07, 0], [0.07, 0], [0.085, -0.03], [0.075, -0.03], [0.062, -0.008], [-0.062, -0.008], [-0.075, -0.03]], 'negro'));
  const ex = L.limpia(x, { angulo: 0.5, soldar: 0.0003 });
  const N = nor.concat(L.normales(ex, 36)); cu.une(ex);
  // --- manubrio (en su propio sistema: Z local = eje de dirección)
  const q = (a, b, c) => aLocal([a, b, c], P, rake), m = new Malla(), eje = q(0, yd, rD);
  for (const s of [1, -1]) {
    m.une(L.tubo([[s * 0.095, eje[1], 0.075], [s * 0.095, eje[1], -0.40]], 0.025, 8, 'cromo')); m.une(L.tubo([[s * 0.095, eje[1], -0.34], [s * 0.095, eje[1], eje[2] - 0.03]], 0.031, 8, 'negro'));
    m.une(L.tubo([[s * 0.095, eje[1], 0.055], [s * 0.19, eje[1] - 0.045, 0.045], [s * 0.335, eje[1] - 0.115, 0.03]], 0.012, 6, 'negro')); m.une(L.tubo([[s * 0.215, eje[1] - 0.057, 0.043], [s * 0.335, eje[1] - 0.115, 0.03]], 0.0185, 8, 'negro'));
    m.une(L.barrido([[s * 0.17, eje[1] + 0.005, 0.045], [s * 0.21, eje[1] + 0.02, 0.040], [s * 0.325, eje[1] - 0.045, 0.028]], L.rect(-0.006, -0.004, 0.006, 0.004), 'cromo'));
    m.une(L.caja([s * 0.085, eje[1] - 0.075, eje[2] + 0.085], [0.035, 0.06, 0.10], 0.01, 'negro', 'z'));
  }
  for (const z of [0.045, -0.115]) m.une(L.prismaBisel(L.redondea([[-0.125, eje[1] - 0.02], [-0.06, -0.045], [0.06, -0.045], [0.125, eje[1] - 0.02], [0.11, eje[1] + 0.035], [-0.11, eje[1] + 0.035]], 0.015, 1), 'z', z - 0.014, z + 0.014, 0.004, 'rin'));
  m.une(L.tubo([[0, 0, -0.12], [0, 0, 0.05]], 0.026, 8, 'negro')); m.une(L.caja([0, eje[1] + 0.06, 0.085], [0.17, 0.09, 0.05], 0.015, 'negro', 'x'));
  // guardafangos delantero
  const ar = []; for (let i = 0; i <= 7; i++) { const a = L.lerp(2.75, 0.95, i / 7); ar.push([0, eje[1] + Math.cos(a) * (rD + 0.020), eje[2] + Math.sin(a) * (rD + 0.020)]); }
  m.une(L.barrido(ar, [[-0.074, -0.055], [-0.070, -0.012], [-0.035, 0.012], [0.035, 0.012], [0.070, -0.012], [0.074, -0.055], [0.066, -0.055], [0.060, -0.014], [-0.060, -0.014], [-0.066, -0.055]], 'pintura', { escalas: ar.map((_, i) => [i === 7 ? 0.55 : i === 0 ? 0.8 : 1, 1]) }));
  const nodos = armaMoto({
    cuerpo: cu, normalesCuerpo: N, manubrio: m, posManubrio: P, lanzamiento: rake,
    del: ruedaMoto({ r: rD, a: 0.12, rin: 0.222, disco: 0.142, dobleDisco: true }), tras: ruedaMoto({ r: rT, a: 0.18, rin: 0.222, disco: 0.10 }), wb, rD, rT,
  });
  return { nodos, info: { wb, via: [0, 0], r: [rD, rT], cm: 0.55, masa: 190, ojos: [0, -0.12, 1.38], manubrio: { pos: P, rake } } };
}
export const colores = { pintura: [0.42, 0.78, 0.10] };
