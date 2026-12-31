// Sala multijugador: misma lógica para el servidor local (Node) y para Cloudflare (Durable Object)
const MAX = 16, limpia = (s, n) => String(s ?? '').replace(/[\u0000-\u001f<>&"]/g, '').trim().slice(0, n), num = v => typeof v === 'number' && Number.isFinite(v) && Math.abs(v) < 1e6, fila = (L, n) => Array.isArray(L) && L.length === n && L.every(num);
export class Sala {
  constructor() { this.J = new Map(); this.id = this.nc = 0; }
  todos(o, menos) { const s = JSON.stringify(o); for (const [i, j] of this.J) if (i !== menos) j.manda(s); }
  lista() { this.todos({ t: 'lista', J: [...this.J].map(([id, j]) => ({ id, n: j.n, y: j.y, q: j.q, c: j.ca })) }); }
  entra(manda) { if (this.J.size >= MAX) { manda(JSON.stringify({ t: 'lleno' })); return 0; } const id = ++this.id; this.J.set(id, { manda, n: 'Jugador ' + id, c: 0, t: Date.now() }); manda(JSON.stringify({ t: 'yo', id })); return id; }
  // hockey de mesa: se juntan de dos en dos y cada quien solo le escribe a su rival
  suelta(id) { const j = this.J.get(id), r = j && this.J.get(j.hr); if (!j) return; j.hq = 0; j.hr = 0; if (r) { r.hr = 0; r.manda('{"t":"hs"}'); } }
  busca(id, j) { if (j.hr) return; for (const [i, r] of this.J) if (i !== id && r.hq) { r.hq = j.hq = 0; r.hr = id; j.hr = i; r.manda(JSON.stringify({ t: 'hp', con: id, n: j.n, s: 1 })); j.manda(JSON.stringify({ t: 'hp', con: i, n: r.n, s: 0 })); return; } j.hq = 1; const h = Date.now(); if (h - (j.hb || 0) > 20000) { j.hb = h; this.todos({ t: 'hb', n: j.n }, id); } }
  sale(id) { this.suelta(id); if (this.J.delete(id)) { this.todos({ t: 'sale', id }); this.lista(); } }
  mensaje(id, txt) { try { this.procesa(id, txt); } catch { } }
  procesa(id, txt) { const j = this.J.get(id); if (!j || typeof txt !== 'string' || txt.length > 3000) return; const h = Date.now(); if (h - j.t > 1000) { j.t = h; j.c = 0; } if (++j.c > 60) return; let m; try { m = JSON.parse(txt); } catch { return; }
    if (m.t === 'e') { if (Array.isArray(m.s) && m.s.length === 15 && m.s.every(num)) this.todos({ t: 'e', id, s: m.s }, id); }
    else if (m.t === 'hola') { j.n = limpia(m.n, 18) || j.n; if (fila(m.y, 11)) j.y = m.y.map(v => Math.max(0, Math.min(20, v | 0))); if (fila(m.q, 9)) j.q = m.q.map(v => Math.max(0, Math.min(20, v | 0))); if (Array.isArray(m.c) && m.c.length === 4 && m.c.every(v => typeof v === 'string' && /^([avmg][0-7]\d?)?$/.test(v))) j.ca = m.c; this.lista(); }
    else if (m.t === 'claxon') this.todos({ t: 'claxon', id }, id);
    else if (m.t === 'fin') { if (num(m.s)) this.todos({ t: 'fin', id, s: m.s }, id); }
    // no: estaba ocupado y no entra a la carrera k, para que no salga en la tabla de los demás
    else if (m.t === 'no') { if (num(m.k)) this.todos({ t: 'no', id, k: m.k }, id); }
    // futbol: b = en qué cancha y equipo estoy, p = pelota y vecinos, k = patada, g = gol
    else if (m.t === 'b') { if (num(m.c) && [-1, 0, 1].includes(m.e)) this.todos({ t: 'b', id, c: m.c, e: m.e }, id); }
    else if (m.t === 'k') { if (num(m.c) && fila(m.b, 6)) this.todos({ t: 'k', id, c: m.c, b: m.b }, id); }
    else if (m.t === 'g') { if (num(m.c) && [0, 1].includes(m.e) && num(m.q) && fila(m.m, 2)) this.todos({ t: 'g', id, c: m.c, e: m.e, q: m.q, m: m.m }, id); }
    else if (m.t === 'p') { if (num(m.c) && fila(m.b, 6) && fila(m.m, 2) && num(m.f) && Array.isArray(m.A) && m.A.length <= 14 && m.A.every(a => a === 0 || fila(a, 4))) this.todos({ t: 'p', id, c: m.c, b: m.b, m: m.m, f: m.f, h: m.h ? 1 : 0, A: m.A }, id); }
    // policías y ladrones: 1 empieza, 2 lo atraparon, 3 se escapó, 0 se cancela
    else if (m.t === 'f') { if (![0, 1, 2, 3].includes(m.x) || m.x === 1 && !fila(m.p, 2)) return; this.todos({ t: 'f', id, x: m.x, n: j.n, p: m.x === 1 ? m.p : 0, q: num(m.q) ? m.q : 0 }, id); }
    // algo que sale volando: 0 chancla, 1 mascota, 2 chorro, 3 confeti; solo para que se vea
    else if (m.t === 't') { if ([0, 1, 2, 3].includes(m.k) && fila(m.p, 3) && fila(m.v, 3)) this.todos({ t: 't', id, k: m.k, p: m.p, v: m.v }, id); }
    // golpe a otra persona: solo le llega a ella, con tope de daño; 0 avisa que quedó noqueada
    else if (m.t === 'z') { if (num(m.d) && fila(m.v, 2)) this.J.get(m.a)?.manda(JSON.stringify({ t: 'z', id, n: j.n, d: Math.max(0, Math.min(60, m.d | 0)), v: m.v.map(q => Math.max(-1, Math.min(1, q))) })); }
    else if (m.t === 'hq') m.s ? this.busca(id, j) : this.suelta(id);
    else if (m.t === 'hm') { if (j.hr && fila(m.d, 10)) this.J.get(j.hr)?.manda(JSON.stringify({ t: 'hm', d: m.d })); }
    else if (m.t === 'carrera') { const P = m.p; if (!Array.isArray(P) || P.length < 2 || P.length > 12 || !P.every(q => Array.isArray(q) && q.length === 2 && q.every(num))) return; this.todos({ t: 'carrera', k: ++this.nc, por: j.n, n: limpia(m.n, 50), id: limpia(m.id, 20), v: Math.max(1, Math.min(5, m.v | 0)), ll: Math.max(0, Math.min(2, m.ll | 0)), p: P, orden: [...this.J.keys()] }); } }
}
