// Postura de quien va en moto: la cadera cae en el asiento y las manos y los pies llegan solos a los puños y a los estribos, doblando codo y rodilla. Sirve igual para el pasajero
const { sin, cos, asin, atan2, hypot, sqrt, min, max, abs, sign } = Math, lim = (v, a, b) => v < a ? a : v > b ? b : v;
// En metros del vehículo (y arriba, z hacia atrás). a: asiento [alto, z]; pu: puño derecho; ma: poste de dirección [alto, z, inclinación]; pie: estribo o piso derecho; lomo: espalda (negativo = hacia adelante);
// ro: separación de las rodillas; pun: punta del pie (positivo = arriba); dep: deportiva, se descuelga en la curva
const D = (a, pu, ma, pie, lomo, ro, pun, o) => ({ a, pu, ma, pie, lomo, ro, pun, y: a[0] + .085, z: a[1] - .07, ...o });
export const POSE = {
  pulsar: D([.795, .33], [.32, 1.012, -.256], [.93, -.36, .37], [.20, .335, .25], -.34, .235, -.12),
  moto: D([.855, .36], [.275, .92, -.341], [.90, -.385, .42], [.20, .40, .31], -.80, .25, -.32, { dep: 1 }),
  motoneta: D([.845, .33], [.29, 1.02, -.32], [.93, -.405, .31], [.115, .295, -.12], -.10, .14, 0),
  ws150: D([.765, .33], [.28, .986, -.199], [.90, -.37, .46], [.12, .305, -.14], -.08, .13, 0),
  ft150: D([.82, .36], [.30, 1.024, -.194], [.90, -.36, .45], [.20, .34, .10], -.14, .21, -.05),
  dominar: D([.82, .36], [.33, 1.029, -.294], [.93, -.42, .44], [.20, .38, .16], -.26, .26, -.08),
  cf450nk: D([.81, .33], [.32, .967, -.288], [.90, -.39, .43], [.20, .39, .27], -.42, .24, -.18, { dep: 1 }),
  cf450sr: D([.825, .34], [.26, .90, -.317], [.88, -.38, .42], [.20, .41, .31], -.74, .235, -.32, { dep: 1 }),
  panigale: D([.835, .34], [.27, .895, -.371], [.88, -.42, .42], [.20, .43, .32], -.84, .24, -.36, { dep: 1 }),
  scout: D([.655, .42], [.34, .925, -.38], [.84, -.44, .52], [.215, .355, -.36], -.16, .24, .55),
  gs1250: D([.895, .30], [.36, 1.155, -.274], [1.02, -.44, .45], [.20, .36, .10], -.06, .25, 0),
  hayabusa: D([.805, .36], [.27, .927, -.351], [.89, -.40, .42], [.20, .40, .28], -.80, .27, -.30, { dep: 1 })
};
// dos huesos: de A a T con largos l1 y l2, doblando hacia el polo. Devuelve la articulación y hasta dónde alcanza
function dos(A, T, l1, l2, polo, x) {
  let d = [T[0] - A[0], T[1] - A[1], T[2] - A[2]], q = hypot(...d) || 1e-6; d = d.map(v => v / q); q = lim(q, abs(l1 - l2) + .02, l1 + l2 - .003); const a = (l1 * l1 - l2 * l2 + q * q) / (2 * q), r = sqrt(max(0, l1 * l1 - a * a)), k = polo[0] * d[0] + polo[1] * d[1] + polo[2] * d[2]; let u = polo.map((v, i) => v - d[i] * k); const n = hypot(...u) || 1; u = u.map(v => v / n); const c = A.map((v, i) => v + d[i] * a);
  // x: a los lados, la rodilla se abre hasta esa distancia del centro
  if (x !== undefined && r > .02) { const w = [d[1] * u[2] - d[2] * u[1], d[2] * u[0] - d[0] * u[2], d[0] * u[1] - d[1] * u[0]], s = lim((x - c[0]) / (r * (w[0] || 1e-6)), -.85, .85), h = sqrt(1 - s * s); u = u.map((v, i) => v * h + w[i] * s); }
  return [c.map((v, i) => v + u[i] * r), A.map((v, i) => v + d[i] * q)];
}
const giro = (A, B) => { const x = B[0] - A[0], y = B[1] - A[1], z = B[2] - A[2], n = hypot(x, y, z) || 1; return [atan2(-z, -y), asin(lim(x / n, -1, 1))]; };
// medidas del cuerpo: hombro, codo, mano, cadera, rodilla y tobillo
const HOM = .52, BR = .262, AN = .309, MU = .42, ES = .36, TOB = [.119, .092];
// mo: postura; sx, sy: escala de esa persona; v: { incl, pit, dir } del vehículo. Todo sale en medidas del cuerpo sin escalar
export function postura(mo, sx, sy, v = {}) {
  const inc = lim(v.incl || 0, -1, 1), dep = mo.dep || 0, h = mo.a[0] / sy + .085, z = mo.a[1] / sx, x = ((mo.a[2] || 0) + (dep ? inc * .10 : inc * .03)) / sx, lad = dep ? -inc * .10 : inc * .26, st = v.dir || 0;
  // el manubrio gira y las manos se van con él
  const pu = [-1, 1].map(s => { let [a, b, c] = mo.pu; a *= s; if (mo.pus) [a, b, c] = mo.pus(s); if (st && mo.ma) { const [y0, z0, i] = mo.ma, ci = cos(i), si = sin(i), y = b - y0, w = c - z0, y1 = y * ci + w * si, z1 = -y * si + w * ci, cs = cos(-st), sn = sin(-st), x2 = a * cs + z1 * sn, z2 = -a * sn + z1 * cs; a = x2; b = y1 * ci - z2 * si + y0; c = y1 * si + z2 * ci + z0; } return [a / sx, (b + .034) / sy, c / sx]; });
  let lomo = mo.lomo - max(0, v.pit || 0) * .35; const en = (q, a = 0) => { const sl = sin(lad), cl = cos(lad), X = a * cl - q * sl, Y = a * sl + q * cl; return [x + X, h + Y * cos(lomo), z + Y * sin(lomo)]; };
  // si no alcanza los puños se inclina más; si le quedan encima se endereza
  for (let i = 0; i < 16; i++) { const d = max(...[-1, 1].map((s, j) => { const o = en(HOM, s * .25); return hypot(o[0] - pu[j][0], o[1] - pu[j][1], o[2] - pu[j][2]); })); if (d > .552) lomo -= .05; else if (d < .33 && lomo < 0) lomo += .04; else break; }
  const B = pu.map((T, j) => { const s = j ? 1 : -1, A = en(HOM, s * .25), [C, F] = dos(A, T, BR, AN, mo.codo || [s * .8, -.75, .35]), g = giro(A, C), f = giro(C, F); return { A, C, r: [g[0] + .06, g[1]], f: [f[0] - .2, f[1]] }; });
  const P = [-1, 1].map(s => { const ph = mo.pun || 0, [a, b, c] = mo.pies ? mo.pies(s) : [mo.pie[0] * s, mo.pie[1], mo.pie[2]], A = [x + s * .1, h, z], ci = cos(ph), si = sin(ph), T = [a / sx, b / sy + TOB[0] * ci - TOB[1] * si, c / sx + TOB[0] * si + TOB[1] * ci], abre = dep && inc * s > 0 ? abs(inc) * .16 : 0, [C, F] = dos(A, T, MU, ES, [0, .55, -1], s * (mo.ro + abre) / sx), g = giro(A, C), f = giro(C, F); return { A, C, r: g, f: [f[0] + .033, f[1]], O: [F[0], F[1] + .36 * ci + .012 * si, F[2] + .36 * si - .012 * ci], ph }; });
  // la cara busca el horizonte: se endereza con la curva y con la espalda agachada
  const cu = en(.6), ca = [cu[0] - .18 * sin(lad * .5), cu[1] + .18 * cos(lomo * .35), cu[2] + .18 * sin(lomo * .35)];
  return { h, z, x, lomo, lad, en, B, P, ca, cr: inc * .38 };
}
// parte una pieza recta del brazo en el codo: arriba y abajo, cada una cerrada con una tapa redonda
export const dobla = (g, abajo) => { const q = g.clone(), p = q.attributes.position, c = -BR; for (let i = 0; i < p.count; i++) { const y = p.getY(i) - c, fuera = abajo ? y > 0 : y < 0; if (fuera) { const k = min(1, abs(y) / .13), r = sqrt(max(0, 1 - k * k * .92)); p.setXYZ(i, p.getX(i) * r, c + sign(y) * min(abs(y), .13) * .36, .016 + (p.getZ(i) - .016) * r); } } if (abajo) q.translate(0, BR, -.016); q.computeBoundingSphere(); return q; };
