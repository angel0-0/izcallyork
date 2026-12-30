// Motor de combustión simulado: cada cilindro suelta su pulso de escape en un tubo, los tubos se juntan en el múltiple y salen por
// silenciador y cola; encima van admisión, golpeteo de válvulas, ventilador, turbo y llantas. Sirve igual en AudioWorklet, en
// ScriptProcessor (páginas sin https) y en Node para medirlo (scripts/11_motores.mjs).
const { sin, exp, PI, min, max, round, tanh } = Math, TAU = PI * 2, C = 490; // m/s del sonido en gas caliente

// of: orden de encendido como fracción del ciclo de 720°; b: banco de cada cilindro; prim: largo de los tubos del múltiple (m);
// tubo: tramos [largo m, área, pérdida]; t: ancho del pulso; sil: corte del silenciador (Hz); adm/fa: admisión; tic/det: válvulas y detonación
const par = n => Array.from({ length: n }, (_, i) => i / n);
const L4 = { of: par(4), prim: [.42, .36, .38, .45], tubo: [[1.5, 1.5, .97], [.45, 4, .88], [.9, 1.3, .97], [.4, 3.6, .86], [.5, 1.2, .97]], t: .012, var: .10, turb: .22, sil: 1500, adm: .55, fa: 210, tic: .10, det: .10, modos: [[540, .005], [1240, .0035], [2500, .002], [4200, .0012]], vent: 0, turbo: 0, pop: 0, rad: .4, br: 4, sat: 1.2, gan: 1 };
export const MOTORES = {
  sedan: { ...L4 },
  taxi: { ...L4, prim: [.5, .4, .37, .55], var: .16, sil: 1750, tic: .16, turb: .26, adm: .45, fa: 190 },
  suv: { ...L4, of: par(6), b: [0, 1, 0, 1, 0, 1], prim: [.4, .4, .36, .36, .44, .44], t: .013, sil: 1300, fa: 170, adm: .6, tic: .07 },
  pickup: { ...L4, of: [0, .125, .25, .375, .5, .625, .75, .875], b: [0, 1, 1, 0, 1, 0, 0, 1], prim: [.55, .6, .5, .62, .5, .55, .6, .5], tubo: [[2, 1.7, .97], [.5, 6, .88], [1.3, 1.5, .97]], t: .012, var: .12, sil: 1250, fa: 130, adm: .6, tic: .06, turb: .24, sat: 1.5 },
  deportivo: { ...L4, of: [0, .125, .25, .375, .5, .625, .75, .875], b: [0, 1, 1, 0, 1, 0, 0, 1], prim: [.72, .75, .7, .78, .7, .72, .76, .7], tubo: [[1.4, 1.9, .98], [.35, 4, .92], [.9, 1.8, .98]], t: .009, var: .08, sil: 3200, fa: 260, adm: .9, tic: .04, turb: .28, pop: .5, rad: .6, br: 7, sat: 1.9 },
  moto: { ...L4, prim: [.34, .33, .35, .34], tubo: [[.55, 1.8, .98], [.35, 4.5, .9], [.12, 1.6, .98]], t: .016, var: .06, sil: 4200, fa: 420, adm: 1.1, tic: .08, turb: .26, pop: .35, rad: .6, br: 6, sat: 1.7, modos: [[900, .004], [2100, .0025], [3900, .0016], [6100, .001]] },
  motoneta: { ...L4, of: [0], prim: [.5], tubo: [[.35, 1.2, .97], [.3, 6, .84], [.1, 1, .97]], t: .01, var: .14, sil: 2100, fa: 330, adm: .5, tic: .22, turb: .28, rad: .6, sat: 1.3, modos: [[1100, .004], [2600, .003], [4700, .0018], [6300, .001]] },
  // motos de un cilindro: cada explosión se oye; más cilindrada, más grave y más seca
  ws150: { ...L4, of: [0], prim: [.55], tubo: [[.4, 1.2, .97], [.32, 6.5, .84], [.12, .9, .97]], t: .0105, var: .16, sil: 1850, fa: 300, adm: .45, tic: .26, turb: .28, vent: .18, rad: .6, sat: 1.3, modos: [[980, .004], [2300, .003], [4200, .0018], [6000, .001]] },
  ft150: { ...L4, of: [0], prim: [.72], tubo: [[.5, 1.3, .97], [.4, 5.5, .86], [.1, 1, .97]], t: .0115, var: .15, sil: 1900, fa: 260, adm: .45, tic: .24, turb: .27, rad: .6, sat: 1.4, modos: [[880, .005], [2050, .0035], [3800, .002], [5600, .001]] },
  pulsar: { ...L4, of: [0], prim: [.62], tubo: [[.35, 1.4, .97], [.3, 5, .87], [.09, 1.2, .97]], t: .012, var: .10, sil: 2400, fa: 270, adm: .7, tic: .14, turb: .27, rad: .6, br: 5, sat: 1.6, modos: [[800, .005], [1900, .003], [3600, .0018], [5600, .001]] },
  dominar: { ...L4, of: [0], prim: [.74], tubo: [[.42, 1.5, .975], [.36, 5, .87], [.1, 1.3, .97]], t: .0135, var: .09, sil: 2100, fa: 220, adm: .8, tic: .12, turb: .26, pop: .12, rad: .65, br: 5, sat: 1.8, modos: [[640, .006], [1500, .004], [3000, .002], [4800, .0012]] },
  // dos en línea con cigüeñal a 270°: disparan a 0° y 270°, suena a dos en V
  cf450nk: { ...L4, of: [0, .375], prim: [.5, .53], tubo: [[.45, 1.6, .98], [.34, 4.6, .89], [.1, 1.5, .98]], t: .0125, var: .08, sil: 3000, fa: 320, adm: .9, tic: .1, turb: .26, pop: .2, rad: .6, br: 6, sat: 1.7, modos: [[760, .005], [1800, .003], [3400, .0018], [5600, .001]] },
  cf450sr: { ...L4, of: [0, .375], prim: [.46, .48], tubo: [[.42, 1.7, .98], [.3, 4.3, .9], [.09, 1.7, .98]], t: .0125, var: .07, sil: 3700, fa: 350, adm: 1, tic: .08, turb: .26, pop: .32, rad: .6, br: 6, sat: 1.8, modos: [[820, .005], [1950, .003], [3700, .0016], [6000, .001]] },
  // V4 con cigüeñal de disparo por pares: 0°, 90°, 290° y 380°
  panigale: { ...L4, of: [0, .125, .4028, .5278], b: [0, 1, 0, 1], prim: [.38, .42, .39, .43], tubo: [[.5, 1.9, .985], [.3, 4, .92], [.1, 1.9, .985]], t: .014, var: .06, sil: 4600, fa: 380, adm: 1.15, tic: .16, turb: .26, pop: .55, rad: .6, br: 7, sat: 2, modos: [[700, .005], [1700, .003], [3500, .0018], [6300, .001]] },
  // dos en V con muñequilla común: 300° y 420°, el galope de una custom
  scout: { ...L4, of: [0, .4167], b: [0, 0], prim: [.55, .72], tubo: [[.7, 1.8, .98], [.4, 3.6, .91], [.12, 1.8, .98]], t: .0145, var: .13, sil: 1900, fa: 150, adm: .7, tic: .13, turb: .25, pop: .25, rad: .7, br: 5, sat: 2, modos: [[420, .008], [1000, .005], [2200, .003], [3800, .0015]] },
  gs1250: { ...L4, of: [0, .5], b: [0, 0], prim: [.6, .66], tubo: [[.8, 1.6, .975], [.45, 4.6, .88], [.14, 1.4, .97]], t: .0135, var: .10, sil: 1900, fa: 170, adm: .75, tic: .18, turb: .25, rad: .65, br: 5, sat: 1.7, modos: [[480, .007], [1150, .005], [2500, .003], [4100, .0015]] },
  hayabusa: { ...L4, prim: [.42, .4, .41, .43], tubo: [[.8, 1.9, .98], [.45, 4.2, .9], [.14, 1.7, .98]], t: .015, var: .06, sil: 3300, fa: 300, adm: 1.1, tic: .07, turb: .25, pop: .3, rad: .65, br: 6, sat: 1.8, modos: [[680, .005], [1650, .003], [3300, .0018], [5500, .001]] },
  vocho: { ...L4, prim: [.32, .78, .36, .82], tubo: [[.25, 1.4, .97], [.42, 5, .88], [.28, .7, .985]], t: .01, var: .20, sil: 2300, fa: 240, adm: .35, tic: .34, det: .16, turb: .28, vent: .5, rad: .55, sat: 1.6, modos: [[780, .006], [1650, .0045], [3100, .003], [4900, .002]] },
  combi: { ...L4, prim: [.36, .85, .4, .9], tubo: [[.35, 1.4, .97], [.5, 5.5, .87], [.35, .7, .985]], t: .011, var: .20, sil: 1900, fa: 210, adm: .35, tic: .28, det: .16, turb: .28, vent: .45, rad: .5, sat: 1.6, modos: [[700, .006], [1500, .0045], [2900, .003], [4600, .002]] },
  microbus: { ...L4, prim: [.5, .46, .48, .52], tubo: [[2.6, 1.7, .97], [.7, 6, .87], [1.2, 1.5, .97]], t: .009, var: .10, sil: 1350, fa: 120, adm: .5, tic: .12, det: .95, turb: .24, turbo: .25, sat: 1.7, modos: [[410, .008], [980, .006], [1750, .004], [2900, .0025]] },
  camion: { ...L4, of: par(6), prim: [.6, .55, .5, .5, .55, .6], tubo: [[3.2, 1.8, .97], [.9, 6, .87], [1.8, 1.7, .97]], t: .011, var: .07, sil: 1150, fa: 90, adm: .5, tic: .08, det: .85, turb: .24, turbo: .55, sat: 1.9, modos: [[290, .010], [720, .007], [1350, .005], [2300, .003]] }
};
// volumen parejo entre vehículos, medido con scripts/11_motores.mjs
const NIVEL = { sedan: 2, taxi: 1.9, suv: 1.9, pickup: 1.9, deportivo: 1.4, moto: 1, motoneta: 1.8, vocho: 1.8, combi: 1.6, microbus: 2.6, camion: 2.9, ws150: 1.8, ft150: 1.7, pulsar: 1.6, dominar: 1.7, cf450nk: 1.15, cf450sr: 1.15, panigale: 1, scout: 1.7, gs1250: 1.65, hayabusa: 1 };

let azar = 0x2545f491; const ruido = () => { azar ^= azar << 13; azar ^= azar >>> 17; azar ^= azar << 5; return azar * 4.656612873e-10; };
class Guia { constructor(m, sr) { this.n = max(2, round(m / C * sr)); this.f = new Float32Array(this.n); this.b = new Float32Array(this.n); this.i = 0; } }
class Paso { constructor() { this.x1 = this.x2 = this.y1 = this.y2 = 0; } banda(f, q, sr) { const w = TAU * min(f, sr * .45) / sr, a = sin(w) / (2 * q), n = 1 + a; this.b = a / n; this.a1 = -2 * Math.cos(w) / n; this.a2 = (1 - a) / n; return this; } da(x) { const y = this.b * (x - this.x2) - this.a1 * this.y1 - this.a2 * this.y2; this.x2 = this.x1; this.x1 = x; this.y2 = this.y1; this.y1 = y; return y; } }

export class Voz {
  constructor(tipo, sr, rl = 6000) {
    const c = this.c = MOTORES[tipo] || MOTORES.sedan; this.sr = sr; this.tipo = tipo; this.rl = rl; this.gan = c.gan * (NIVEL[tipo] || 1); this.n = c.of.length; this.ph = Math.random(); this.fa = new Float32Array(this.n).fill(1); this.am = new Float32Array(this.n).fill(1); this.pop = new Float32Array(this.n);
    this.pr = c.prim.map(m => new Guia(m, sr)); this.bc = c.b || c.of.map(() => 0); this.nb = max(...this.bc) + 1; this.ba = [];
    for (let b = 0; b < this.nb; b++) { const m = 1 + b * .035; this.ba.push({ n: this.bc.filter(x => x === b).length, su: 0, s: c.tubo.map(([l, a, g]) => ({ g: new Guia(l * m, sr), a, p: g, lf: 0, lb: 0 })), hp: 0, x1: 0, l1: 0, l2: 0, r: 0, o: 0 }); }
    this.r1 = new Paso().banda(c.fa, 1.6, sr); this.r2 = new Paso().banda(c.fa * 2.6, 2, sr); this.r3 = new Paso().banda(1500, .8, sr); this.mo = c.modos.map(([f, d]) => new Paso().banda(f, PI * f * d + .5, sr)); this.ve = new Paso().banda(950, .9, sr); this.ro = new Paso().banda(170, .55, sr); this.ch = new Paso().banda(980, 7, sr); this.ch2 = new Paso().banda(1630, 9, sr);
    this.rpm = 0; this.car = 0; this.gL = this.gR = 0; this.fi = 1; this.zL = this.zR = 0; this.le = 0; this.tw = this.tf = this.tg = 0; this.bo = 0; this.ad0 = 0; this.t = 0; this.lim = 0; this.cab = 0; this.sue = 0; this.ti = 0; this.arr = 0; this.esc = this.adm = 1; this.q = { rpm: 0, gas: 0, on: 1, gL: 0, gR: 0, fi: 1, vel: 0, der: 0, esc: 1, adm: 1, dop: 1, rev: 0 };
  }
  // arranque con marcha: gira el motor de arranque y prende
  arranca() { this.arr = .62; this.rpm = 0; }
  suma(L, R, n) {
    const { c, q, sr, pr, bc, ba, am, fa, pop } = this, N = this.n, dt = 1 / sr, k1 = 1 - exp(-dt / .014), k2 = 1 - exp(-dt / .022), k3 = 1 - exp(-dt / .03), AB = .31, rl = this.rl;
    if (q.gL + q.gR < 1e-4 && this.gL + this.gR < 1e-4) return; const est = q.rpm > .4 * rl;
    for (let i = 0; i < n; i++) {
      this.t += dt; let ob = q.on ? q.rpm : 0, ca = q.on ? q.gas : 0, chis = 1; const mar = this.arr > 0;
      if (mar) { this.arr -= dt; ob = 230 + 40 * sin(this.t * 26); ca = 0; chis = .06; this.rpm += (ob - this.rpm) * k1; if (this.arr <= 0) { this.rpm = q.rpm * 1.55; this.sue = .5; } }
      else if (this.sue > 0) { this.sue -= dt; ob = q.rpm * (1 + .55 * this.sue / .5); ca = max(ca, .45 * this.sue / .5); this.rpm += (ob - this.rpm) * k1; } else this.rpm += (ob - this.rpm) * (q.on ? k1 : dt * 4);
      if ((this.lim -= dt) < -.07 && q.rpm > rl * .975 && q.gas > .4) this.lim = .055; if (this.lim > 0) { ca = 0; chis = .25; }
      this.car += (ca - this.car) * k2; const car = this.car, rn = this.rpm / rl; this.le += (ruido() - this.le) * dt * 9; const vag = 1 + this.le * 14 * c.var * max(0, .45 - rn);
      const paso = this.rpm * vag * q.dop / 120 * dt; this.ph += paso; if (this.ph >= 1) this.ph -= 1; const vivo = this.rpm > 40 ? 1 : 0;
      const t1 = c.t * (1.35 - .6 * car), fz = (.34 + .66 * car) * (.62 + .38 * min(1, rn * 1.6)); let ad = 0, ex = 0; for (let b = 0; b < this.nb; b++) ba[b].su = 0;
      for (let k = 0; k < N; k++) {
        let f = this.ph + c.of[k]; if (f >= 1) f -= 1; const an = fa[k]; fa[k] = f;
        if (f < an && vivo) { am[k] = (1 + ruido() * c.var * (1.5 - car)) * chis; pop[k] = 0; if (c.pop && q.on && car < .12 && rn > .42 && Math.random() < c.pop * .16) pop[k] = 1.2 + Math.random() * 2.2; ex += c.tic * (.4 + .6 * rn) * (.7 + .3 * ruido()); }
        if (f >= .47 && an < .47) ex += c.tic * .7 * (.4 + .6 * rn); if (f >= .765 && an < .765) ex += c.det * am[k] * (.35 + .65 * car) * 1.6;
        const g = pr[k], j = g.i; let src = 0; if (f < AB) { const u = f / t1; src = am[k] * (fz * u * exp(1 - u) + .05 * (.4 + car) * sin(PI * f / AB)) * (1 + c.turb * ruido() * (.35 + .65 * car)); if (pop[k]) src += pop[k] * exp(-f * 26) * (.4 + .6 * ruido()); }
        g.sal = g.f[j]; const ent = g.b[j]; g.f[j] = src * vivo + ent * (f < AB ? .25 : .93); ba[bc[k]].su += g.sal;
        if (f >= .46 && f < .73) { const w = sin(PI * (f - .46) / .27) * (.10 + .90 * car) * vivo; ad += w; }
      }
      let e0 = 0, e1 = 0;
      for (let b = 0; b < this.nb; b++) { const B = ba[b], S = B.s, s0 = S[0], Yc = s0.a; let wb = s0.g.b[s0.g.i]; const pj = 2 * (B.su + Yc * wb) / (B.n + Yc); for (let k = 0; k < N; k++) if (bc[k] === b) { const g = pr[k]; g.b[g.i] = (pj - g.sal) * .97; if (++g.i >= g.n) g.i = 0; }
        let en = pj - wb; const m = S.length;
        for (let s = 0; s < m; s++) { const A = S[s], G = A.g, j = G.i; A.lf += (G.f[j] * A.p - A.lf) * .72; const f = A.lf; G.f[j] = en; if (s < m - 1) { const D = S[s + 1], v = D.g.b[D.g.i] * D.p; D.lb += (v - D.lb) * .72; const r = (A.a - D.a) / (A.a + D.a); en = f * (1 + r) - D.lb * r; G.b[j] = f * r + D.lb * (1 - r); } else { B.r += (f - B.r) * .55; G.b[j] = -.82 * B.r; en = f - .82 * B.r; } }
        for (let s = 0; s < m; s++) { const G = S[s].g; if (++G.i >= G.n) G.i = 0; }
        const hp = en - B.x1 + .9955 * B.hp; const d = (en - B.x1) * c.br; B.x1 = en; B.hp = hp; const y = hp * (1 - c.rad) + d * c.rad, cs = min(.9, 1 - exp(-TAU * c.sil * (.65 + .75 * car + .5 * rn) / sr)); B.l1 += (y - B.l1) * cs; B.l2 += (B.l1 - B.l2) * min(.95, cs * 1.8); if (b) e1 = B.l2; else e0 = B.l2; }
      if (this.nb === 1) e1 = e0;
      const nz = ruido(), am2 = c.adm * q.adm, da = paso > 1e-7 ? (this.ad0 - ad) / paso * .05 : 0, ai = (this.r1.da(da) * .55 + this.r2.da(da) * .6 + this.r3.da(ad * nz) * .35) * am2 * .5; this.ad0 = ad; let me = 0; for (let k = 0; k < this.mo.length; k++) me += this.mo[k].da(ex) * (3.2 - k * .45); me *= .8 * q.adm;
      if (c.vent) { this.tf += this.rpm * .55 / 60 * 28 * dt; if (this.tf > 1) this.tf -= 1; me += (this.ve.da(nz) * .5 + sin(TAU * this.tf) * .03) * c.vent * rn * rn * .9; }
      if (c.turbo) { this.bo += ((car * rn) - this.bo) * dt * 1.6; this.tw += (2200 + 5200 * this.bo) * dt; if (this.tw > 1) this.tw -= 1; me += sin(TAU * this.tw) * .035 * c.turbo * this.bo * (1 + .3 * nz); }
      if (q.rev) { this.tg += this.rpm / 60 * 11 * dt; if (this.tg > 1) this.tg -= 1; me += (sin(TAU * this.tg) + .4 * sin(TAU * 2 * this.tg)) * .035 * min(1, rn * 2.2); }
      if (mar) { this.tg += (330 + 60 * sin(this.t * 26)) * dt; if (this.tg > 1) this.tg -= 1; me += (this.tg - .5) * .16 * (.75 + .25 * sin(this.t * 26)) + nz * .012; }
      // piso y rechinido de llantas
      this.ti += (q.der - this.ti) * k3; const vv = min(1, q.vel / 45), pi = this.ro.da(nz) * .30 * vv * Math.sqrt(vv) + (this.ti > .02 ? (this.ch.da(nz) * 1.5 + this.ch2.da(nz) * .8 + sin(this.t * TAU * (760 + 90 * sin(this.t * 31) + 140 * this.ti)) * .05) * min(1, this.ti) * .34 : 0);
      this.esc += (q.esc - this.esc) * k3; const g = this.gan * (1.7 - .7 * car), es = this.esc * 4.6, a = (e0 * .80 + e1 * .20) * es, b = (e0 * .20 + e1 * .80) * es, x = tanh((a + ai + me) * g * c.sat) / c.sat * 1.25, y = tanh((b + ai + me) * g * c.sat) / c.sat * 1.25;
      this.gL += (q.gL - this.gL) * k3; this.gR += (q.gR - this.gR) * k3; this.fi += (q.fi - this.fi) * k3; const l = x * this.gL + pi * this.gL, r = y * this.gR + pi * this.gR; this.zL += (l - this.zL) * this.fi; this.zR += (r - this.zR) * this.fi; L[i] += this.zL; R[i] += this.zR;
    }
  }
}
// varias voces en una sola salida estéreo: 0 = tu vehículo, 1..3 = los más cercanos
export class Banco {
  constructor(sr) { this.sr = sr; this.v = []; }
  dice(m) { let v = this.v[m.i]; if (m.tipo && (!v || v.tipo !== m.tipo || m.nuevo)) { v = this.v[m.i] = new Voz(m.tipo, this.sr, m.rl); v.rpm = m.q?.rpm || 0; } if (!v) return; if (m.q) Object.assign(v.q, m.q); if (m.arranca) v.arranca(); }
  llena(L, R) { L.fill(0); R.fill(0); for (const v of this.v) v?.suma(L, R, L.length); }
}
if (typeof registerProcessor === 'function') registerProcessor('motores', class extends AudioWorkletProcessor { constructor() { super(); this.b = new Banco(sampleRate); this.port.onmessage = e => { for (const m of e.data) this.b.dice(m); }; } process(_, o) { const s = o[0]; if (s[1]) this.b.llena(s[0], s[1]); else { this.x ||= new Float32Array(s[0].length); this.b.llena(s[0], this.x); } return true; } });
