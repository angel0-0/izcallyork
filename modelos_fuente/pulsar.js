// Pulsar N250: naked musculosa. Medidas tomadas a ojo de fotos; x derecha, y frente, z arriba, origen entre ejes
import * as L from './lib.js';
import { casco, ruedaMoto, armaMoto, aLocal } from './moto_comun.js';
const { Malla } = L, caja = (p, t, m, b = 0.006) => L.caja(p, t, b, m, 'x'), WB = 1.351, YD = WB / 2, YT = -WB / 2, RD = 0.30, RT = 0.305, AD = 0.10, AT = 0.14, RAKE = 0.37, P = [0, 0.36, 0.93];
// placa facetada: p = [[x, y, z], ...] visto de lado derecho, abombada por el centro; s = lado
function lamina(p, m, s = 1, g = 0.014, abomba = 0.008) {
  const o = new Malla(), n = p.length, c = [0, 1, 2].map((k) => p.reduce((t, q) => t + q[k], 0) / n);
  for (const d of [0, 1]) { for (const q of p) o.v.push([q[0] - d * g, q[1], q[2]]); o.v.push([c[0] + (d ? -g : abomba), c[1], c[2]]); }
  for (let i = 0; i < n; i++) { const j = (i + 1) % n; o.cara([i, j, n], m); o.cara([n + 1 + j, n + 1 + i, 2 * n + 1], m); o.cara([j, i, n + 1 + i, n + 1 + j], m); }
  if (o.volumen() < 0) o.voltea(); return s < 0 ? o.escala(-1, 1, 1) : o;
}
const tira = (a, b, w, m, s, g = 0.007) => { const d = L.vec.norm([0, b[1] - a[1], b[2] - a[2]]), k = [0, -d[2] * w, d[1] * w]; return lamina([L.vec.sub(a, k), L.vec.sub(b, k), L.vec.add(b, k), L.vec.add(a, k)], m, s, g, 0); };
const arco = (y, z, r, a0, a1, n = 7) => Array.from({ length: n + 1 }, (_, i) => { const a = L.lerp(a0, a1, i / n); return [0, y + Math.cos(a) * r, z + Math.sin(a) * r]; });
const sec = (w) => [[-w, -0.05], [-w * 0.92, -0.01], [-w * 0.45, 0.012], [w * 0.45, 0.012], [w * 0.92, -0.01], [w, -0.05], [w * 0.88, -0.05], [w * 0.8, -0.012], [-w * 0.8, -0.012], [-w * 0.88, -0.05]];
// rin negro de cinco rayos dobles en Y con filo de color
function rueda(r, a, disco) {
  const rin = 0.216, o = ruedaMoto({ r, a, rin, rayos: 0, disco, mr: 'grafito' }), c = a / 2 * 0.62;
  for (let i = 0; i < 5; i++) for (const s of [1, -1]) o.une(L.prisma([[-0.013, rin * 0.12], [0.013, rin * 0.12], [0.013 + s * 0.050, rin * 0.87], [-0.010 + s * 0.050, rin * 0.87]], 'x', -c * 0.45 - (s > 0 ? 0.002 : 0), c * 0.45 + (s > 0 ? 0.002 : 0), 'grafito').gira('x', i / 5 * 2 * Math.PI));
  for (const s of [1, -1]) o.une(L.torno([[rin * 0.90, s * (c + 0.002)], [rin * 0.965, s * (c + 0.002)]], 24, 'filo', -Math.PI / 2).filtra((m, f) => f.length < 6).conNormal([s, 0, 0]));
  return o;
}
export default () => {
  const x = new Malla(), LADOS = [1, -1];
  // tanque alto y corto, asiento partido y cola delgada que sube
  x.une(casco([[-0.13, 0.085, 0.745, 0.812, 0.6], [-0.05, 0.115, 0.74, 0.868, 0.6], [0.02, 0.140, 0.73, 0.918, 0.6, 0.6], [0.11, 0.152, 0.72, 0.930, 0.6, 0.6], [0.20, 0.146, 0.72, 0.908, 0.6, 0.6], [0.28, 0.110, 0.74, 0.872, 0.6, 0.6], [0.33, 0.06, 0.78, 0.84]], 'pintura'));
  x.une(L.torno([[0.036, 0], [0.036, 0.008], [0.026, 0.013], [0, 0.013]], 12, 'grafito').gira('y', -Math.PI / 2).mueve(0, 0.11, 0.926));
  x.une(casco([[-0.43, 0.098, 0.76, 0.822, 0.8], [-0.35, 0.122, 0.735, 0.792, 0.8], [-0.22, 0.118, 0.735, 0.794, 0.8], [-0.12, 0.088, 0.74, 0.822, 0.8], [-0.075, 0.055, 0.78, 0.846, 0.8]], 'negro'));
  x.une(casco([[-0.735, 0.045, 0.880, 0.916, 0.8], [-0.68, 0.082, 0.866, 0.936, 0.8], [-0.54, 0.096, 0.842, 0.922, 0.8], [-0.44, 0.092, 0.806, 0.900, 0.8], [-0.405, 0.074, 0.80, 0.858, 0.8]], 'negro'));
  x.une(casco([[-0.845, 0.040, 0.868, 0.910], [-0.74, 0.080, 0.818, 0.888], [-0.56, 0.112, 0.735, 0.858, 0.4, 0.7], [-0.40, 0.124, 0.690, 0.800, 0.4, 0.7], [-0.29, 0.106, 0.700, 0.764, 0.4, 0.7]], 'pintura', 'negro'));
  for (const s of LADOS) {
    // extensiones del tanque: filo de color arriba, panel oscuro con franjas y número, remate de color abajo
    x.une(lamina([[0.150, -0.02, 0.845], [0.160, 0.12, 0.885], [0.168, 0.25, 0.862], [0.212, 0.445, 0.758], [0.208, 0.425, 0.722], [0.190, 0.24, 0.788], [0.168, 0.03, 0.775]], 'pintura', s, 0.03, 0.012));
    x.une(lamina([[0.166, 0.03, 0.772], [0.186, 0.24, 0.784], [0.203, 0.422, 0.718], [0.200, 0.436, 0.676], [0.186, 0.30, 0.612], [0.160, 0.135, 0.585], [0.155, 0.06, 0.68]], 'grafito', s, 0.03, 0.006));
    x.une(lamina([[0.203, 0.440, 0.676], [0.190, 0.30, 0.612], [0.164, 0.135, 0.585], [0.162, 0.165, 0.545], [0.188, 0.32, 0.585]], 'pintura', s, 0.024, 0.004));
    x.une(tira([0.199, 0.255, 0.650], [0.212, 0.395, 0.703], 0.0075, 'placa', s)); x.une(tira([0.198, 0.275, 0.633], [0.210, 0.405, 0.682], 0.004, 'placa', s));
    // panel triangular de la cola
    x.une(lamina([[0.128, -0.30, 0.752], [0.130, -0.40, 0.800], [0.112, -0.64, 0.858], [0.120, -0.56, 0.780], [0.134, -0.40, 0.712]], 'grafito', s, 0.02, 0.004)); x.une(tira([0.135, -0.385, 0.760], [0.127, -0.56, 0.812], 0.006, 'placa', s));
    // bastidor, basculante, posapiés del piloto y del pasajero
    x.une(L.barrido([[s * 0.045, 0.34, 0.84], [s * 0.120, 0.18, 0.70], [s * 0.138, -0.12, 0.62], [s * 0.128, -0.25, 0.44], [s * 0.120, -0.24, 0.31]], L.redondea(L.rect(-0.016, -0.034, 0.016, 0.034), 0.008, 1), 'negro'));
    x.une(L.barrido([[s * 0.115, -0.14, 0.64], [s * 0.085, -0.50, 0.735], [s * 0.06, -0.76, 0.84]], L.rect(-0.012, -0.018, 0.012, 0.018), 'negro'));
    x.une(lamina([[0.140, -0.02, 0.740], [0.140, -0.27, 0.735], [0.144, -0.31, 0.62], [0.146, -0.20, 0.50], [0.146, -0.06, 0.56]], 'negro', s, 0.03, 0.010));
    x.une(L.barrido([[s * 0.095, -0.18, 0.38], [s * 0.112, YT + 0.08, RT + 0.012], [s * 0.112, YT - 0.06, RT]], L.redondea(L.rect(-0.014, -0.034, 0.014, 0.034), 0.008, 1), 'grafito')); x.une(L.torno([[0.024, 0], [0.024, 0.018], [0, 0.018]], 8, 'cromo').escala(s, 1, 1).mueve(s * 0.126, YT, RT));
    x.une(L.barrido([[s * 0.150, -0.17, 0.44], [s * 0.150, -0.25, 0.335]], L.rect(-0.006, -0.022, 0.006, 0.022), 'rin')); x.une(caja([s * 0.205, -0.25, 0.325], [0.12, 0.030, 0.022], 'negro', 0));
    x.une(L.barrido([[s * 0.118, -0.30, 0.64], [s * 0.140, -0.46, 0.47]], L.rect(-0.006, -0.016, 0.006, 0.016), 'negro')); x.une(caja([s * 0.195, -0.465, 0.460], [0.11, 0.028, 0.020], 'cromo', 0));
    // asidero trasero, calavera de dos tiras, direccionales
    x.une(L.barrido(L.suave([[s * 0.105, -0.50, 0.862], [s * 0.125, -0.64, 0.925], [s * 0.085, -0.775, 0.950]], 2), L.rect(-0.009, -0.011, 0.009, 0.011), 'negro'));
    x.une(L.barrido([[s * 0.022, -0.838, 0.922], [s * 0.030, -0.858, 0.842]], L.rect(-0.007, -0.010, 0.007, 0.010), 'calavera'));
    x.une(L.barrido([[s * 0.03, -0.845, 0.765], [s * 0.10, -0.850, 0.765]], L.rect(-0.005, -0.005, 0.005, 0.005), 'negro')); x.une(caja([s * 0.125, -0.852, 0.765], [0.065, 0.026, 0.026], 'direccional'));
    // quilla triangular bajo el motor
    x.une(lamina([[0.138, 0.315, 0.440], [0.138, 0.115, 0.330], [0.130, 0.06, 0.205], [0.120, 0.30, 0.185], [0.128, 0.345, 0.300]], 'pintura', s, 0.03, 0.010)); x.une(tira([0.150, 0.155, 0.268], [0.150, 0.300, 0.330], 0.006, 'placa', s));
    // motor: tapa redonda
    const t = L.torno([[0.095, 0], [0.095, 0.022], [0.070, 0.040], [0.030, 0.040], [0.026, 0.046], [0, 0.046]], 16, 'rin').filtra((m, f) => f.length < 6); if (s < 0) t.escala(-1, 1, 1); x.une(t.mueve(s * 0.118, -0.02, 0.420));
  }
  x.une(L.barrido([[-0.085, -0.775, 0.950], [0.085, -0.775, 0.950]], L.rect(-0.011, -0.009, 0.011, 0.009), 'negro'));
  // monocilíndrico a la vista: cárter, cilindro con aletas, culata y radiador
  x.une(caja([0, -0.02, 0.37], [0.235, 0.42, 0.24], 'grafito', 0.045)); x.une(caja([0, 0.05, 0.225], [0.20, 0.30, 0.09], 'negro', 0.03));
  for (let i = 0; i < 5; i++) x.une(caja([0, 0, 0], [0.190 - (i % 2) * 0.03, 0.175 - (i % 2) * 0.03, 0.030], i % 2 ? 'negro' : 'rin', 0.004).gira('x', -0.24).mueve(0, 0.115 + i * 0.007, 0.485 + i * 0.029));
  x.une(caja([0, 0, 0], [0.20, 0.19, 0.075], 'grafito', 0.014).gira('x', -0.24).mueve(0, 0.155, 0.655)); x.une(caja([0, 0.285, 0.50], [0.25, 0.035, 0.22], 'negro', 0.008));
  x.une(L.tubo([[0, -0.26, 0.42], [0, -0.33, 0.66]], 0.034, 8, 'filo'));
  // escape corto y grueso, abajo a la derecha
  x.une(L.tubo(L.suave([[0.03, 0.235, 0.600], [0.06, 0.300, 0.420], [0.085, 0.215, 0.215], [0.110, -0.05, 0.170], [0.140, -0.28, 0.215]], 2), 0.024, 8, 'rin'));
  x.une(L.tubo([[0.142, -0.27, 0.212], [0.158, -0.345, 0.250], [0.180, -0.565, 0.375], [0.182, -0.590, 0.390]], 0.066, 10, 'cromo', { escalas: [0.55, 1, 1, 0.8] })); x.une(L.tubo([[0.182, -0.588, 0.389], [0.184, -0.606, 0.399]], 0.040, 8, 'negro')); x.une(tira([0.250, -0.38, 0.278], [0.254, -0.53, 0.362], 0.020, 'negro', 1, 0.02));
  // salpicadera larga que abraza la llanta, portaplaca
  x.une(L.barrido(arco(YT, RT, RT + 0.032, 1.05, 2.72, 8), sec(AT / 2 + 0.010), 'negro')); x.une(L.barrido([[0, -0.78, 0.850], [0, -0.850, 0.770], [0, -0.905, 0.660]], L.rect(-0.038, -0.008, 0.038, 0.008), 'negro', { arriba: [0, 1, 0.2] })); x.une(L.placa(-0.912, 0.665, -1, -0.28, 0.20, 0.12));
  const cu = L.limpia(x, { angulo: 0.35, soldar: 0.0003 }), N = L.normales(cu, 32);
  // tren delantero en su propio sistema
  const q = (a, b, d) => aLocal([a, b, d], P, RAKE), w = new Malla(), m = new Malla(), eje = q(0, YD, RD), hx = AD / 2 + 0.045, y0 = 0.018;
  for (const s of LADOS) {
    m.une(L.tubo([[s * hx, y0, 0.055], [s * hx, y0, -0.44]], 0.028, 10, 'dorado')); m.une(L.tubo([[s * hx, y0, -0.43], [s * hx, y0, eje[2] + 0.06]], 0.021, 8, 'negro')); m.une(L.barrido([[s * hx, y0, eje[2] + 0.09], [s * hx, y0 + 0.02, eje[2] + 0.04], [s * hx, eje[1], eje[2] - 0.022]], L.rect(-0.016, -0.024, 0.016, 0.024), 'negro'));
    // cejas de luz, ribete y mejilla de color a los lados del faro
    w.une(lamina([[0.050, 0.632, 0.838], [0.120, 0.596, 0.930], [0.136, 0.582, 0.962], [0.108, 0.598, 0.944], [0.050, 0.628, 0.866]], 'faro', s, 0.03, 0)); w.une(lamina([[0.140, 0.560, 0.965], [0.150, 0.470, 0.985], [0.150, 0.440, 0.900], [0.146, 0.500, 0.800], [0.118, 0.590, 0.838]], 'pintura', s, 0.02, 0.006));
    // manubrio ancho, puños, manijas y espejos
    w.une(L.tubo(L.suave([[s * 0.03, 0.335, 0.990], [s * 0.13, 0.330, 1.015], [s * 0.25, 0.285, 1.020], [s * 0.374, 0.235, 1.003]], 1), 0.012, 6, 'negro')); w.une(L.tubo([[s * 0.258, 0.281, 1.019], [s * 0.374, 0.235, 1.003]], 0.0185, 8, 'negro')); w.une(L.barrido([[s * 0.215, 0.335, 1.016], [s * 0.350, 0.290, 1.000]], L.rect(-0.006, -0.004, 0.006, 0.004), 'grafito'));
    w.une(L.tubo([[s * 0.225, 0.300, 1.020], [s * 0.255, 0.285, 1.110], [s * 0.305, 0.262, 1.180]], 0.006, 5, 'negro')); w.une(L.prismaBisel(L.redondea([[s * 0.255, 1.170], [s * 0.375, 1.190], [s * 0.392, 1.225], [s * 0.360, 1.246], [s * 0.262, 1.222]].sort(() => 0), 0.010, 1), 'y', 0.245, 0.270, 0.006, 'negro')); w.une(caja([s * 0.322, 0.243, 1.208], [0.095, 0.004, 0.038], 'cromo', 0));
    w.une(L.barrido([[s * 0.09, 0.500, 0.745], [s * 0.185, 0.500, 0.745]], L.rect(-0.005, -0.005, 0.005, 0.005), 'negro')); w.une(caja([s * 0.205, 0.500, 0.745], [0.065, 0.026, 0.026], 'direccional'));
  }
  // faro: máscara oscura angulosa con proyector redondo al centro y visera
  w.une(casco([[0.400, 0.075, 0.840, 1.000, 0.6], [0.460, 0.125, 0.755, 1.022, 0.45, 0.65], [0.530, 0.142, 0.722, 0.985, 0.40, 0.70], [0.590, 0.112, 0.742, 0.930, 0.40, 0.70], [0.622, 0.062, 0.782, 0.896, 0.5, 0.6]], 'negro'));
  w.une(L.torno([[0.056, -0.03], [0.056, 0.012], [0.046, 0.016]], 14, 'cromo').gira('z', Math.PI / 2).mueve(0, 0.622, 0.842)); w.une(L.torno([[0.046, 0], [0.046, 0.012], [0.030, 0.026], [0, 0.030]], 14, 'faro').gira('z', Math.PI / 2).mueve(0, 0.622, 0.842));
  w.une(caja([0, 0, 0], [0.17, 0.075, 0.035], 'grafito', 0.010).gira('x', 0.5).mueve(0, 0.420, 1.040));
  // salpicadera delantera de color con soporte negro
  const F = arco(YD, RD, RD + 0.026, 2.30, 0.92, 8); w.une(L.barrido(F, sec(AD / 2 + 0.014), 'pintura', { escalas: F.map((_, i) => [i === 8 ? 0.45 : i === 0 ? 0.75 : 1, 1]) })); for (const s of LADOS) w.une(lamina([[0.080, 0.545, 0.575], [0.080, 0.690, 0.625], [0.078, 0.735, 0.560], [0.082, 0.600, 0.440], [0.084, 0.575, 0.450]], 'negro', s, 0.014, 0.002));
  m.une(w.mapea((p) => q(...p)));
  for (const z of [0.030, -0.140]) m.une(L.prismaBisel(L.redondea([[-hx - 0.034, y0 - 0.03], [hx + 0.034, y0 - 0.03], [hx + 0.02, y0 + 0.034], [-hx - 0.02, y0 + 0.034]], 0.012, 1), 'z', z - 0.013, z + 0.013, 0.004, 'grafito')); m.une(L.tubo([[0, 0, -0.14], [0, 0, 0.05]], 0.025, 8, 'negro'));
  const nodos = armaMoto({ cuerpo: cu, normalesCuerpo: N, manubrio: m, posManubrio: P, lanzamiento: RAKE, del: rueda(RD, AD, 0.15), tras: rueda(RT, AT, 0.11), wb: WB, rD: RD, rT: RT });
  return { nodos, info: { wb: WB, via: [0, 0], r: [RD, RT], cm: 0.55, masa: 162, ojos: [0, -0.12, 1.38], manubrio: { pos: P, rake: RAKE } } };
};
export const colores = { pintura: [0.03, 0.12, 0.55], dorado: [0.80, 0.58, 0.22], grafito: [0.27, 0.27, 0.30], filo: [0.80, 0.10, 0.09] };
