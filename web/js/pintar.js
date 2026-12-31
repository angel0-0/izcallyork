// Pinta el suelo de un bloque (calles, banquetas, parques) en un canvas 2D, con trazo de tinta.
// Lo usan los obreros del navegador y el generador de texturas lejanas.
export const COL = {
  base: '#b7a36f', patio: '#b9b0a0', habitacional: '#bfae86', industrial: '#a9a69d', comercial: '#b9b4a8', terreno: '#c39a62', cultivo: '#a8b04a', matorral: '#9fa650',
  bosque: '#5f8f3a', escuela: '#c4b596', servicio: '#c3bba8', panteon: '#9db06a', parque: '#79b244', deporte: '#97b85a', pasto: '#86bd4a', estacionamiento: '#77757a', pista: '#c4593a', futbol: '#5fae3e', cancha: '#3f8f8a', agua: '#2f7f9e',
};
const ASF = ['#55545c', '#57565e', '#5c5b62', '#605f65', '#65646a', '#6b696c', '#6f6d6f', '#7a7672', '#77757a', '#b08d5c', '#8a4a44', 0, 0, 0, 0, 0, '#5a5960'];
const TINTA = '#1b1620';
const conOrilla = r => (r[0] < 9 || r[0] === 16) && !(r[3] & 2);
// distancia a la orilla del asfalto (de .75 m adentro a .75 m afuera), guardada en la transparencia del piso (140 a 255; 0 = hoyo):
// con ella el sombreador dibuja la guarnición nítida a cualquier distancia, sin depender de la resolución de la textura
export function orilla(D, d, ox, oy, lado, px) { const g = new OffscreenCanvas(px, px).getContext('2d', { alpha: false, willReadFrequently: true }), e = px / lado, X = v => (v / 10 - ox) * e, Y = v => px - (v / 10 - oy) * e, R = (d.r || []).filter(r => !r[4] && conOrilla(r)); g.fillStyle = '#000'; g.fillRect(0, 0, px, px); g.lineJoin = g.lineCap = 'round';
  for (let k = 1; k <= 12; k++) { const a = .75 - (k - .5) * .125, c = Math.round(k / 12 * 255); g.strokeStyle = `rgb(${c},${c},${c})`; for (const r of R) { const w = r[1] / 10 + 2 * a; if (w < .1) continue; g.lineWidth = w * e; g.beginPath(); for (let i = 5; i < r.length; i += 2) i === 5 ? g.moveTo(X(r[i]), Y(r[i + 1])) : g.lineTo(X(r[i]), Y(r[i + 1])); g.stroke(); } }
  const M = g.getImageData(0, 0, px, px).data; for (let i = 0; i < M.length; i += 4) D[i + 3] = D[i + 3] < 128 ? 0 : 140 + (M[i] * 115 / 255 | 0); }
// d: datos del bloque; (ox, oy, lado) ventana en metros dentro del bloque; px: tamaño en pixeles
export function pintaSuelo(g, d, ox, oy, lado, px, op = {}) {
  const e = px / lado, X = v => (v / 10 - ox) * e, Y = v => px - (v / 10 - oy) * e; const det = e > 1.4, fino = e > 5;
  g.lineJoin = 'round'; g.lineCap = 'butt'; g.fillStyle = COL.base; g.fillRect(0, 0, px, px);
  const camino = (a, i0, paso = 2) => { g.beginPath(); for (let i = i0; i < a.length; i += paso) i === i0 ? g.moveTo(X(a[i]), Y(a[i + 1])) : g.lineTo(X(a[i]), Y(a[i + 1])); };
  // patios y tierra alrededor de las casas
  const B = d.b || []; if (B.length) { g.strokeStyle = COL.patio; g.fillStyle = COL.patio; g.lineWidth = 9 * e; for (const b of B) { camino(b, 3); g.closePath(); g.stroke(); g.fill(); } }
  for (const a of d.a || []) { if (a[0] === 'habitacional') continue; g.fillStyle = COL[a[0]]; camino(a, 1); g.closePath(); g.fill(); if (det && a[0] !== 'industrial' && a[0] !== 'comercial') { g.strokeStyle = TINTA; g.lineWidth = Math.max(1, .28 * e); g.stroke(); }
    if (det && (a[0] === 'futbol' || a[0] === 'cancha')) cancha(a); if (det && a[0] === 'estacionamiento') cajones(a); }
  function cancha(a) { let x0 = 1e9, y0 = 1e9, x1 = -1e9, y1 = -1e9, L = 0, k = 1; for (let i = 1; i < a.length; i += 2) { const j = i + 2 < a.length ? i + 2 : 1, l = Math.hypot(a[j] - a[i], a[j + 1] - a[i + 1]); if (l > L) { L = l; k = i; } x0 = Math.min(x0, a[i]); x1 = Math.max(x1, a[i]); y0 = Math.min(y0, a[i + 1]); y1 = Math.max(y1, a[i + 1]); }
    const j = k + 2 < a.length ? k + 2 : 1, an = Math.atan2(a[j + 1] - a[k + 1], a[j] - a[k]); let W = 0; for (let i = 1; i < a.length; i += 2) W = Math.max(W, Math.abs(-(a[i] - a[k]) * Math.sin(an) + (a[i + 1] - a[k + 1]) * Math.cos(an))); if (L < 80 || W < 60) return;
    const cx = X((x0 + x1) / 2), cy = Y((y0 + y1) / 2), l = L / 10 * e * .92, w = W / 10 * e * .9; g.save(); g.translate(cx, cy); g.rotate(-an); g.strokeStyle = '#f4f1e4'; g.lineWidth = Math.max(1, .2 * e); g.strokeRect(-l / 2, -w / 2, l, w); const red = op.redes?.find(c => Math.hypot(c[1] - (x0 + x1) / 2, c[2] - (y0 + y1) / 2) < 50)?.[0]; if (red) { const u = l / 2 * (red === 2 ? .54 : 1 / 3), v = red === 2 ? w * .375 : w / 2; g.beginPath(); for (const s of [-1, 1]) { g.moveTo(u * s, -v); g.lineTo(u * s, v); if (red === 2) { g.moveTo(-l / 2, v * s); g.lineTo(l / 2, v * s); } } if (red === 2) { g.moveTo(-u, 0); g.lineTo(u, 0); } else { g.moveTo(0, -w / 2); g.lineTo(0, w / 2); } g.stroke(); g.restore(); return; } g.beginPath(); g.moveTo(0, -w / 2); g.lineTo(0, w / 2); g.moveTo(w * .13, 0); g.arc(0, 0, w * .13, 0, 6.2832); g.stroke(); const ar = a[0] === 'futbol' ? .28 : .2; g.strokeRect(-l / 2, -w * ar, l * .14, w * ar * 2); g.strokeRect(l / 2 - l * .14, -w * ar, l * .14, w * ar * 2); g.restore(); }
  function cajones(a) { if (!fino) return; g.save(); camino(a, 1); g.closePath(); g.clip(); let x0 = 1e9, y0 = 1e9, x1 = -1e9, y1 = -1e9, L = 0, an = 0; for (let i = 1; i < a.length; i += 2) { const j = i + 2 < a.length ? i + 2 : 1, l = Math.hypot(a[j] - a[i], a[j + 1] - a[i + 1]); if (l > L) { L = l; an = Math.atan2(a[j + 1] - a[i + 1], a[j] - a[i]); } x0 = Math.min(x0, X(a[i])); x1 = Math.max(x1, X(a[i])); y0 = Math.min(y0, Y(a[i + 1])); y1 = Math.max(y1, Y(a[i + 1])); }
    const R = Math.hypot(x1 - x0, y1 - y0) / 2; g.translate((x0 + x1) / 2, (y0 + y1) / 2); g.rotate(-an); g.strokeStyle = '#e9e4d2'; g.lineWidth = .12 * e; g.beginPath(); for (let y = -R; y < R; y += 16 * e) for (let x = -R; x < R; x += 2.6 * e) { g.moveTo(x, y); g.lineTo(x, y + 5 * e); g.moveTo(x, y + 5 * e); g.lineTo(x, y + 10 * e); } g.stroke(); g.restore(); }
  g.lineCap = 'round';
  for (const w of d.w || []) { camino(w, 1); if (det) { g.strokeStyle = TINTA; g.lineWidth = (w[0] / 10 + 2.4) * e; g.stroke(); } g.strokeStyle = '#8f8467'; g.lineWidth = (w[0] / 10 + 1.9) * e; g.stroke(); g.strokeStyle = '#4e7d74'; g.lineWidth = Math.max(1, w[0] / 10 * e); g.stroke(); }
  for (const s of d.s || []) { camino(s, 2); const w = Math.max(.8, s[1] / 10 * e); if (det) { g.strokeStyle = 'rgba(27,22,32,.55)'; g.lineWidth = w + Math.max(1, .24 * e); g.stroke(); } g.strokeStyle = s[0] === 15 ? '#b5563f' : '#cbbf9f'; g.lineWidth = w; g.stroke(); }
  const R = (d.r || []).filter(r => op.todo || !r[4]).sort((a, b) => b[0] - a[0]);
  // vías del tren
  for (const v of d.v || []) { camino(v, 1); g.strokeStyle = '#7d6f63'; g.lineWidth = 3.6 * e; g.stroke(); if (det) { g.setLineDash([.28 * e, .42 * e]); g.lineCap = 'butt'; g.strokeStyle = '#3d3029'; g.lineWidth = 2.5 * e; g.stroke(); g.setLineDash([]); g.strokeStyle = '#c9c4bc'; for (const o of [-.72, .72]) desfase(v, 1, o, .14); g.lineCap = 'round'; } }
  function desfase(a, i0, o, w, guion) { // paralela a la línea central
    g.lineWidth = Math.max(.7, w * e); if (guion) g.setLineDash(guion.map(v => v * e)); g.beginPath(); let px0, py0; const n = (a.length - i0) / 2; for (let k = 0; k < n; k++) { const i = i0 + k * 2; const ax = a[k ? i - 2 : i], ay = a[k ? i - 1 : i + 1], bx = a[k < n - 1 ? i + 2 : i], by = a[k < n - 1 ? i + 3 : i + 1]; let dx = bx - ax, dy = by - ay; const l = Math.hypot(dx, dy) || 1; dx /= l; dy /= l; const x = X(a[i] - dy * o * 10), y = Y(a[i + 1] + dx * o * 10); k ? g.lineTo(x, y) : g.moveTo(x, y); } g.stroke(); if (guion) g.setLineDash([]); }
  if (e > .7) { // banqueta, guarnición de tinta, asfalto
    for (const r of R) if (r[0] < 8 && !(r[3] & 2)) { camino(r, 5); g.strokeStyle = r[0] < 2 ? '#a79c7c' : '#d3c9b6'; g.lineWidth = (r[1] / 10 + (r[0] < 2 ? 2.4 : 2.6)) * e; g.stroke(); }
    if (det) for (const r of R) { if (op.orilla && conOrilla(r)) continue; camino(r, 5); g.strokeStyle = TINTA; g.lineWidth = (r[1] / 10 + .42) * e; g.stroke(); }
  }
  for (const r of R) { camino(r, 5); g.strokeStyle = r[3] & 2 ? '#b3925f' : r[3] & 8 ? '#a09b93' : ASF[r[0]]; g.lineWidth = Math.max(1, (r[1] / 10 + (op.orilla && conOrilla(r) ? .2 : 0)) * e); g.stroke(); }
  if (det) { g.lineCap = 'butt'; for (const r of R) { if (r[0] > 6 || r[3] & 2) continue; const w = r[1] / 10, k = r[2], uno = r[3] & 1; const L = w / k; if (r[0] === 6) { if (w > 6.2 && !uno) { g.strokeStyle = 'rgba(242,196,60,.75)'; desfase(r, 5, 0, .14, [3, 5]); } continue; }
    if (uno) { g.strokeStyle = '#f3efdf'; for (let i = 1; i < k; i++) desfase(r, 5, -w / 2 + L * i, .16, [4, 6]); if (r[0] < 4) { desfase(r, 5, -w / 2 + .35, .16); g.strokeStyle = '#f2c43c'; desfase(r, 5, w / 2 - .35, .16); } }
    else { g.strokeStyle = '#f2c43c'; if (r[0] < 5) { desfase(r, 5, -.17, .14); desfase(r, 5, .17, .14); } else desfase(r, 5, 0, .15, [3, 4]); g.strokeStyle = '#f3efdf'; for (let i = 1; i < k; i++) if (Math.abs(i - k / 2) > .3) desfase(r, 5, -w / 2 + L * i, .15, [3, 5]); } } }
  if (op.techos) for (const b of B) { camino(b, 3); g.closePath(); g.fillStyle = op.techos(b); g.fill(); if (e > .45) { g.strokeStyle = 'rgba(27,22,32,.5)'; g.lineWidth = .7; g.stroke(); } }
  if (fino) { // manchas y grietas a mano
    let s = (op.semilla || 1) >>> 0; const az = () => ((s = Math.imul(s, 1664525) + 1013904223 >>> 0) / 4294967296); g.lineCap = 'round';
    g.strokeStyle = 'rgba(27,22,32,.17)'; for (let i = 0; i < 150; i++) { let x = az() * px, y = az() * px, a = az() * 6.3; g.lineWidth = .4 + az() * 1.3; g.beginPath(); g.moveTo(x, y); for (let k = 0; k < 4; k++) { a += (az() - .5) * 1.3; x += Math.cos(a) * (6 + az() * 16); y += Math.sin(a) * (6 + az() * 16); g.lineTo(x, y); } g.stroke(); }
    for (let i = 0; i < 60; i++) { g.fillStyle = az() < .5 ? 'rgba(27,22,32,.05)' : 'rgba(255,240,200,.06)'; g.beginPath(); g.ellipse(az() * px, az() * px, 8 + az() * 40, 5 + az() * 22, az() * 3, 0, 7); g.fill(); } }
}
