// Retos: una lista de cosas por hacer que recorre todo el juego. Se cumplen solos y pagan.
import { lee, pesos } from './encargos.js';
const { hypot, min, max } = Math, a = J => J.auto, man = J => J.modo === 'manejar' && J.auto, L = [
  ['tren', 'Súbete al Suburbano', 100, J => J.tren.yo],
  ['alto', 'Vuela a más de mil metros', 50, J => J.modo === 'volar' && J.pos.z - J.mundo.alto(J.pos.x, J.pos.y) > 1000],
  ['doscientos', 'Pasa de 200 km/h', 150, J => man(J) && a(J).rap * 3.6 > 200],
  ['motorapida', 'Pasa de 140 km/h en moto', 150, J => man(J) && a(J).moto && a(J).rap * 3.6 > 140],
  ['salto', 'Vuela un segundo con el coche', 150, J => man(J) && a(J).aire > 1 && a(J).rap > 6],
  ['lejos', 'Salta 40 metros con el coche', 250],
  ['puente', 'Cruza la calle por un puente peatonal', 100, J => J.modo === 'caminar' && J.pos.suelo && J.pos.z - J.mundo.alto(J.pos.x, J.pos.y) > 4 && J.pue.L.some(p => hypot(p.x - J.pos.x, p.y - J.pos.y) < 25)],
  ['perro', 'Adopta un perro', 100, J => J.per.mia],
  ['canasta', 'Mete cinco canastas seguidas', 150, J => J.bas.racha >= 5],
  ['gol', 'Mete un gol a pie', 100], ['golcoche', 'Mete un gol con el coche', 200],
  ['encargos', 'Completa cinco encargos', 200, J => J.enc.banco.n >= 5, J => [min(5, J.enc.banco.n), 5]],
  ['gana', 'Gana una carrera contra rivales', 300], ['escapa', 'Pierde a las patrullas con tres estrellas', 300], ['multa', 'Paga una multa', 50],
  ['fuga', 'Supera la oleada 3 de la persecución', 300], ['galeras', 'Conoce las galeras', 50], ['escapista', 'Escápate de galeras', 200], ['dardos', 'Gana una partida de dardos', 150], ['hockey', 'Gana en el hockey de mesa', 150], ['feria', 'Haz 1,000 puntos en el tiro de feria', 60], ['rayuela', 'Gana una rayuela', 60], ['ladrones', 'Gana en Policías y ladrones', 200],
  ['taller', 'Lleva una mejora al máximo', 200, J => Object.values(J.tal.d.v).some(t => max(t.mo, t.ll, t.ni) >= 3)],
  ['lluvia', 'Maneja de noche bajo la lluvia', 100, J => man(J) && J.AJ.lluvia > 0 && (J.AJ.hora > 20 || J.AJ.hora < 5) && a(J).rap > 14],
  ['pasado', 'Viaja a 2016 con la línea de tiempo', 50, J => J.lin.on],
  ['camina', 'Camina cinco kilómetros', 250, (J, R) => R.m >= 5000, (J, R) => [+(min(5000, R.m) / 1000).toFixed(1), 5]],
  ['amigos', 'Juega con alguien más', 150, J => J.red?.otros.size > 0],
  ['diez', 'Junta diez estampas', 250, J => J.est.n >= 10, J => [min(10, J.est.n), 10]],
  ['azotea', 'Termina una ruta de azoteas', 150], ['azoteaoro', 'Gana oro en una ruta de azoteas', 300], ['arania', 'Balancéate cinco veces sin tocar el piso', 200], ['gancho', 'Consigue el gancho', 100, J => J.mov.d.gancho], ['bronca', 'Llega a la oleada 5 de la bronca', 300, J => J.arm.on && J.arm.ol >= 5], ['surf', 'Súbete al techo de un vehículo en marcha', 200], ['burro', 'Viaja a caballito de alguien en moto', 200], ['suerte', 'Saca algo legendario o mejor en una caja', 200], ['perrisalto', 'Sube 6 metros con el lanzachihuahuas', 150], ['jalon', 'Jala a alguien con el gancho', 100, J => J.arm.E.some(q => q.jal > 0)] ];
export class Retos {
  constructor(J) { this.J = J; this.t = 0; this.x = null; this.d = lee('retos'); this.m = +this.d.m || 0; }
  get n() { return L.filter(r => this.d[r[0]]).length; }
  pon(id) { const r = L.find(r => r[0] === id), J = this.J; if (!r || this.d[id]) return; this.d[id] = 1; this.guarda(); const b = J.enc.banco; b.total += r[2]; localStorage.banco = JSON.stringify(b); setTimeout(() => { J.aviso(`Reto cumplido: ${r[1]} · +${pesos(r[2])} (${this.n} de ${L.length})`, 4500); [523, 784, 1046].forEach((h, i) => setTimeout(() => J.son.bip?.(h, .14), i * 100)); }, 900); }
  salto(d) { if (d >= 40) this.pon('lejos'); }
  guarda() { this.d.m = Math.round(this.m); try { localStorage.retos = JSON.stringify(this.d); } catch { } }
  avanza(dt) { const J = this.J; if (J.modo === 'caminar' && !J.tren.yo && J.pos.suelo) this.m += min(J.pos.rap, 12) * dt; if ((this.t -= dt) > 0) return; this.t = .3; if (this.m - (this.d.m || 0) > 100) this.guarda(); for (const r of L) if (r[3] && !this.d[r[0]] && r[3](J, this)) { this.pon(r[0]); break; } }
  panel() { const J = this.J; return `<p style="margin-bottom:8px">Retos: <b>${this.n} de ${L.length}</b>. Se cumplen solos y cada uno paga una vez.</p><ul class="retos">${L.map(r => { const si = this.d[r[0]], p = !si && r[4]?.(J, this); return `<li class="${si ? 'ya' : ''}"><i>${si ? '★' : '☆'}</i><span>${r[1]}${p ? ` <small>${p[0]} de ${p[1]}</small>` : ''}</span><b>${pesos(r[2])}</b></li>`; }).join('')}</ul>`; }
}
