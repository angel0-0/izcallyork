// Huellas de Microsoft (ODbL): se leen por streaming y se guarda solo la zona
import zlib from 'zlib'; import readline from 'readline'; import { CAJA as C, pedir, guardar } from './comun.mjs';
const qk = (lat, lon, z = 9) => { const s = Math.sin(lat * Math.PI / 180), n = 2 ** z, x = Math.floor((lon + 180) / 360 * n), y = Math.floor((.5 - Math.log((1 + s) / (1 - s)) / (4 * Math.PI)) * n); let q = ''; for (let i = z; i > 0; i--) { const m = 1 << (i - 1); q += (x & m ? 1 : 0) + (y & m ? 2 : 0); } return q; };
const qs = new Set([[C.s, C.w], [C.s, C.e], [C.n, C.w], [C.n, C.e]].map(p => qk(...p))); console.log('cuadros', [...qs]);
const urls = []; for await (const l of readline.createInterface({ input: await pedir('https://minedbuildings.z5.web.core.windows.net/global-buildings/dataset-links.csv') })) { const c = l.split(','); if (c[0] === 'Mexico' && qs.has(c[1].padStart(9, '0'))) urls.push(c[2]); }
const out = [];
await Promise.all(urls.map(async u => {
  const g = await pedir(u); if (g.statusCode !== 200) throw Error('HTTP ' + g.statusCode);
  for await (const l of readline.createInterface({ input: g.pipe(zlib.createGunzip()) })) {
    if (!l) continue; const i = l.indexOf('[[['); if (i < 0) continue; const k = l.indexOf(',', i), lo = +l.slice(i + 3, k), la = parseFloat(l.slice(k + 1, k + 24));
    if (!(la > C.s && la < C.n && lo > C.w && lo < C.e)) continue;
    const a = JSON.parse(l).geometry.coordinates[0]; out.push(a.slice(0, -1).map(q => [+q[0].toFixed(7), +q[1].toFixed(7)]));
  }
  console.log('listo', u.slice(-70, -40));
}));
guardar('ms_edificios.json', out); console.log('edificios', out.length);
