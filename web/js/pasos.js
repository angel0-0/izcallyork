// Choques de los puentes vehiculares: columnas, rampas macizas y barandales, con las mismas medidas con que los dibuja obrero.js
const { abs, hypot, min, max, floor, round } = Math, C = 40, lla = (x, y) => (floor(x / C) + 2048) * 65536 + floor(y / C) + 2048;
export class Pasos {
  constructor(J) { const M = this.M = J.mundo, R = this.R = M.red, S = this.S = new Set(), ex = M.extra; for (let e = 0; e < R.LN.length; e++) if (R.F[e] & 8) for (let i = R.S[e]; i < R.S[e + 1]; i++) for (const a of [-14, 0, 14]) for (const b of [-14, 0, 14]) S.add(lla(R.PT[i * 3] + a, R.PT[i * 3 + 1] + b)); M.extra = (x, y, r, z0, z1, o) => { ex?.(x, y, r, z0, z1, o); if (S.has(lla(x, y))) this.choca(x, y, r, z0, z1, o); }; }
  // las columnas que caerían en el arroyo de otra calle no se ponen (obrero.js tampoco las dibuja)
  enMedio(x, y, h) { const R = this.R, k = Math.round(x) + '_' + Math.round(y) + '_' + Math.round(h); let v = (this.cM ??= new Map()).get(k); if (v === undefined) { v = false; R.cerca(x, y, 14, (e, i, d, t) => { if (R.C[e] < 9 && d < R.W[e] / 2 + .3 && (!(R.F[e] & 8) || R.Z[i] + (R.Z[i + 1] - R.Z[i]) * t < h - 2)) v = true; }); this.cM.set(k, v); } return v; }
  choca(x, y, r, z0, z1, o) {
    const { R, M } = this, px = x + o.x, py = y + o.y, g = M.rel.alto(px, py), A = [], abajo = new Set(); let mejor = null, enCalle = false; // abajo: calles sobre las que voy volando; su barandal no me frena
    R.cerca(px, py, r + 14, (e, i, d, t) => { const el = R.F[e] & 8, W = R.W[e] / 2, v = d - W; if (!el) { if (v < -.2 && g < z0 + .3 && g > z0 - .8) enCalle = true; return; } const h = R.Z[i] + (R.Z[i + 1] - R.Z[i]) * t, q = { e, i, d, t, v, W, h, alto: h - g, s: R.AC[i] + (R.AC[i + 1] - R.AC[i]) * t }; if (h > z0 - 1.1 && h < z0 + .65) { if (v < -.2) enCalle = true; if (!mejor || v < mejor.v) mejor = q; } else if (h > z0) A.push(q); else if (v < -.2 && h > z0 - 6) abajo.add(e); });
    const P = R.PT, cen = q => [P[q.i * 3] + (P[q.i * 3 + 3] - P[q.i * 3]) * q.t, P[q.i * 3 + 1] + (P[q.i * 3 + 4] - P[q.i * 3 + 1]) * q.t];
    for (const q of A) { const suelta = R.F[q.e] & 32 && q.alto > 2.6;
      if (suelta) { const L = R.LN[q.e], sp = 14 + 26 * max(0, round((q.s - 14) / 26)); if (sp >= L || abs(sp - q.s) > 4) continue; const c = R.punto(q.e, sp); if (this.enMedio(c.x, c.y, c.z)) continue; const l = max(.05, min(1.3, q.W * .4) - .5), u = px - c.x, w = py - c.y, k = max(-l, min(l, u * c.dy - w * c.dx)), dx = u - c.dy * k, dy = w + c.dx * k, n = hypot(dx, dy) || 1; if (n < r + .65) M.emp(o, dx, dy, r + .65, dx / n, dy / n, 1); }
      // rampa maciza: empuja hacia afuera, salvo si hay otra calle al mismo nivel (incorporaciones)
      else if (q.alto > .7 && q.v < r && !enCalle) { const [cx, cy] = cen(q), dx = px - cx, dy = py - cy, n = hypot(dx, dy) || 1, f = r - q.v; M.emp(o, dx / n * max(.001, r + 6 - f), dy / n * max(.001, r + 6 - f), r + 6, dx / n, dy / n, 1); } }
    // barandal: solo a los lados, no en las puntas, donde el tramo se une con otro
    const q = mejor; if (q && !enCalle && !abajo.has(q.e) && q.alto > .7 && z0 < q.h + .85 && q.s > q.W && R.LN[q.e] - q.s > q.W && q.W > r + .5) { const f = q.v + r + .3; if (f > 0 && f < r + 1.5) { const [cx, cy] = cen(q), n = q.d || 1, nx = (cx - px) / n, ny = (cy - py) / n; M.emp(o, nx * (6 - f), ny * (6 - f), 6, nx, ny, 1); } } }
}
