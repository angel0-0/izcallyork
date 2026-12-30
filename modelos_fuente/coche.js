// Armado común de coches de cuatro ruedas a partir de una ficha (medidas, curvas, zonas).
import * as L from './lib.js';
const { Malla } = L;

// e: ficha del modelo. Devuelve {nodos, info}
export function coche(e) {
  const { wb, via, r, a } = e, viaT = e.viaT ?? via, rT = e.rT ?? r, aT = e.aT ?? a, tina = e.tina, cab = e.cabina;
  const yd = wb / 2, yt = -wb / 2, hol = e.holgura ?? 0.05, hol2 = e.holguraT ?? hol;
  const Wmax = e.Wmax ?? Math.max(...tina.w.map((k) => k[1])), anchoEn = e.anchoEn ?? L.curva(tina.w);
  // --- aletas (labio alrededor de la rueda)
  const mAleta = e.aletaMat || 'pintura';
  const aletas = [];
  if (e.aleta) for (const [y, rr] of [[yd, r + hol], [yt, rT + hol2]].slice(0, e.aleta.soloDel ? 1 : 2)) {
    const ar = L.arco(y, rr - hol + 0.0, rr, e.aleta.ancho, Wmax - 0.16, anchoEn(y) + e.aleta.sale, e.aleta.zmin ?? 0.24, mAleta, 14, e.aleta.bis ?? 0.014);
    aletas.push(ar, ar.espejo());
  }
  const solido = (d) => {
    let t = tina ? L.casco(tina) : null, g = cab ? L.cabina(cab) : null;
    const partes = [t, g, ...(e.volumenes ? e.volumenes() : [])].filter(Boolean).map((x) => (d ? x.encoge(d) : x));
    if (e.aletaIntegrada) partes.push(...aletas.map((x) => (d ? x.encoge(d) : x)));
    return L.sumaTodo(partes);
  };
  const soloCabina = (d) => L.cabina(cab).encoge(d);
  // --- pasos de rueda
  const pasos = [];
  for (const [y, rr, z, an, v] of [[yd, r + hol, r, a, via], [yt, rT + hol2, rT, aT, viaT]]) {
    const p = L.pasoRueda(y, z, rr, v / 2 - an / 2 - 0.05, Wmax + 0.3); pasos.push(p, p.espejo());
  }
  // --- hueco interior
  let hueco = null;
  if (e.hueco) {
    const h = e.hueco;
    hueco = L.prisma(h.lado, 'x', -h.w, h.w, 'interior');
    if (cab && h.recorta) hueco = L.inter(hueco, L.cabina({ ...cab, lados: h.lados || [0, 0.5, 1], niveles: (h.niveles || cab.niveles.map((_, i) => i)).map((k) => cab.niveles[k]) }).encoge(h.grueso ?? 0.05).pinta('interior'));
    else if (cab) hueco = L.suma(hueco, L.cabina({ ...cab, lados: [0, 0.5, 1], niveles: (h.niveles || [0, 3, 5]).map((k) => (typeof k === 'object' ? k : { ...cab.niveles[k], f: cab.niveles[k].f - (h.df ?? 0.07), r: cab.niveles[k].r + (h.dr ?? 0.05) })) }).encoge(h.grueso ?? 0.045).pinta('interior'));
  }
  let car = L.carroceria({
    solido, solidoVidrio: cab ? soloCabina : null, ranuras: e.ranuras ? e.ranuras() : [], parches: e.parches || [], vidrios: e.vidrios ? e.vidrios() : [],
    hueco, pasos, cortesFinales: e.cortes ? e.cortes() : [], prof: e.prof, profVidrio: e.profVidrio,
  });
  if (!e.aletaIntegrada) for (let k = 0; k < aletas.length; k++) car.une(L.resta(aletas[k], pasos[k]));
  car = L.limpia(car, { angulo: e.disuelve ?? 4, soldar: 0.0012 });
  const ref = solido(0); if (!e.aletaIntegrada) for (const x of aletas) ref.une(x);
  let nor = L.normalesRef(car, ref, { ang: e.suavizado ?? 32 });
  const nCar = car.f.length;
  if (e.extras) { const x = L.limpia(e.extras(), { angulo: 0.5 }); nor = nor.concat(L.normales(x, 34)); car.une(x); }
  const cuerpo = L.nodo('carroceria', car, [0, 0, 0], [0, 0, 0], null, { crudo: true, normales: nor });
  cuerpo['casco'] = nCar; const pm = {}; for (let k = 0; k < nCar; k++) pm[car.m[k]] = (pm[car.m[k]] || 0) + 1; cuerpo['porMat'] = JSON.stringify(pm);
  // --- ruedas
  const del = L.rueda({ r, a, ...e.rueda }), tras = rT === r && aT === a ? del : L.rueda({ r: rT, a: aT, ...e.rueda, ...(e.ruedaT || {}) });
  const ru = L.cuatroRuedas(del, tras, { wb, viaD: via, viaT, rD: r, rT });
  const nodos = [cuerpo, ...ru];
  if (e.volante) {
    const v = L.nodo('volante', L.volante(e.volante.r ?? 0.185, e.volante.g), e.volante.pos, [-(e.volante.incl ?? 0.42), 0, 0], cuerpo, { angulo: 0 });
    nodos.push(v);
  }
  return { nodos, info: { anchoC: +(2 * (Wmax + (e.aleta ? e.aleta.sale : 0))).toFixed(3), wb, via: [via, viaT], r: [r, rT], cm: e.cm, masa: e.masa, ojos: e.ojos } };
}
// interior de coche: dos asientos, banca y tablero
export function interiorCoche({ yAs = -0.15, zAs = 0.32, xAs = 0.37, wAs = 0.50, alto = 0.56, yBanca = -0.95, zBanca = 0.36, wBanca = 1.25, tab, banca = true }) {
  const o = new Malla();
  o.une(L.asiento(-xAs, yAs, zAs, wAs, alto)); o.une(L.asiento(xAs, yAs, zAs, wAs, alto));
  if (banca) o.une(L.banca(yBanca, zBanca, wBanca, alto * 0.92));
  if (tab) { // tablero: perfil (y,z) extruido, con visera del cuadro
    const { y0, y1, z, w, h = 0.26 } = tab;
    const p = [[y1, z - h], [y1, z - 0.02], [y0 + 0.10, z], [y0, z - 0.03], [y0 - 0.01, z - 0.12], [y0 + 0.08, z - h]];
    o.une(L.prisma(p, 'x', -w, w, 'negro'));
    o.une(L.caja([-xAs, y0 + 0.05, z + 0.022], [0.34, 0.14, 0.11], 0.025, 'negro', 'x'));
    // relojes del cuadro
    for (const s of [-1, 1]) {
      const cx = -xAs + s * 0.072, cz = z + 0.026, yf = y0 - 0.0215, solo = (q) => q.filtra((m, f, k) => L.vec.norm(k.normalCara(f))[1] < -0.9);
      o.une(solo(L.prisma(L.circulo(cx, cz, 0.042, 12), 'y', yf, yf + 0.01, 'placa'))); o.une(solo(L.prisma([[cx - 0.004, cz - 0.004], [cx + 0.004, cz - 0.004], [cx - s * 0.022, cz + 0.030]], 'y', yf - 0.002, yf + 0.01, 'negro')));
    }
    o.une(L.caja([0, y0 - 0.012, z - 0.10], [0.24, 0.03, 0.10], 0.0, 'interior', 'x'));
  }
  return o;
}
