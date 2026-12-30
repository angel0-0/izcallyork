// Versión para Cloudflare: archivos estáticos + una sala por Durable Object. No está publicada; ver nube/LEEME.md
import { DurableObject } from 'cloudflare:workers'; import { Sala } from '../sala.mjs';
export class SalaDO extends DurableObject {
  constructor(c, e) { super(c, e); this.S = new Sala(); this.W = new Map(); }
  // pregunta a quien lleva rato callado y suelta a quien no contesta (un teléfono que se apagó); si no queda nadie, el reloj se detiene
  late() { const h = Date.now(); for (const [w, q] of [...this.W]) { if (h - q.t > 60000) { q.fuera(); try { w.close(1001, 'sin respuesta'); } catch { } } else if (h - q.t > 20000) try { w.send('{"t":"l"}'); } catch { } } if (!this.W.size) { clearInterval(this.r); this.r = 0; } }
  async fetch(q) { const ip = q.headers.get('CF-Connecting-IP') || ''; if (ip && [...this.W.values()].filter(o => o.ip === ip).length >= 8) return new Response('Demasiadas conexiones', { status: 429 });
    const [cli, w] = Object.values(new WebSocketPair()); w.accept(); const id = this.S.entra(t => { try { w.send(t); } catch { } }); if (!id) w.close(); else { const f = () => { if (this.W.delete(w)) this.S.sale(id); }, o = { ip, t: Date.now(), fuera: f }; this.W.set(w, o); this.r ||= setInterval(() => this.late(), 15000); w.addEventListener('message', e => { o.t = Date.now(); this.S.mensaje(id, e.data); }); w.addEventListener('close', f); w.addEventListener('error', f); }
    return new Response(null, { status: 101, webSocket: cli }); }
}
export default { async fetch(q, e) { const u = new URL(q.url); if (u.pathname === '/sala') { if (q.headers.get('Upgrade') !== 'websocket') return new Response('WebSocket', { status: 426 }); let o = q.headers.get('Origin'); try { o = o && new URL(o).host; } catch { o = '?'; } if (o && o !== u.host) return new Response('Origen', { status: 403 }); return e.SALAS.get(e.SALAS.idFromName((u.searchParams.get('n') || 'izcalli').slice(0, 24))).fetch(q); } return e.ASSETS.fetch(q); } };
