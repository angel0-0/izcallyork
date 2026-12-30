// Mascotas del lanzador: perros y gatos armados con piezas simples. Los chihuahuas son mini; las demás razas guardan su proporción
import * as THREE from '../lib/three.module.js'; import { mezcla, caja, cil } from './piezas.js';
const N = '#2a2630', B = (r, x, y, z) => new THREE.SphereGeometry(r, 9, 7).translate(x, y, z);
// c color, c2 hocico y manchas, s escala, l largo, a pata, w ancho, h alto del cuerpo, r cabeza, k hocico, o oreja (p parada, c caída, g grande), t cola (f fina, r rosca, e esponjada)
const D = { s: 1, l: .27, a: .12, w: .13, h: .13, r: .105, k: .08, o: 'p', t: 'f' };
export const RAZA = {
  m00: { c: '#b87b45', c2: '#e8c79a', s: .6, o: 'g' }, m01: { gato: 1, c: '#8d949c', c2: '#d5d9dc', raya: '#5f666d' },
  m10: { c: '#c79a62', c2: '#fff6e0', s: 1.05, l: .36, a: .2, k: .12, o: 'c', mancha: '#fff6e0' }, m11: { gato: 1, c: '#e8913a', c2: '#fff0d8', raya: '#b8601c' },
  m20: { c: '#7a3f22', c2: '#c98a4e', s: .85, l: .52, a: .06, w: .12, h: .12, k: .13, o: 'c' }, m21: { gato: 1, c: '#2f2c36', c2: '#4a4654', ojo: '#f7c531' },
  m30: { c: '#dcb98a', c2: '#2f2a2a', s: .8, l: .27, a: .09, w: .18, h: .16, r: .125, k: .035, o: 'c', oc: '#2f2a2a', t: 'r' }, m31: { gato: 1, c: '#efe3cf', c2: '#5a4034', oc: '#5a4034', pc: '#5a4034', ojo: '#4aa8ff' },
  m40: { c: '#5c6672', c2: '#ffffff', s: 1.2, l: .38, a: .2, w: .16, h: .16, k: .1, t: 'e', pc: '#ffffff', ojo: '#4ac8ff', mancha: '#ffffff' }, m41: { gato: 1, c: '#ffffff', c2: '#ffffff', raya: '#e8913a', oc: '#2f2c36', pc: '#ffffff' },
  m50: { c: '#4a4450', c2: '#6a5f6c', s: 1, l: .34, a: .2, w: .11, h: .12, r: .09, k: .13, o: 'g' }, m51: { gato: 1, c: '#e8b9a8', c2: '#f4d3c6', ojo: '#5fd0a0', g: 1 },
  m60: { c: '#6a2fd0', c2: '#6a2fd0', s: 1.5, l: .4, a: .28, w: .14, h: .16, k: .13, neb: 1, ojo: '#ffffff' }, m61: { gato: 1, c: '#6a2fd0', c2: '#6a2fd0', neb: 1, ojo: '#ffffff' },
  m70: { c: '#ffffff', c2: '#ffffff', s: .6, o: 'g', luz: 1 }, m71: { gato: 1, c: '#ffffff', c2: '#ffffff', luz: 1 }
};
const NB = ['#1c0a52', '#d44ae0', '#3f6bff'].map(c => new THREE.Color(c));
export const neb = (a, b) => { const c = NB[0].clone().lerp(NB[1], a).lerp(NB[2], b * .6); return [c.r, c.g, c.b]; };
// morado de nebulosa: manchas magenta y azules sobre violeta; respeta lo negro (ojos, nariz)
export function nebulosa(g, d = 0, h = g.attributes.color.count, k = 1) { const p = g.attributes.position, c = g.attributes.color; for (let i = d; i < h; i++) { if (c.getX(i) + c.getY(i) + c.getZ(i) < .09 || c.getX(i) > .99) continue; const x = p.getX(i) * k, y = p.getY(i) * k, z = p.getZ(i) * k; c.setXYZ(i, ...neb(.5 + .5 * Math.sin(x * 11 + y * 15 + z * 9), .5 + .5 * Math.sin(x * 19 - z * 13 + y * 7 + 2))); } return g; }
export function mascota(id) {
  const q = { ...D, ...(RAZA[id] || RAZA.m00) }; if (q.gato) Object.assign(q, { l: .29, a: .13, w: .105, h: .11, r: .095, k: .03, s: .72 }, q.g ? { o: 'g' } : {}); const { c, c2, l, a, w, h, r, k } = q, y0 = a + h + .07, z0 = -(l / 2 + .035), oc = q.oc || c, pc = q.pc || c, oj = q.ojo || N;
  const cab = () => { const L = [[B(r, 0, 0, 0), c], [caja(0, -r * .33, -r - k / 2 + .025, .062, .05, k + .01), c2], [caja(0, -r * .2, -r - k + .015, .03, .024, .02), q.neb || !q.gato ? N : '#e38fb0'], [B(.026, -.047, .02, -r * .82), oj], [B(.026, .047, .02, -r * .82), oj]]; if (oj !== N) for (const s of [-1, 1]) L.push([B(.012, s * .05, .02, -r * .82 - .018), N]); for (const s of [-1, 1]) L.push([q.o === 'c' ? caja(s * (r + .005), -.005, .01, .025, .12, .07) : q.o === 'g' ? cil(s * r * .78, r * .5, .02, .055, .004, .19, 4) : cil(s * r * .68, r * .6, .02, .042, .004, .12, 4), oc]); return L; };
  const cu = () => { const L = [[caja(0, a + h / 2 - .01, 0, w, h, l), c]]; for (const x of [-1, 1]) for (const z of [-1, 1]) L.push([cil(x * w * .34, 0, z * (l / 2 - .035), .018, .023, a, 5), pc]); L.push([q.t === 'r' ? new THREE.TorusGeometry(.032, .013, 5, 9).translate(0, a + h + .02, l / 2) : q.t === 'e' ? B(.055, 0, a + h + .06, l / 2 + .02).scale(1, 1.05, 1) : q.gato ? cil(0, 0, 0, .014, .012, .22, 5).rotateX(.35).translate(0, a + h - .03, l / 2 - .01) : cil(0, 0, 0, .013, .009, .15, 5).rotateX(.7).translate(0, a + h - .03, l / 2 - .02), oc]); if (q.mancha) L.push([caja(0, a + h * .25, -.01, w + .008, h * .5, l * .8), q.mancha]); if (q.raya) for (const z of [-.28, 0, .28]) L.push([caja(0, a + h / 2 + .01, z * l, w + .008, h * .8, .024), q.raya]); L.push([caja(0, y0 - r * .85, z0 + .06, w * .95, .035, .05), q.luz ? '#f7c531' : '#e2442f']); return L; };
  return { gato: !!q.gato, neb: !!q.neb, geo() { const g = mezcla([...cu(), ...cab().map(([m, col]) => [m.translate(0, y0, z0), col])]); if (q.neb) nebulosa(g); g.scale(q.s, q.s, q.s); return g; }, cabeza(x, y, z) { const e = .095 / r; return cab().map(([m, col]) => [m.scale(e, e, e).translate(x, y, z), col]); } };
}
