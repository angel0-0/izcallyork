// Ideas del menú: llevan directo a algo divertido, con lo necesario ya puesto.
const { hypot, atan2, sin, cos } = Math, cerca = (L, c) => L.reduce((m, q) => !m || hypot(q.x - c.x, q.y - c.y) < hypot(m.x - c.x, m.y - c.y) ? q : m, null);
// con gente en la calle y de día, si estaban apagados
const gente = J => { const A = J.AJ, h = A.hora; if (!A.peatones) { A.peatones = 1; setTimeout(() => J.aviso('Encendí peatones ligeros. Se cambia en Tráfico.', 3200), 2600); } if (h < 8 || h > 20) A.hora = 10.5; J.aplica(); }, pie = (J, x, y, g) => { J.car.fin(); J.enc.cierra(); J.pol.quita(); J.modo = 'volar'; J.pon('caminar', { x, y, z: J.mundo.alto(x, y) + .5 }); J.gi = g; J.in = 0; J.salto = 1; };
// rampas comprobadas, por si no hay una cerca
export const FIJAS = [{ x: 2784.6, y: 842.3, g: 3.3876 }, { x: 3906, y: -1410.2, g: 3.8362 }, { x: 3827.7, y: 3661.6, g: 1.0558 }];
export const IDEAS = [
  ['rampa', 'Volar en una rampa', J => { const c = J.centro(); let r = cerca(J.ram.L, c); if (!r || hypot(r.x - c.x, r.y - c.y) > 1500) r = cerca(FIJAS, c); const x = r.x - sin(r.g) * 44, y = r.y - cos(r.g) * 44; J.car.fin(); J.enc.cierra(); J.pol.quita(); J.pon('manejar', { exacto: 1, x, y, g: r.g, z: J.mundo.alto(x, y) }); J.salto = 1; J.ram.ya = [Math.floor(r.x / 500), Math.floor(r.y / 500)]; J.aviso('Acelera derecho hacia la rampa.', 4000); }],
  ['gol', 'Jugar una cascarita', J => { gente(J); const c = cerca(J.can.L.filter(q => q.k === 0 && q.l > 14), J.centro()), g = atan2(c.ex, c.ey); pie(J, c.x - c.ex * 4, c.y - c.ey * 4, g); J.aviso('Corre hacia la pelota para patearla.', 4000); }],
  ['canasta', 'Tirar a canasta', J => { const c = cerca(J.can.L.filter(q => q.k === 1), J.centro()), u = c.l - 5; pie(J, c.x + c.ex * u, c.y + c.ey * u, atan2(c.ex, c.ey)); }],
  ['parque', 'Pasear por un parque', J => { gente(J); const c = cerca(J.par.L.filter(q => q.j && (!q.P || q.P.length > 3)), J.centro()); pie(J, c.x + 7, c.y - 7, atan2(-7, 7)); }],
  ['patrulla', 'Huir de las patrullas', J => { const A = J.AJ; if (!A.trafico) A.trafico = 1; A.policia = true; J.aplica(); J.car.fin(); J.enc.cierra(); if (J.modo !== 'manejar') J.pon('manejar', {}); J.pol.libre = 0; J.pol.falta('gente', 2); setTimeout(() => J.aviso('Aléjate 150 metros y piérdelas.', 3600), 2600); }] ];
