// Sala multijugador: misma lógica para el servidor local (Node) y para Cloudflare (Durable Object)
const MAX = 16, limpia = (s, n) => String(s ?? '').replace(/[\u0000-\u001f<>&"]/g, '').trim().slice(0, n), num = v => typeof v === 'number' && Number.isFinite(v) && Math.abs(v) < 1e6;
export class Sala {
  constructor() { this.J = new Map(); this.id = 0; }
  todos(o, menos) { const s = JSON.stringify(o); for (const [i, j] of this.J) if (i !== menos) j.manda(s); }
  lista() { this.todos({ t: 'lista', J: [...this.J].map(([id, j]) => ({ id, n: j.n })) }); }
  entra(manda) { if (this.J.size >= MAX) { manda(JSON.stringify({ t: 'lleno' })); return 0; } const id = ++this.id; this.J.set(id, { manda, n: 'Jugador ' + id, c: 0, t: Date.now() }); manda(JSON.stringify({ t: 'yo', id })); return id; }
  sale(id) { if (this.J.delete(id)) { this.todos({ t: 'sale', id }); this.lista(); } }
  mensaje(id, txt) { try { this.procesa(id, txt); } catch { } }
  procesa(id, txt) { const j = this.J.get(id); if (!j || typeof txt !== 'string' || txt.length > 3000) return; const h = Date.now(); if (h - j.t > 1000) { j.t = h; j.c = 0; } if (++j.c > 60) return; let m; try { m = JSON.parse(txt); } catch { return; }
    if (m.t === 'e') { if (Array.isArray(m.s) && m.s.length === 15 && m.s.every(num)) this.todos({ t: 'e', id, s: m.s }, id); }
    else if (m.t === 'hola') { j.n = limpia(m.n, 18) || j.n; this.lista(); }
    else if (m.t === 'claxon') this.todos({ t: 'claxon', id }, id);
    else if (m.t === 'fin') { if (num(m.s)) this.todos({ t: 'fin', id, s: m.s }, id); }
    else if (m.t === 'carrera') { const P = m.p; if (!Array.isArray(P) || P.length < 2 || P.length > 12 || !P.every(q => Array.isArray(q) && q.length === 2 && q.every(num))) return; this.todos({ t: 'carrera', por: j.n, n: limpia(m.n, 50), id: limpia(m.id, 20), v: Math.max(1, Math.min(5, m.v | 0)), ll: Math.max(0, Math.min(2, m.ll | 0)), p: P, orden: [...this.J.keys()] }); } }
}
