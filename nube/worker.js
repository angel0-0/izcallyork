// Versión para Cloudflare: archivos estáticos + una sala por Durable Object. No está publicada; ver nube/LEEME.md
import { DurableObject } from 'cloudflare:workers'; import { Sala } from '../sala.mjs';
export class SalaDO extends DurableObject {
  constructor(c, e) { super(c, e); this.S = new Sala(); }
  async fetch() { const [cli, w] = Object.values(new WebSocketPair()); w.accept(); const id = this.S.entra(t => { try { w.send(t); } catch { } }); if (!id) w.close(); else { w.addEventListener('message', e => this.S.mensaje(id, e.data)); const f = () => this.S.sale(id); w.addEventListener('close', f); w.addEventListener('error', f); } return new Response(null, { status: 101, webSocket: cli }); }
}
export default { async fetch(q, e) { const u = new URL(q.url); if (u.pathname === '/sala') { if (q.headers.get('Upgrade') !== 'websocket') return new Response('WebSocket', { status: 426 }); let o = q.headers.get('Origin'); try { o = o && new URL(o).host; } catch { o = '?'; } if (o && o !== u.host) return new Response('Origen', { status: 403 }); return e.SALAS.get(e.SALAS.idFromName((u.searchParams.get('n') || 'izcalli').slice(0, 24))).fetch(q); } return e.ASSETS.fetch(q); } };
