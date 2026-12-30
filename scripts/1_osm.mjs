// Descarga OpenStreetMap (ODbL) para el municipio
import { CAJA as C, guardar } from './comun.mjs';
const Q = b => ({
  vias: `(way["highway"](${b});way["railway"](${b}););out geom tags;`,
  edificios: `(way["building"](${b});relation["building"](${b});way["building:part"](${b}););out geom tags;`,
  areas: `(way["landuse"](${b});way["leisure"](${b});way["natural"](${b});way["amenity"](${b});way["waterway"](${b});way["aeroway"](${b});relation["landuse"](${b});relation["leisure"](${b});relation["natural"](${b});relation["amenity"](${b});way["shop"](${b});way["man_made"](${b});way["power"](${b});way["barrier"](${b}););out geom tags;`,
  puntos: `(node["place"](${b});node["name"]["amenity"](${b});node["name"]["shop"](${b});node["name"]["tourism"](${b});node["name"]["public_transport"](${b});node["name"]["railway"](${b});node["natural"="tree"](${b});node["power"="tower"](${b});node["highway"~"traffic_signals|bus_stop|street_lamp|crossing|speed_camera"](${b});node["traffic_calming"](${b});node["name"]["historic"](${b});node["name"]["office"](${b});node["name"]["leisure"](${b}););out;`,
});
// 'out ids' no trae los nodos: se piden aparte para la red vial (cruces exactos por coordenada)
const S = ['https://overpass-api.de/api/interpreter', 'https://overpass.kumi.systems/api/interpreter'];
const lons = [C.w, (C.w * 2 + C.e) / 3, (C.w + C.e * 2) / 3, C.e], lats = [C.s, (C.s + C.n) / 2, C.n];
const tareas = [], res = {};
for (let i = 0; i < 3; i++) for (let j = 0; j < 2; j++) for (const [k, q] of Object.entries(Q([lats[j], lons[i], lats[j + 1], lons[i + 1]].join(',')))) tareas.push([k, q, i + '-' + j]);
async function obrero(n) {
  while (tareas.length) {
    const [k, q, z] = tareas.shift(); let ok = false;
    for (let i = 0; i < 7 && !ok; i++) try {
      const r = await fetch(S[(n + i) % 2], { signal: AbortSignal.timeout(100000), method: 'POST', headers: { 'User-Agent': 'mapa-3d/1.0', 'Content-Type': 'application/x-www-form-urlencoded' }, body: 'data=' + encodeURIComponent(`[out:json][timeout:90];${q}`) });
      const t = await r.text(); if (!r.ok) throw Error(r.status + ''); const j = JSON.parse(t); if (j.remark) throw Error(j.remark);
      const m = res[k] ??= new Map(); for (const e of j.elements) m.set(e.type + e.id, e); ok = true; console.log(k, z, j.elements.length);
    } catch (e) { console.log(k, z, 'reintento', i, String(e.message).slice(0, 100)); await new Promise(r => setTimeout(r, 3000 + 3000 * i)); }
    if (!ok) { console.log('FALLO', k, z); process.exitCode = 1; }
  }
}
await Promise.all([0, 1, 2].map(obrero));
for (const [k, m] of Object.entries(res)) { guardar(`osm_${k}.json`, { elements: [...m.values()] }); console.log(k, 'total', m.size); }
