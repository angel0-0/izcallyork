// Constantes y utilidades compartidas
import https from 'https'; import fs from 'fs'; import path from 'path'; import { fileURLToPath } from 'url';
export const RAIZ = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
export const DATOS = path.join(RAIZ, 'datos');
// Izcalli + Cuautitlán, Tultitlán, Tepotzotlán y Atizapán completos
export const MUNI = { s: 19.5159, w: -99.4217, n: 19.7922, e: -99.0685 };
export const M = 0.004;
export const CAJA = { s: MUNI.s - M, w: MUNI.w - M, n: MUNI.n + M, e: MUNI.e + M };
export const ORIGEN = { lat: 19.655, lon: -99.232 };
const R = 6378137, K = Math.PI / 180;
const mLat = 111132.92 - 559.82 * Math.cos(2 * ORIGEN.lat * K) + 1.175 * Math.cos(4 * ORIGEN.lat * K);
const mLon = 111412.84 * Math.cos(ORIGEN.lat * K) - 93.5 * Math.cos(3 * ORIGEN.lat * K);
// x = este (m), y = norte (m) respecto al origen
export const aXY = (lon, lat) => [(lon - ORIGEN.lon) * mLon, (lat - ORIGEN.lat) * mLat];
export const aLL = (x, y) => [ORIGEN.lon + x / mLon, ORIGEN.lat + y / mLat];
export const pedir = (u, h = {}) => new Promise((r, j) => https.get(u, { headers: { 'User-Agent': 'mapa-3d/1.0', ...h } }, x => {
  if (x.statusCode >= 300 && x.statusCode < 400) return r(pedir(new URL(x.headers.location, u).href, h)); r(x); }).on('error', j));
export const texto = async x => { let s = ''; x.setEncoding('utf8'); for await (const c of x) s += c; return s; };
export const guardar = (n, d) => { fs.writeFileSync(path.join(DATOS, n), typeof d === 'string' || Buffer.isBuffer(d) ? d : JSON.stringify(d)); return n; };
export const leer = n => JSON.parse(fs.readFileSync(path.join(DATOS, n), 'utf8'));
