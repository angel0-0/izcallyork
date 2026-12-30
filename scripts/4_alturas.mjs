// Alturas 2023 de Google Open Buildings 2.5D Temporal (CC BY 4.0): lee por rangos solo Izcalli
import proj4 from 'proj4'; import { fromUrl } from 'geotiff'; import { CAJA as C, guardar } from './comun.mjs';
const U = '+proj=utm +zone=14 +datum=WGS84 +units=m +no_defs'; const G = 'https://storage.googleapis.com/open-buildings-temporal-data/';
const p = [[C.w, C.s], [C.e, C.s], [C.w, C.n], [C.e, C.n]].map(q => proj4('WGS84', U, q));
const X0 = Math.min(...p.map(q => q[0])), X1 = Math.max(...p.map(q => q[0])), Y0 = Math.min(...p.map(q => q[1])), Y1 = Math.max(...p.map(q => q[1]));
const anio = process.argv[2] || '2023';
const man = await Promise.all(['85', '87'].map(async t => { const r = await fetch(`${G}v1/manifests/${t}_EPSG_32614_${anio}_06_30.json`); return r.ok ? r.json() : null; }));
if (process.argv[3] === 'ver') { const m = man[0]; console.log(Object.keys(m)); console.log(JSON.stringify(m).slice(0, 1800)); process.exit(); }
const src = [];
for (const m of man) if (m) for (const ts of m.tilesets) for (const s of ts.sources) {
  const a = s.affineTransform || ts.affineTransform; const d = s.dimensions || {}; src.push({ u: s.uris[0], a, d });
}
console.log('fuentes', src.length, 'caja', X0 | 0, Y0 | 0, X1 | 0, Y1 | 0); console.log(JSON.stringify(src[0]));
const usa = src.filter(s => { const x0 = s.a.translateX, y1 = s.a.translateY, x1 = x0 + s.d.width * s.a.scaleX, y0 = y1 + s.d.height * s.a.scaleY; return x1 > X0 && x0 < X1 && y1 > Y0 && y0 < Y1; });
console.log('tiles que tocan Izcalli', usa.length);

// nivel de 2 m por pixel (la resolución efectiva del dato es ~4 m); banda 1 = altura, 2 = presencia
import { leer } from './comun.mjs';
const NIV = 13, PX = 2, LADO = 2048;
const ed = leer('ms_edificios.json'), n = ed.length, alt = new Float32Array(n), pre = new Float32Array(n).fill(-1);
const cen = new Float64Array(n * 2), utm = proj4('WGS84', U);
// aproximación lineal local lon/lat -> UTM por celda, exacta a centímetros en huellas chicas
const pts = ed.map((a, i) => { const q = a.map(p => utm.forward(p)); let x = 0, y = 0; for (const p of q) { x += p[0]; y += p[1]; } x /= q.length; y /= q.length; cen[2 * i] = x; cen[2 * i + 1] = y; return q; });
console.log('proyectados', n, (performance.now() / 1000).toFixed(0) + 's');
const trozos = [];
await Promise.all(usa.map(async s => { const t = await fromUrl(G + 'v1/geotiffs/8' + s.u); const im = await t.getImage(NIV); const W = im.getWidth(), H = im.getHeight(), x0 = s.a.translateX, y1 = s.a.translateY;
  for (let r = 0; r < H; r += LADO) for (let c = 0; c < W; c += LADO) { const w = [c, r, Math.min(W, c + LADO), Math.min(H, r + LADO)]; const b = [x0 + w[0] * PX, y1 - w[3] * PX, x0 + w[2] * PX, y1 - w[1] * PX]; if (b[2] > X0 && b[0] < X1 && b[3] > Y0 && b[1] < Y1) trozos.push({ im, w, b, l: [] }); } }));
const C0 = 1000, idx = new Map(); for (let i = 0; i < n; i++) { const k = Math.floor(cen[2 * i] / C0) + ',' + Math.floor(cen[2 * i + 1] / C0); (idx.get(k) || idx.set(k, []).get(k)).push(i); }
for (const t of trozos) for (let a = Math.floor(t.b[0] / C0); a <= Math.floor(t.b[2] / C0); a++) for (let b = Math.floor(t.b[1] / C0); b <= Math.floor(t.b[3] / C0); b++) for (const i of idx.get(a + ',' + b) || []) if (cen[2 * i] >= t.b[0] && cen[2 * i] < t.b[2] && cen[2 * i + 1] >= t.b[1] && cen[2 * i + 1] < t.b[3]) t.l.push(i);
const cola = trozos.filter(t => t.l.length); console.log('trozos', cola.length, 'mosaicos', usa.length);
let hechos = 0, mal = 0;
async function obrero() { while (cola.length) { const t = cola.shift(); let R;
  for (let k = 0; k < 4 && !R; k++) try { R = await t.im.readRasters({ window: t.w }); } catch (e) { if (k === 3) { mal++; console.log('fallo', t.w.join(), e.message); } }
  if (!R) continue; const w = t.w[2] - t.w[0], h = t.w[3] - t.w[1];
  for (const i of t.l) { const v = [], P = pts[i], cx = cen[2 * i], cy = cen[2 * i + 1]; let p = 0, m = 0;
    const toma = (x, y) => { const c = Math.floor((x - t.b[0]) / PX), r = Math.floor((t.b[3] - y) / PX); if (c < 0 || r < 0 || c >= w || r >= h) return; const q = r * w + c, a = R[1][q]; if (a >= 0) { v.push(a); p += R[2][q]; m++; } };
    toma(cx, cy); for (const f of [.35, .7]) for (const q of P) toma(cx + (q[0] - cx) * f, cy + (q[1] - cy) * f);
    if (m) { p /= m; if (p > pre[i]) { v.sort((a, b) => a - b); pre[i] = p; alt[i] = v[Math.floor(v.length * .75)]; } } }
  if (++hechos % 20 === 0) console.log(hechos, (performance.now() / 1000).toFixed(0) + 's'); } }
await Promise.all(Array.from({ length: 10 }, obrero));
guardar(`alturas_${anio}.json`, { alt: Array.from(alt, v => Math.round(v * 10)), pre: Array.from(pre, v => Math.round(v * 100)) });
const con = Array.from(alt).filter((v, i) => pre[i] >= 0).sort((a, b) => a - b); console.log('con dato', con.length, 'fallos', mal, 'percentiles', [.05, .25, .5, .75, .95, .99, 1].map(q => con[Math.min(con.length - 1, Math.floor(con.length * q))].toFixed(1)).join(' '), 'presencia media', (pre.reduce((a, b) => a + b, 0) / n).toFixed(2));
