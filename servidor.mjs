// Servidor local del juego: node servidor.mjs [puerto]
import http from 'http'; import fs from 'fs'; import path from 'path'; import { fileURLToPath } from 'url';
const RAIZ = path.join(path.dirname(fileURLToPath(import.meta.url)), 'web'), PUERTO = +process.argv[2] || 8123, HOST = process.argv.includes('--lan') ? '0.0.0.0' : '127.0.0.1';
const TIPO = { '.html': 'text/html; charset=utf-8', '.js': 'text/javascript; charset=utf-8', '.json': 'application/json', '.css': 'text/css', '.webp': 'image/webp', '.png': 'image/png', '.glb': 'model/gltf-binary', '.bin': 'application/octet-stream', '.svg': 'image/svg+xml' };
export const srv = http.createServer((q, r) => {
  let p; try { p = decodeURIComponent(new URL(q.url, 'http://x').pathname); } catch { r.writeHead(400).end(); return; } if (p.endsWith('/')) p += 'index.html';
  const f = path.join(RAIZ, p); if (!f.startsWith(RAIZ + path.sep)) { r.writeHead(403).end(); return; }
  fs.stat(f, (e, s) => { if (e || !s.isFile()) { r.writeHead(404).end('No existe'); return; } r.writeHead(200, { 'Content-Type': TIPO[path.extname(f)] || 'application/octet-stream', 'Content-Length': s.size, 'Cache-Control': 'no-cache' }); if (q.method === 'HEAD') return r.end(); fs.createReadStream(f).pipe(r); });
}).listen(PUERTO, HOST, () => console.log(`Izcalli 3D en http://localhost:${PUERTO}`));
