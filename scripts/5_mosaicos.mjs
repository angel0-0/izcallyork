// Convierte los datos crudos en lo que carga el explorador:
//   web/mundo/relieve.bin, red.bin, lugares.json, indice.json, agua.json y web/mundo/t/{i}_{j}.json
// Coordenadas locales en metros: x = este, y = norte. Los mosaicos guardan decímetros relativos a su esquina SO.
import fs from 'fs'; import path from 'path'; import pc from 'polygon-clipping';
import { RAIZ, DATOS, CAJA, aXY, leer } from './comun.mjs'; import { suelo as aSuelo } from './suelo.mjs';
const MUNDO = process.env.MUNDO || path.join(RAIZ, 'web', 'mundo'); // MUNDO=carpeta para generar aparte y comparar antes de pasarlo
 fs.mkdirSync(path.join(MUNDO, 't'), { recursive: true });
const t0 = performance.now(), log = (...a) => console.log(((performance.now() - t0) / 1000).toFixed(1) + 's', ...a);
const T = 500, PASO = 25;
let _s = 1234567; const azar = () => ((_s = Math.imul(_s ^ (_s >>> 15), 2246822507) + 0x9e3779b9 | 0), ((_s ^ (_s >>> 13)) >>> 0) / 4294967296);

// ---------- relieve ----------
const [cx0, cy0] = aXY(CAJA.w, CAJA.s), [cx1, cy1] = aXY(CAJA.e, CAJA.n);
const I0 = Math.floor(cx0 / T), I1 = Math.ceil(cx1 / T), J0 = Math.floor(cy0 / T), J1 = Math.ceil(cy1 / T);
const RX0 = I0 * T, RY0 = J0 * T, RW = (I1 - I0) * T / PASO + 1, RH = (J1 - J0) * T / PASO + 1;
const rejillaDe = dem => { const Z = new Float32Array(RW * RH);
  const a = aXY(dem.lon0, dem.lat0), b = aXY(dem.lon0 + dem.dlon, dem.lat0 + dem.dlat), sx = b[0] - a[0], sy = b[1] - a[1];
  for (let r = 0; r < RH; r++) for (let c = 0; c < RW; c++) {
    let u = (RX0 + c * PASO - a[0]) / sx, v = (RY0 + r * PASO - a[1]) / sy; u = Math.max(0, Math.min(dem.w - 1.001, u)); v = Math.max(0, Math.min(dem.h - 1.001, v));
    const i = u | 0, j = v | 0, f = u - i, g = v - j, q = j * dem.w + i;
    Z[r * RW + c] = (dem.z[q] * (1 - f) + dem.z[q + 1] * f) * (1 - g) + (dem.z[q + dem.w] * (1 - f) + dem.z[q + dem.w + 1] * f) * g;
  }
  return Z; };
let Z = rejillaDe(leer('relieve.json')); const inegi = fs.existsSync(path.join(DATOS, 'terreno.json')) ? rejillaDe(leer('terreno.json')) : null; // 3b_inegi.mjs
const desenfoque = (A, n) => { for (let k = 0; k < n; k++) for (const [dx, dy] of [[1, 0], [0, 1]]) { const B = new Float32Array(A.length); for (let r = 0; r < RH; r++) for (let c = 0; c < RW; c++) { const p = Math.max(0, r - dy) * RW + Math.max(0, c - dx), q = Math.min(RH - 1, r + dy) * RW + Math.min(RW - 1, c + dx); B[r * RW + c] = (A[p] + 2 * A[r * RW + c] + A[q]) / 4; } A = B; } return A; };

// ---------- edificios crudos ----------
const areaDe = P => { let s = 0; for (let i = 0, n = P.length; i < n; i++) { const a = P[i], b = P[(i + 1) % n]; s += a[0] * b[1] - b[0] * a[1]; } return s / 2; };
const centro = P => { let x = 0, y = 0; for (const p of P) { x += p[0]; y += p[1]; } return [x / P.length, y / P.length]; };
const dentro = (x, y, P) => { let d = false; for (let i = 0, j = P.length - 1; i < P.length; j = i++) { const a = P[i], b = P[j]; if ((a[1] > y) !== (b[1] > y) && x < (b[0] - a[0]) * (y - a[1]) / (b[1] - a[1]) + a[0]) d = !d; } return d; };
const simplifica = P => { if (P.length > 2) { const a = P[0], b = P[P.length - 1]; if (Math.hypot(a[0] - b[0], a[1] - b[1]) < .05) P = P.slice(0, -1); } const Q = []; for (let i = 0; i < P.length; i++) { const a = P[(i + P.length - 1) % P.length], b = P[i], c = P[(i + 1) % P.length]; const l = Math.hypot(b[0] - a[0], b[1] - a[1]); if (l < .3) continue; const k = Math.abs((b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])) / (Math.hypot(c[0] - a[0], c[1] - a[1]) || 1); if (k < .12 && P.length > 4) continue; Q.push(b); } return Q.length >= 3 ? Q : P; };
let edif = [];
{
  const ms = leer('ms_edificios.json'); const al = fs.existsSync(path.join(DATOS, 'alturas_2023.json')) ? leer('alturas_2023.json') : null;
  // año en que aparece cada edificio (0 = ya estaba en 2016): sin presencia al inicio, con presencia sostenida después
  const AN = [2016, 2017, 2018, 2019, 2020, 2021, 2022].map(y => fs.existsSync(path.join(DATOS, `alturas_${y}.json`)) ? leer(`alturas_${y}.json`).pre : null).concat([al?.pre]); const hayAn = AN.every(p => p && p.length === ms.length); if (!hayAn) log('sin línea de tiempo: faltan años');
  const med = AN.map(p => { let q = 0, c = 0; if (hayAn) for (const v of p) if (v >= 0) { q += v; c++; } return q / (c || 1); });
  // cada año se lleva al nivel de 2023 y se busca el salto que mejor separa antes y después (ruido medido: 6 %)
  const anio = i => { if (!hayAn) return 0; const p = AN.map((q, y) => q[i] < 0 ? -1 : q[i] * med[7] / med[y]); if (p.some(v => v < 0)) return 0; let my = 0, md = 0; for (let y = 1; y < 8; y++) { let a = 0, b = 0, mx = 0, mn = 999; for (let q = 0; q < y; q++) { a += p[q]; mx = Math.max(mx, p[q]); } for (let q = y; q < 8; q++) { b += p[q]; mn = Math.min(mn, p[q]); } a /= y; b /= 8 - y; if (a < 22 && mx < 34 && b >= 50 && mn >= 34 && b - a > md) { md = b - a; my = y; } } return my; };
  ms.forEach((a, i) => { let P = simplifica(a.map(q => aXY(q[0], q[1]))); let A = areaDe(P); if (A < 0) { P.reverse(); A = -A; } if (A < 9) return; const c = centro(P); edif.push({ P, A, c, h: al ? al.alt[i] / 10 : 0, pr: al ? al.pre[i] / 100 : -1, an: anio(i) }); });
}
log('huellas', edif.length);
const rejilla = (tam) => { const m = new Map(); return { m, k: (x, y) => Math.floor(x / tam) * 100003 + Math.floor(y / tam), pon(x, y, v) { const k = this.k(x, y); const l = m.get(k); l ? l.push(v) : m.set(k, [v]); }, cerca(x, y, r, f) { for (let i = Math.floor((x - r) / tam); i <= Math.floor((x + r) / tam); i++) for (let j = Math.floor((y - r) / tam); j <= Math.floor((y + r) / tam); j++) { const l = m.get(i * 100003 + j); if (l) for (const v of l) if (f(v) === true) return true; } } }; };
const geo = g => g.map(p => aXY(p.lon, p.lat));
// anillos exteriores de una relación multipolígono, uniendo tramos
const anillos = e => { if (e.type === 'way') return [geo(e.geometry)]; const S = (e.members || []).filter(m => m.geometry && m.role !== 'inner').map(m => geo(m.geometry)), R = []; const ig = (a, b) => Math.hypot(a[0] - b[0], a[1] - b[1]) < .2; while (S.length) { let r = S.shift(), ok = true; while (ok && !ig(r[0], r[r.length - 1])) { ok = false; for (let i = 0; i < S.length; i++) { const s = S[i], f = r[r.length - 1]; if (ig(s[0], f)) { r = r.concat(s.slice(1)); } else if (ig(s[s.length - 1], f)) { r = r.concat(s.slice(0, -1).reverse()); } else continue; S.splice(i, 1); ok = true; break; } } if (r.length > 3) R.push(r); } return R; };

// ---------- áreas ----------
const areasOSM = leer('osm_areas.json').elements, puntosOSM = leer('osm_puntos.json').elements;
const claseArea = t => {
  if (t.natural === 'water' || t.landuse === 'reservoir' || t.landuse === 'basin') return 'agua';
  if (t.leisure === 'pitch') return /soccer|football/.test(t.sport || '') ? 'futbol' : /basket|multi|tennis|volley/.test(t.sport || '') ? 'cancha' : 'pasto';
  if (t.leisure === 'track') return 'pista'; if (t.leisure === 'stadium' || t.leisure === 'sports_centre') return 'deporte';
  if (['park', 'garden', 'nature_reserve', 'dog_park', 'golf_course'].includes(t.leisure)) return 'parque';
  if (t.natural === 'wood' || t.landuse === 'forest' || t.natural === 'tree_row') return 'bosque';
  if (t.natural === 'scrub' || t.natural === 'grassland' || t.natural === 'heath' || t.landuse === 'meadow') return 'matorral';
  if (['grass', 'recreation_ground', 'village_green', 'greenfield'].includes(t.landuse)) return 'pasto';
  if (['farmland', 'orchard', 'farmyard', 'allotments', 'plant_nursery', 'greenhouse_horticulture'].includes(t.landuse)) return 'cultivo';
  if (t.landuse === 'cemetery' || t.amenity === 'grave_yard') return 'panteon';
  if (t.amenity === 'parking' || t.amenity === 'fuel' || t.amenity === 'bus_station') return 'estacionamiento';
  if (['school', 'university', 'college', 'kindergarten'].includes(t.amenity)) return 'escuela';
  if (['hospital', 'clinic', 'townhall', 'marketplace', 'courthouse', 'library', 'theatre'].includes(t.amenity)) return 'servicio';
  if (['industrial', 'logistics', 'railway', 'landfill', 'garages', 'port', 'depot'].includes(t.landuse) || t.man_made === 'works' || t.man_made === 'wastewater_plant') return 'industrial';
  if (['retail', 'commercial'].includes(t.landuse) || t.shop) return 'comercial'; if (t.landuse === 'residential') return 'habitacional';
  if (['brownfield', 'construction', 'quarry'].includes(t.landuse)) return 'terreno'; return null;
};
const areas = [], rios = [], lineasLuz = [], bardas = [];
for (const e of areasOSM) { const t = e.tags || {}; if (e.type === 'way' && !e.geometry) continue;
  if (e.type === 'way' && t.waterway && !(t.natural === 'water') && !/dam|dock|weir/.test(t.waterway)) { rios.push({ P: geo(e.geometry), w: t.waterway === 'river' ? 9 : t.waterway === 'canal' ? 6 : 3, tunel: !!t.tunnel }); continue; }
  if (t.power === 'line' || t.power === 'minor_line') { lineasLuz.push(geo(e.geometry)); continue; }
  if (t.barrier && ['wall', 'fence', 'retaining_wall'].includes(t.barrier)) { bardas.push(geo(e.geometry)); continue; }
  const c = claseArea(t); if (!c) continue; for (const R of anillos(e)) { const g = R[0], f = R[R.length - 1]; if (Math.hypot(g[0] - f[0], g[1] - f[1]) > 1) continue; const P = R.slice(0, -1), A = Math.abs(areaDe(P)); if (A > 4) areas.push({ c, P, A, n: t.name || '' }); } }
log('areas', areas.length, 'rios', rios.length);

// el modelo del satélite incluye techos: suelo.mjs los resta. 'antes' es el relieve suavizado con el que se asentaron los lugares hechos a mano
let urb = new Float32Array(RW * RH); for (const e of edif) { const c = Math.round((e.c[0] - RX0) / PASO), r = Math.round((e.c[1] - RY0) / PASO); if (c >= 0 && r >= 0 && c < RW && r < RH) urb[r * RW + c] += e.A / 625; }
urb = desenfoque(urb.map(v => Math.min(1, v)), 6); const Zs = desenfoque(Z, 14), Zm = desenfoque(Z, 2);
{ const antes = Z.map((_, i) => { const m = Math.min(1, urb[i] * 6); return Zm[i] * (1 - m) + (Zs[i] - 1.2) * m; }), fl = path.join(RAIZ, 'web', 'modelos', 'lugares', 'lugares.json'); const calles = leer('osm_vias.json').elements.filter(e => e.geometry && e.tags?.highway && !e.tags.bridge && !e.tags.tunnel && !/foot|steps|path|cycle|track|corridor|constr|propos/.test(e.tags.highway)).map(e => ({ P: geo(e.geometry), h: e.tags.highway.replace('_link', '') })); Z = aSuelo({ Z, RX0, RY0, PASO, RW, RH, desenfoque, dentro, edif, calles, inegi, lugares: fs.existsSync(fl) ? JSON.parse(fs.readFileSync(fl)) : [], antes, log }); }
// carreteras principales también piden suelo parejo; el agua se aplana
const agua = [];
const enRejilla = (P, f) => { let a = 1e9, b = 1e9, c = -1e9, d = -1e9; for (const p of P) { a = Math.min(a, p[0]); b = Math.min(b, p[1]); c = Math.max(c, p[0]); d = Math.max(d, p[1]); } for (let r = Math.max(0, Math.ceil((b - RY0) / PASO)); r <= Math.min(RH - 1, Math.floor((d - RY0) / PASO)); r++) for (let q = Math.max(0, Math.ceil((a - RX0) / PASO)); q <= Math.min(RW - 1, Math.floor((c - RX0) / PASO)); q++) if (dentro(RX0 + q * PASO, RY0 + r * PASO, P)) f(r * RW + q); };
for (const a of areas) if (a.c === 'agua' && a.A > 1500) { const l = []; enRejilla(a.P, i => l.push(i)); const h = l.length ? l.map(i => Z[i]).sort((x, y) => x - y)[Math.floor(l.length * .15)] : null; a.l = l; a.z = h; }
for (const a of areas) if (a.c === 'agua' && a.A > 1500 && a.z !== null && a.z !== undefined) for (const i of a.l) Z[i] = a.z - 2.2;
const H0 = 2230;
// misma triangulación que la malla: diagonal SO-NE
const suelo = (x, y) => { let u = (x - RX0) / PASO, v = (y - RY0) / PASO; u = Math.max(0, Math.min(RW - 1.001, u)); v = Math.max(0, Math.min(RH - 1.001, v)); const i = u | 0, j = v | 0, f = u - i, g = v - j, q = j * RW + i, a = Z[q], b = Z[q + 1], c = Z[q + RW], d = Z[q + RW + 1]; return f > g ? a + (b - a) * f + (d - b) * g : a + (d - c) * f + (c - a) * g; };
for (const a of areas) if (a.c === 'agua' && a.A > 1500) { let z = a.z; if (z == null) { z = Math.min(...a.P.map(p => suelo(...p))) + .15; } agua.push({ z: +(z - H0).toFixed(2), n: a.n, p: a.P.map(p => [+p[0].toFixed(1), +p[1].toFixed(1)]) }); }
{ const b = Buffer.alloc(24 + Z.length * 4); [RX0, RY0, PASO, RW, RH, H0].forEach((v, i) => b.writeInt32LE(v, i * 4)); for (let i = 0; i < Z.length; i++) b.writeFloatLE(Z[i] - H0, 24 + i * 4); fs.writeFileSync(path.join(MUNDO, 'relieve.bin'), b); }
fs.writeFileSync(path.join(MUNDO, 'agua.json'), JSON.stringify(agua)); log('relieve', RW, RH, 'cuerpos de agua', agua.length);

// ---------- red vial ----------
const CLS = ['motorway', 'trunk', 'primary', 'secondary', 'tertiary', 'unclassified', 'residential', 'living_street', 'service', 'track', 'busway', 'pedestrian', 'footway', 'path', 'steps', 'cycleway', 'raceway'];
const ANCHO = { motorway: [3.6, 2.4], trunk: [3.5, 1.6], primary: [3.4, 1], secondary: [3.3, .8], tertiary: [3.3, .8], unclassified: [3.3, .4], residential: [3.4, .6], living_street: [3, .4], service: [2.7, 0], track: [2, 0], busway: [3.6, .4], raceway: [5, 0] };
const viasOSM = leer('osm_vias.json').elements.filter(e => e.geometry && e.geometry.length > 1);
const nodo = new Map(), NX = [], NY = [], NU = []; const idNodo = p => { const k = p.lat.toFixed(7) + ',' + p.lon.toFixed(7); let i = nodo.get(k); if (i === undefined) { i = NX.length; nodo.set(k, i); const q = aXY(p.lon, p.lat); NX.push(q[0]); NY.push(q[1]); NU.push(0); } return i; };
const vias = [], rieles = [], sendas = []; const nombres = [''], iNom = new Map([['', 0]]); const nom = s => { let i = iNom.get(s); if (i === undefined) { i = nombres.length; nombres.push(s); iNom.set(s, i); } return i; };
for (const e of viasOSM) { const t = e.tags || {};
  if (t.railway) { if (['rail', 'light_rail'].includes(t.railway) && !t.tunnel) rieles.push({ P: geo(e.geometry), puente: !!t.bridge }); continue; }
  let h = t.highway, link = /_link$/.test(h); h = h.replace('_link', ''); const c = CLS.indexOf(h); if (c < 0 || t.area === 'yes' || t.tunnel === 'building_passage') continue;
  if (c >= 11 && c <= 15) { sendas.push({ c, P: geo(e.geometry), puente: !!t.bridge, w: c === 11 ? 5 : c === 15 ? 2.5 : 1.8 }); continue; }
  const uno = t.oneway === 'yes' || t.oneway === '1' || t.oneway === 'true' || h === 'motorway' && t.oneway !== 'no' || t.junction === 'roundabout' ? 1 : t.oneway === '-1' ? -1 : 0;
  let k = parseInt(t.lanes) || (uno ? ({ motorway: 3, trunk: 3, primary: 2, secondary: 2, tertiary: 2 }[h] || 1) : ({ motorway: 4, trunk: 4, primary: 4, secondary: 2 }[h] || 2)); if (link && !t.lanes) k = 1; if (!uno && k < 2 && c < 8) k = 2; k = Math.min(k, 6);
  const [al, ex] = ANCHO[h]; let w = parseFloat(t.width) || k * al + ex * (link ? .6 : 1); if (h === 'residential' && uno) w = 5.6; if (h === 'service') w = uno ? 3.6 : 5; w = Math.max(3, Math.min(w, 26));
  const ids = e.geometry.map(idNodo); if (uno < 0) ids.reverse(); for (const i of ids) NU[i]++; NU[ids[0]] += 5; NU[ids[ids.length - 1]] += 5;
  vias.push({ ids, c, link, w, k, uno: uno ? 1 : 0, n: nom(t.name || t.ref || ''), puente: !!t.bridge && t.bridge !== 'abandoned', capa: parseInt(t.layer) || 0, tierra: /unpaved|dirt|ground|gravel|compacted|sand|earth|grass/.test(t.surface || '') || c === 9, concreto: /concrete/.test(t.surface || ''), vel: parseInt(t.maxspeed) || 0, rot: t.junction === 'roundabout' }); }
log('vias', vias.length, 'nodos', NX.length, 'rieles', rieles.length);
// ¿el puente cruza otra vía? si solo pasa sobre un río, queda a nivel
const segs = rejilla(60); const ponSeg = (x0, y0, x1, y1, v) => { const n = Math.max(1, Math.ceil(Math.hypot(x1 - x0, y1 - y0) / 30)), vis = new Set(); for (let i = 0; i <= n; i++) { const x = x0 + (x1 - x0) * i / n, y = y0 + (y1 - y0) * i / n, k = segs.k(x, y); if (!vis.has(k)) { vis.add(k); segs.pon(x, y, v); } } };
vias.forEach((v, q) => { for (let i = 1; i < v.ids.length; i++) { const a = v.ids[i - 1], b = v.ids[i]; ponSeg(NX[a], NY[a], NX[b], NY[b], [NX[a], NY[a], NX[b], NY[b], q, v.w / 2]); } });
rieles.forEach(r => { if (!r.puente) for (let i = 1; i < r.P.length; i++) ponSeg(...r.P[i - 1], ...r.P[i], [...r.P[i - 1], ...r.P[i], -1, 2]); });
const cruza = (a, b, c, d, e, f, g, h) => { const D = (c - a) * (h - f) - (d - b) * (g - e); if (Math.abs(D) < 1e-9) return false; const t = ((e - a) * (h - f) - (f - b) * (g - e)) / D, u = ((e - a) * (d - b) - (f - b) * (c - a)) / D; return t > .001 && t < .999 && u > .001 && u < .999; };
const OFF = new Float32Array(NX.length); let nPuentes = 0;
vias.forEach((v, q) => { if (!v.puente) return; let hay = false; const mios = new Set(v.ids);
  for (let i = 1; i < v.ids.length && !hay; i++) { const a = v.ids[i - 1], b = v.ids[i], mx = (NX[a] + NX[b]) / 2, my = (NY[a] + NY[b]) / 2, r = Math.hypot(NX[a] - NX[b], NY[a] - NY[b]) / 2 + 2; segs.cerca(mx, my, r, s => { if (s[4] === q || s[4] >= 0 && vias[s[4]].puente && vias[s[4]].capa >= Math.max(1, v.capa)) return; if (cruza(NX[a], NY[a], NX[b], NY[b], s[0], s[1], s[2], s[3])) { hay = true; return true; } }); }
  v.alto = hay ? 6.2 * Math.max(1, Math.min(3, v.capa || 1)) : 0; if (hay) { nPuentes++; for (const i of mios) OFF[i] = Math.max(OFF[i], v.alto); } });
// rampas: la altura baja 6 % al alejarse del puente
const ady = new Map(); const une = (a, b, d) => { (ady.get(a) || ady.set(a, []).get(a)).push([b, d]); }; for (const v of vias) for (let i = 1; i < v.ids.length; i++) { const a = v.ids[i - 1], b = v.ids[i], d = Math.hypot(NX[a] - NX[b], NY[a] - NY[b]); une(a, b, d); une(b, a, d); }
const PEND = .06; { let cola = []; for (let i = 0; i < OFF.length; i++) if (OFF[i] > 0) cola.push(i); while (cola.length) { const sig = []; for (const a of cola) for (const [b, d] of ady.get(a) || []) { const z = OFF[a] - PEND * d; if (z > OFF[b] + .01) { OFF[b] = z; sig.push(b); } } cola = sig; } }
log('puentes elevados', nPuentes, 'nodos en rampa', OFF.filter(v => v > .1).length);
// parte las vías en tramos entre cruces
const tramos = []; vias.forEach((v, q) => { let ini = 0; for (let i = 1; i < v.ids.length; i++) if (i === v.ids.length - 1 || NU[v.ids[i]] > 1) { tramos.push({ v, q, ids: v.ids.slice(ini, i + 1) }); ini = i; } });
for (const t of tramos) { const { ids, v } = t; let P = ids.map(i => [NX[i], NY[i], OFF[i]]); const el = P.some(p => p[2] > .12); if (el) { const Q = []; for (let i = 0; i < P.length - 1; i++) { const a = P[i], b = P[i + 1], d = Math.hypot(b[0] - a[0], b[1] - a[1]), n = Math.max(1, Math.ceil(d / 10)); for (let k = 0; k < n; k++) { const f = k / n; Q.push([a[0] + (b[0] - a[0]) * f, a[1] + (b[1] - a[1]) * f, v.alto ? v.alto + (a[2] - v.alto) * (1 - f) + (b[2] - v.alto) * f : Math.max(0, a[2] - PEND * d * f, b[2] - PEND * d * (1 - f))]); } } Q.push(P[P.length - 1]); P = Q; } t.P = P; t.el = el; let L = 0; for (let i = 1; i < P.length; i++) L += Math.hypot(P[i][0] - P[i - 1][0], P[i][1] - P[i - 1][1]); t.L = L; }
log('tramos', tramos.length);

// ---------- edificios: une OSM, clasifica, separa de las calles ----------
const RE = rejilla(60); edif.forEach((e, i) => RE.pon(e.c[0], e.c[1], i)); const quita = new Uint8Array(edif.length), nuevos = [];
for (const e of leer('osm_edificios.json').elements) { const t = e.tags || {}; if (t['building:part'] && !t.building) continue; for (let P of anillos(e)) { P = simplifica(P); let A = areaDe(P); if (A < 0) { P.reverse(); A = -A; } if (A < 9) continue; const c = centro(P); let r = 0; for (const p of P) r = Math.max(r, Math.hypot(p[0] - c[0], p[1] - c[1])); let grande = false, hs = [];
  RE.cerca(c[0], c[1], r + 60, i => { const m = edif[i]; if (dentro(m.c[0], m.c[1], P)) { hs.push([m.h, m.A, m.an]); quita[i] = 1; } else if (dentro(c[0], c[1], m.P)) { if (m.A < A * 3) { hs.push([m.h, m.A, m.an]); quita[i] = 1; } else grande = true; } }); if (grande) continue;
  const nv = parseFloat(t['building:levels']); let h = parseFloat(t.height) || (nv ? nv * 3 + .4 : 0); hs.sort((a, b) => b[1] - a[1]); if (!h && hs.length) h = hs[0][0]; nuevos.push({ P, A, c, h, pr: 1, an: hs[0]?.[2] || 0, t, n: t.name || '' }); } }
edif = edif.filter((e, i) => !quita[i]).concat(nuevos); log('edificios tras unir OSM', edif.length, 'de OSM', nuevos.length);
const RA = rejilla(200); for (const a of areas) { let x0 = 1e9, y0 = 1e9, x1 = -1e9, y1 = -1e9; for (const p of a.P) { x0 = Math.min(x0, p[0]); x1 = Math.max(x1, p[0]); y0 = Math.min(y0, p[1]); y1 = Math.max(y1, p[1]); } a.b = [x0, y0, x1, y1]; for (let x = Math.floor(x0 / 200); x <= Math.floor(x1 / 200); x++) for (let y = Math.floor(y0 / 200); y <= Math.floor(y1 / 200); y++) RA.pon(x * 200 + 1, y * 200 + 1, a); }
const areaEn = (x, y, f) => { let r = null; RA.cerca(x, y, .01, a => { if (f(a) && x >= a.b[0] && x <= a.b[2] && y >= a.b[1] && y <= a.b[3] && (!r || a.A < r.A) && dentro(x, y, a.P)) r = a; }); return r; };
// segmentos definitivos con ancho para distancia a la calle
const SG = rejilla(40); for (const t of tramos) for (let i = 1; i < t.P.length; i++) { const a = t.P[i - 1], b = t.P[i], s = { a, b, w: t.v.w / 2, c: t.v.c, t, dx: b[0] - a[0], dy: b[1] - a[1], l: 0 }; s.l = Math.hypot(s.dx, s.dy) || 1e-6; const n = Math.max(1, Math.ceil(s.l / 20)), vis = new Set(); for (let k = 0; k <= n; k++) { const x = a[0] + s.dx * k / n, y = a[1] + s.dy * k / n, q = SG.k(x, y); if (!vis.has(q)) { vis.add(q); SG.pon(x, y, s); } } }
const dSeg = (x, y, s) => { let f = ((x - s.a[0]) * s.dx + (y - s.a[1]) * s.dy) / (s.l * s.l); f = f < 0 ? 0 : f > 1 ? 1 : f; const px = x - s.a[0] - s.dx * f, py = y - s.a[1] - s.dy * f; return [Math.hypot(px, py), px, py, f]; };
// ancho real: percentil bajo de la distancia a las casas de cada lado
for (const e of edif) for (let i = 0; i < e.P.length; i++) { const p = e.P[i], q = e.P[(i + 1) % e.P.length], mx = (p[0] + q[0]) / 2, my = (p[1] + q[1]) / 2; SG.cerca(mx, my, 12, s => { if (s.c < 5 || s.c > 8) return; const d = dSeg(mx, my, s); if (d[3] > .02 && d[3] < .98 && d[0] < 12) (s.t.ds ??= []).push(d[0]); }); }
let angostas = 0; for (const t of tramos) if (t.ds && t.ds.length > 3) { t.ds.sort((a, b) => a - b); const d = t.ds[Math.floor(t.ds.length * .2)]; const w = Math.max(3.4, Math.min(t.v.w, 2 * d - 1.8)); if (w < t.v.w - .2) angostas++; t.w = w; } for (const t of tramos) t.w ??= t.v.w;
for (const l of SG.m.values()) for (const s of l) s.w = s.t.w / 2;
log('calles ajustadas por las casas', angostas);
let empujados = 0, fuera = 0; const vivos = [];
for (const e of edif) { let mal = 0; for (let k = 0; k < 4; k++) { let bx = 0, by = 0, bm = 0; const prueba = (x, y) => SG.cerca(x, y, 14, s => { if (s.c === 9) return; const m = s.w + (s.c < 8 ? .7 : .2), d = dSeg(x, y, s); if (d[0] < m) { const f = m - d[0]; if (f > bm) { bm = f; const c = dSeg(e.c[0], e.c[1], s), l = c[0] || 1; bx = c[1] / l * f; by = c[2] / l * f; } } }); for (let i = 0; i < e.P.length; i++) { const p = e.P[i], q = e.P[(i + 1) % e.P.length]; const n = Math.max(1, Math.ceil(Math.hypot(q[0] - p[0], q[1] - p[1]) / 6)); for (let j = 0; j < n; j++) prueba(p[0] + (q[0] - p[0]) * j / n, p[1] + (q[1] - p[1]) * j / n); } mal = bm; if (bm < .05) break; if (k === 0) empujados++; if (bm > 6 && !e.t) break; const l = Math.hypot(bx, by), f = Math.min(1, 2.5 / (l || 1)); e.P = e.P.map(p => [p[0] + bx * f, p[1] + by * f]); e.c = [e.c[0] + bx * f, e.c[1] + by * f]; }
  if (mal > 1.2 && !e.n) { fuera++; continue; } if (areaEn(e.c[0], e.c[1], a => a.c === 'agua' && a.A > 1500)) { fuera++; continue; } vivos.push(e); }
edif = vivos; log('separados de la calle', empujados, 'descartados', fuera, 'quedan', edif.length);
// edificios atravesados por una calle: se les abre el paso; los pasillos de estacionamiento bajo techo de plazas grandes se quitan
{ const C = 25, CE = new Map(); edif.forEach((e, i) => { let x0 = 1e9, y0 = 1e9, x1 = -1e9, y1 = -1e9; for (const p of e.P) { x0 = Math.min(x0, p[0]); x1 = Math.max(x1, p[0]); y0 = Math.min(y0, p[1]); y1 = Math.max(y1, p[1]); } e.b = [x0, y0, x1, y1]; for (let a = Math.floor(x0 / C); a <= Math.floor(x1 / C); a++) for (let b = Math.floor(y0 / C); b <= Math.floor(y1 / C); b++) { const k = a * 65536 + b; (CE.get(k) || CE.set(k, []).get(k)).push(i); } });
  const toca = new Map(); let sin = 0, abiertos = 0; for (const t of tramos) { let n = 0; const mio = new Map(); for (let i = 1; i < t.P.length; i++) { const [a, b] = [t.P[i - 1], t.P[i]], l = Math.hypot(b[0] - a[0], b[1] - a[1]), q = Math.max(1, Math.round(l / 1.5)); for (let k = 0; k <= q; k++) { const x = a[0] + (b[0] - a[0]) * k / q, y = a[1] + (b[1] - a[1]) * k / q; n++; for (const j of CE.get(Math.floor(x / C) * 65536 + Math.floor(y / C)) || []) { const e = edif[j]; if (x < e.b[0] || x > e.b[2] || y < e.b[1] || y > e.b[3] || !dentro(x, y, e.P)) continue; const m = mio.get(j) || mio.set(j, { n: 0, s: new Set() }).get(j); m.n++; m.s.add(i); } } } for (const [j, m] of mio) if (t.v.c >= 8 && edif[j].A > 2500 && m.n > n * .3) { t.sin = 1; sin++; break; } if (!t.sin) for (const [j, m] of mio) (toca.get(j) || toca.set(j, []).get(j)).push([t, m.s]); }
  const otros = [], muere = new Set(); for (const [j, L] of toca) { const e = edif[j], cortes = []; for (const [t, S] of L) { const m = t.w / 2 + 1; for (const i of S) { const a = t.P[i - 1], b = t.P[i], l = Math.hypot(b[0] - a[0], b[1] - a[1]) || 1e-6, ux = (b[0] - a[0]) / l, uy = (b[1] - a[1]) / l, k = m * .6; const q = (x, y, s) => [x + uy * m * s, y - ux * m * s]; const A = [a[0] - ux * k, a[1] - uy * k], B = [b[0] + ux * k, b[1] + uy * k]; cortes.push([[q(...A, 1), q(...B, 1), q(...B, -1), q(...A, -1)]]); } } let R; try { R = pc.difference([e.P], ...cortes); } catch { continue; } muere.add(j); abiertos++; let g = 0; for (const [an] of R.sort((p, q) => Math.abs(areaDe(q[0])) - Math.abs(areaDe(p[0])))) { let P = simplifica(an.slice(0, -1).map(p => [p[0], p[1]])), A = areaDe(P); if (P.length < 3) continue; if (A < 0) { P.reverse(); A = -A; } if (A < 24) continue; otros.push({ ...e, P, A, c: centro(P), n: g++ ? '' : e.n }); } }
  edif = edif.filter((e, i) => !muere.has(i)).concat(otros); const T = tramos.filter(t => !t.sin); tramos.length = 0; for (const t of T) tramos.push(t); log('pasos abiertos', abiertos, 'en', otros.length, 'partes; pasillos bajo techo quitados', sin); }
// tipos: 0 casa, 1 departamentos, 2 comercio, 3 nave, 4 escuela, 5 iglesia, 6 techo, 7 servicio
const cuenta = Array(8).fill(0);
for (const e of edif) { const t = e.t || {}, b = t.building || ''; const z = areaEn(e.c[0], e.c[1], a => ['industrial', 'comercial', 'escuela', 'servicio', 'parque', 'deporte'].includes(a.c)); let k;
  if (/church|chapel|basilica|cathedral/.test(b) || t.amenity === 'place_of_worship') k = 5; else if (b === 'roof' || b === 'carport') k = 6; else if (/school|university|college|kindergarten/.test(b + (t.amenity || ''))) k = 4; else if (/industrial|warehouse|manufacture/.test(b)) k = 3; else if (/retail|commercial|supermarket|mall/.test(b) || t.shop) k = 2; else if (/apartments/.test(b)) k = 1; else if (/house|terrace|residential/.test(b)) k = 0;
  else if (z?.c === 'industrial') k = e.A > 220 ? 3 : 0; else if (z?.c === 'comercial') k = 2; else if (z?.c === 'escuela') k = 4; else if (z?.c === 'servicio') k = 7; else if (e.A > 1400) k = 3; else if (e.h > 9.5 && e.A > 90 && e.A < 900) k = 1; else if (e.A > 700) k = 2; else k = 0;
  let h = e.h; const seg = e.pr >= .25 && h > 2; if (!seg && !(e.t && h > 2)) h = k === 3 ? 8 : k === 2 ? 5.5 : k === 4 ? 6.4 : k === 1 ? 12 : e.A < 34 ? 2.8 : azar() < .62 ? 5.6 : azar() < .5 ? 2.9 : 8.3;
  if (k === 0) { const n = Math.max(1, Math.min(4, Math.round((h * 1.12) / 2.8))); h = n * 2.75 + .3 + azar() * .5; } else if (k === 1) { const n = Math.max(3, Math.round(h * 1.1 / 2.8)); h = n * 2.8 + .6; } else h = Math.max(k === 3 ? 6 : 3.4, h); if (k === 6) h = Math.max(4, Math.min(h, 7));
  e.k = k; e.H = Math.min(h, 90); cuenta[k]++;
  // fachadas: lados que miran a una calle cercana
  e.f = 0; let mejor = 1e9, im = -1; for (let i = 0; i < Math.min(30, e.P.length); i++) { const p = e.P[i], q = e.P[(i + 1) % e.P.length], l = Math.hypot(q[0] - p[0], q[1] - p[1]); if (l < 2.2) continue; const nx = (q[1] - p[1]) / l, ny = -(q[0] - p[0]) / l, mx = (p[0] + q[0]) / 2, my = (p[1] + q[1]) / 2; SG.cerca(mx, my, 16, s => { if (s.c > 8) return; const d = dSeg(mx, my, s); if (d[0] > 16 + s.w || !d[0]) return; const co = -(d[1] * nx + d[2] * ny) / d[0]; if (co > .75) { if (d[0] - s.w < 9) e.f |= 1 << i; if (d[0] < mejor) { mejor = d[0]; im = i; } } }); } if (!e.f && im >= 0) e.f = 1 << im; }
log('tipos casa/depto/comercio/nave/escuela/iglesia/techo/servicio', cuenta.join(' '));

// ---------- mosaicos ----------
const M = new Map(); const mos = (i, j) => { if (i < I0 || i >= I1 || j < J0 || j >= J1) return null; const k = i + '_' + j; let m = M.get(k); if (!m) M.set(k, m = { i, j, b: [], n: {}, r: [], e: [], a: [], t: [], p: [], v: [], s: [], w: [], c: [], l: [] }); return m; };
const dm = v => Math.round(v * 10);
const ocup = rejilla(20); edif.forEach(e => { let r = 0; for (const p of e.P) r = Math.max(r, Math.hypot(p[0] - e.c[0], p[1] - e.c[1])); for (let x = -r; x <= r + 19; x += 20) for (let y = -r; y <= r + 19; y += 20) ocup.pon(e.c[0] + Math.min(x, r), e.c[1] + Math.min(y, r), e); });
const libre = (x, y, r = 1) => !ocup.cerca(x, y, .01, e => { if (dentro(x, y, e.P)) return true; for (let i = 0; i < e.P.length; i++) { const a = e.P[i], b = e.P[(i + 1) % e.P.length], dx = b[0] - a[0], dy = b[1] - a[1], l = dx * dx + dy * dy || 1; let f = ((x - a[0]) * dx + (y - a[1]) * dy) / l; f = f < 0 ? 0 : f > 1 ? 1 : f; if (Math.hypot(x - a[0] - dx * f, y - a[1] - dy * f) < r) return true; } });
const enVia = (x, y, m) => SG.cerca(x, y, 16, s => !s.t.sin && dSeg(x, y, s)[0] < s.w + m || undefined) === true;
for (const e of edif) { const m = mos(Math.floor(e.c[0] / T), Math.floor(e.c[1] / T)); if (!m) continue; const ox = m.i * T, oy = m.j * T; if (e.n) m.n[m.b.length] = e.n; m.b.push([e.k, dm(e.H) + 1000 * (e.an || 0), e.f, ...e.P.flatMap(p => [dm(p[0] - ox), dm(p[1] - oy)])]); }
// recorte de polígonos y líneas a cada mosaico con margen
const recorta = (P, x0, y0, x1, y1) => { const lado = (P, f, g) => { const R = []; for (let i = 0; i < P.length; i++) { const a = P[i], b = P[(i + 1) % P.length], fa = f(a), fb = f(b); if (fa) R.push(a); if (fa !== fb) R.push(g(a, b)); } return R; }; const X = v => (a, b) => [v, a[1] + (b[1] - a[1]) * (v - a[0]) / (b[0] - a[0])], Y = v => (a, b) => [a[0] + (b[0] - a[0]) * (v - a[1]) / (b[1] - a[1]), v]; P = lado(P, p => p[0] >= x0, X(x0)); if (P.length) P = lado(P, p => p[0] <= x1, X(x1)); if (P.length) P = lado(P, p => p[1] >= y0, Y(y0)); if (P.length) P = lado(P, p => p[1] <= y1, Y(y1)); return P; };
const porMosaico = (P, m, f) => { let x0 = 1e9, y0 = 1e9, x1 = -1e9, y1 = -1e9; for (const p of P) { x0 = Math.min(x0, p[0]); x1 = Math.max(x1, p[0]); y0 = Math.min(y0, p[1]); y1 = Math.max(y1, p[1]); } for (let i = Math.floor((x0 - m) / T); i <= Math.floor((x1 + m) / T); i++) for (let j = Math.floor((y0 - m) / T); j <= Math.floor((y1 + m) / T); j++) f(i, j); };
const trozosLinea = (P, i, j, m) => { const x0 = i * T - m, y0 = j * T - m, x1 = x0 + T + 2 * m, y1 = y0 + T + 2 * m, R = []; let r = null; for (let k = 1; k < P.length; k++) { const a = P[k - 1], b = P[k]; if (Math.max(a[0], b[0]) >= x0 && Math.min(a[0], b[0]) <= x1 && Math.max(a[1], b[1]) >= y0 && Math.min(a[1], b[1]) <= y1) { if (r) r.push(b); else R.push(r = [a, b]); } else r = null; } return R; };
for (const a of areas) porMosaico(a.P, 0, (i, j) => { const P = recorta(a.P, i * T - 6, j * T - 6, (i + 1) * T + 6, (j + 1) * T + 6); if (P.length < 3) return; const m = mos(i, j); if (m) m.a.push([a.c, ...P.flatMap(p => [dm(p[0] - i * T), dm(p[1] - j * T)])]); });
const orden = ['habitacional', 'industrial', 'comercial', 'terreno', 'cultivo', 'matorral', 'bosque', 'escuela', 'servicio', 'panteon', 'parque', 'deporte', 'pasto', 'estacionamiento', 'pista', 'futbol', 'cancha', 'agua'];
for (const m of M.values()) m.a.sort((a, b) => orden.indexOf(a[0]) - orden.indexOf(b[0]));
tramos.forEach((t, q) => { const { v } = t; const bandera = (v.uno ? 1 : 0) | (v.tierra ? 2 : 0) | (v.link ? 4 : 0) | (v.concreto ? 8 : 0) | (v.puente && v.alto ? 16 : 0); porMosaico(t.P, 14, (i, j) => { for (const L of trozosLinea(t.P, i, j, 14)) { const m = mos(i, j); if (!m) continue; m.r.push([v.c, dm(t.w), v.k, bandera, t.el ? 1 : 0, ...L.flatMap(p => [dm(p[0] - i * T), dm(p[1] - j * T)])]); } });
  if (t.el) { const c = t.P[t.P.length >> 1], m = mos(Math.floor(c[0] / T), Math.floor(c[1] / T)); if (m) m.e.push([v.c, dm(t.w), v.k, bandera, ...t.P.flatMap(p => [dm(p[0] - m.i * T), dm(p[1] - m.j * T), dm(p[2])])]); } });
const lin = (L, k, mk) => { for (const o of L) porMosaico(o.P, 8, (i, j) => { for (const s of trozosLinea(o.P, i, j, 8)) { const m = mos(i, j); if (m) m[k].push([...mk(o), ...s.flatMap(p => [dm(p[0] - i * T), dm(p[1] - j * T)])]); } }); };
lin(sendas, 's', o => [o.c, dm(o.w)]); lin(rieles, 'v', o => [o.puente ? 1 : 0]); lin(rios.filter(r => !r.tunel), 'w', o => [dm(o.w)]); // las bardas se abren donde pasa una calle: ahí está la entrada
const conPaso = []; let cortes = 0; for (const P of bardas) { let r = null; for (let i = 1; i < P.length; i++) { const a = P[i - 1], b = P[i], l = Math.hypot(b[0] - a[0], b[1] - a[1]), q = Math.max(1, Math.ceil(l / .6)); for (let k = 0; k < q; k++) { const u = [a[0] + (b[0] - a[0]) * k / q, a[1] + (b[1] - a[1]) * k / q], v = [a[0] + (b[0] - a[0]) * (k + 1) / q, a[1] + (b[1] - a[1]) * (k + 1) / q]; if (enVia((u[0] + v[0]) / 2, (u[1] + v[1]) / 2, .5)) { if (r) { cortes++; r = null; } continue; } if (!r) { conPaso.push(r = [u, v]); r.nuevo = i; } else if (r.nuevo === i) r[r.length - 1] = v; else { r.push(v); r.nuevo = i; } } } } const buenas = conPaso.filter(r => { let l = 0; for (let i = 1; i < r.length; i++) l += Math.hypot(r[i][0] - r[i - 1][0], r[i][1] - r[i - 1][1]); return l > 1.5; });
lin(buenas.map(P => ({ P })), 'c', () => [0]); log('bardas', bardas.length, 'abiertas en', cortes, 'puntos');
log('mosaicos', M.size);
// vegetación y postes
const ponArbol = (x, y, s) => { const m = mos(Math.floor(x / T), Math.floor(y / T)); if (m && m.t.length < 9000) m.t.push(dm(x - m.i * T), dm(y - m.j * T), Math.round(s * 10)); };
for (const p of puntosOSM) if (p.tags?.natural === 'tree') { const q = aXY(p.lon, p.lat); if (!enVia(q[0], q[1], .3)) ponArbol(q[0], q[1], 6 + azar() * 4); }
const DENS = { parque: 190, bosque: 110, matorral: 520, pasto: 900, panteon: 420, escuela: 700, deporte: 900, servicio: 900, habitacional: 0 };
for (const a of areas) { const d = DENS[a.c]; if (!d || a.A > 3e7) continue; const n = Math.min(60000, Math.floor(a.A / d)); for (let i = 0; i < n; i++) { const x = a.b[0] + azar() * (a.b[2] - a.b[0]), y = a.b[1] + azar() * (a.b[3] - a.b[1]); if (!dentro(x, y, a.P) || !libre(x, y, 2) || enVia(x, y, 1.5) || areaEn(x, y, b => ['agua', 'futbol', 'cancha', 'pista', 'estacionamiento'].includes(b.c))) continue; ponArbol(x, y, (a.c === 'matorral' ? 2.5 : 5) + azar() * 5); } }
// sierra sin mapear: árboles y matorral donde el terreno sube y no hay ciudad
for (let r = 0; r < RH - 1; r++) for (let c = 0; c < RW - 1; c++) { const i = r * RW + c, pen = Math.hypot(Z[i + 1] - Z[i], Z[i + RW] - Z[i]) / PASO; if (urb[i] < .01 && Z[i] > 2330 && azar() < Math.min(.85, .12 + pen * 2.2)) { const x = RX0 + (c + azar()) * PASO, y = RY0 + (r + azar()) * PASO; if (libre(x, y, 3) && !enVia(x, y, 2)) ponArbol(x, y, 3 + azar() * 4); } }
let nP = 0; for (const t of tramos) { if (t.el || t.v.c > 7 || t.L < 12) continue; const urbano = t.ds && t.ds.length > 4 || t.v.c < 5; if (!urbano) continue; let d = 6 + azar() * 10, dA = 3 + azar() * 8, ac = 0; const lado = (t.q * 7 + t.ids[0]) % 2 ? 1 : -1; const grande = t.v.c < 5;
  for (let i = 1; i < t.P.length; i++) { const a = t.P[i - 1], b = t.P[i], l = Math.hypot(b[0] - a[0], b[1] - a[1]); if (l < .1) continue; const ux = (b[0] - a[0]) / l, uy = (b[1] - a[1]) / l;
    while (d < ac + l) { const f = d - ac, o = (t.w / 2 + .55) * lado, x = a[0] + ux * f - uy * o, y = a[1] + uy * f + ux * o; if (libre(x, y, .15) && !enVia(x, y, .2)) { const m = mos(Math.floor(x / T), Math.floor(y / T)); if (m) { m.p.push(dm(x - m.i * T), dm(y - m.j * T), Math.round(((Math.atan2(uy, ux) + (lado > 0 ? -Math.PI / 2 : Math.PI / 2)) * 100)), grande ? 1 : 0, t.q); nP++; } } d += grande ? 38 : 32; }
    while (dA < ac + l) { const f = dA - ac, s = azar() < .5 ? 1 : -1, o = (t.w / 2 + 1.1 + azar() * .6) * s, x = a[0] + ux * f - uy * o, y = a[1] + uy * f + ux * o; if (azar() < (grande ? .62 : .4) && libre(x, y, .7) && !enVia(x, y, .5)) ponArbol(x, y, 3.2 + azar() * (grande ? 5 : 3)); dA += (grande ? 11 : 13) + azar() * 12; } ac += l; } }
log('postes', nP);
for (const L of lineasLuz) for (const p of L) { const m = mos(Math.floor(p[0] / T), Math.floor(p[1] / T)); if (m) m.l.push(dm(p[0] - m.i * T), dm(p[1] - m.j * T)); }
const semaf = puntosOSM.filter(p => p.tags?.highway === 'traffic_signals').map(p => aXY(p.lon, p.lat).map(v => +v.toFixed(1))), topes = puntosOSM.filter(p => /bump|hump|table|cushion|yes/.test(p.tags?.traffic_calming || '')).map(p => aXY(p.lon, p.lat).map(v => +v.toFixed(1)));
for (const f of fs.readdirSync(path.join(MUNDO, 't'))) fs.unlinkSync(path.join(MUNDO, 't', f));
let bytes = 0; const ind = []; for (const m of M.values()) { const { i, j, ...d } = m; for (const k of Object.keys(d)) if (Array.isArray(d[k]) ? !d[k].length : !Object.keys(d[k]).length) delete d[k]; const s = JSON.stringify(d); bytes += s.length; fs.writeFileSync(path.join(MUNDO, 't', i + '_' + j + '.json'), s); ind.push([i, j, m.b.length]); }
log('mosaicos escritos', ind.length, (bytes / 1e6).toFixed(0) + ' MB');

// ---------- red para tráfico, carreras y buscador ----------
{ const usados = new Map(), nx = [], ny = []; const nuevo = i => { let k = usados.get(i); if (k === undefined) { usados.set(i, k = nx.length); nx.push(NX[i]); ny.push(NY[i]); } return k; }; const E = tramos.filter(t => t.v.c !== 11); const np = E.reduce((s, t) => s + t.P.length, 0); const A = new Uint32Array(E.length), B = new Uint32Array(E.length), S = new Uint32Array(E.length + 1), C = new Uint8Array(E.length), K = new Uint8Array(E.length), F = new Uint8Array(E.length), W = new Float32Array(E.length), N = new Uint32Array(E.length), VL = new Uint8Array(E.length), PT = new Float32Array(np * 3); let o = 0;
  E.forEach((t, i) => { A[i] = nuevo(t.ids[0]); B[i] = nuevo(t.ids[t.ids.length - 1]); S[i] = o; C[i] = t.v.c; K[i] = t.v.k; F[i] = (t.v.uno ? 1 : 0) | (t.v.tierra ? 2 : 0) | (t.v.link ? 4 : 0) | (t.el ? 8 : 0) | (t.v.rot ? 16 : 0) | (t.v.puente && t.v.alto ? 32 : 0); W[i] = t.w; N[i] = t.v.n; VL[i] = t.v.vel; for (const p of t.P) { PT[o * 3] = p[0]; PT[o * 3 + 1] = p[1]; PT[o * 3 + 2] = p[2]; o++; } }); S[E.length] = o;
  const ND = new Float32Array(nx.length * 2); nx.forEach((x, i) => { ND[2 * i] = x; ND[2 * i + 1] = ny[i]; }); const partes = { ND, A, B, S, W, N, PT, C, K, F, VL }, cab = {}; let off = 0; const buf = []; for (const [k, v] of Object.entries(partes)) { const b = Buffer.from(v.buffer, v.byteOffset, v.byteLength), r = (4 - b.length % 4) % 4; cab[k] = [v.constructor.name, off, v.length]; buf.push(b, Buffer.alloc(r)); off += b.length + r; }
  let h = Buffer.from(JSON.stringify(cab)); h = Buffer.concat([h, Buffer.alloc((4 - h.length % 4) % 4, 32)]); const l = Buffer.alloc(4); l.writeUInt32LE(h.length); fs.writeFileSync(path.join(MUNDO, 'red.bin'), Buffer.concat([l, h, ...buf])); log('red: tramos', E.length, 'nodos', nx.length, 'puntos', np); }
const lug = []; const vistos = new Set(); const pon = (n, tipo, x, y) => { if (!n) return; const k = n + '|' + Math.round(x / 400) + '|' + Math.round(y / 400); if (vistos.has(k)) return; vistos.add(k); lug.push([n, tipo, Math.round(x), Math.round(y)]); };
for (const p of puntosOSM) if (p.tags?.name) { const q = aXY(p.lon, p.lat), t = p.tags; pon(t.name, t.place ? 'colonia' : t.amenity || t.shop || t.tourism || t.historic || t.leisure || 'lugar', ...q); }
for (const a of areasOSM) if (a.tags?.name && (a.geometry || a.members)) { const R = anillos(a)[0]; if (R) { const c = centro(R), t = a.tags; pon(t.name, t.landuse === 'residential' ? 'colonia' : t.leisure || t.amenity || t.natural || t.shop || t.landuse || 'lugar', ...c); } }
for (const e of edif) if (e.n) pon(e.n, 'edificio', ...e.c);
{ const pv = new Map(); for (const t of tramos) { const n = nombres[t.v.n]; if (!n) continue; const o = pv.get(n + '|' + Math.round(t.P[0][0] / 3000) + '|' + Math.round(t.P[0][1] / 3000)); if (!o || t.L > o.L) pv.set(n + '|' + Math.round(t.P[0][0] / 3000) + '|' + Math.round(t.P[0][1] / 3000), t); } for (const t of pv.values()) { const p = t.P[t.P.length >> 1]; pon(nombres[t.v.n], 'calle', p[0], p[1]); } }
const munis = leer('osm_municipios.json').elements.map(e => ({ n: e.tags.name, p: anillos(e).map(R => R.filter((_, i) => i % 3 === 0).map(p => p.map(Math.round))) }));
for (const l of lug) l[0] = l[0].replace(/[\p{Extended_Pictographic}\uFE0F]/gu, m => '™®©'.includes(m) ? m : '').trim(); fs.writeFileSync(path.join(MUNDO, 'lugares.json'), JSON.stringify(lug)); let sup; try { sup = JSON.parse(fs.readFileSync(path.join(MUNDO, 'indice.json'))).sup; } catch { } fs.writeFileSync(path.join(MUNDO, 'indice.json'), JSON.stringify({ sup, T, I0, I1, J0, J1, H0, mosaicos: ind, nombres, munis, semaf, topes, edificios: edif.length, anios: edif.reduce((a, e) => (a[e.an || 0]++, a), Array(8).fill(0)) }));
log('lugares', lug.length, 'listo');
