// Trazos de tinta y brillo en las aristas de modelos duros (autos y motos). Cada triángulo lleva la distancia a sus orillas marcadas, así la línea sale pareja aunque la lámina sea grande
// aO.xyz = metros a la orilla de enfrente (9 = sin marca), aO.w = tipo de cada una en base 3: 1 tinta (unión, borde o rincón), 2 brillo (arista saliente)
const { hypot, max, min, round } = Math;
export function orillas(P, N, I, zona, ang = 30, W = .016) {
  const nv = P.length / 3, nt = I.length / 3, V = new Map(), id = new Uint32Array(nv), q = v => round(v * 2000) + 32768, cs = Math.cos(ang * Math.PI / 180);
  for (let i = 0; i < nv; i++) { const k = (q(P[i * 3]) * 65536 + q(P[i * 3 + 1])) * 65536 + q(P[i * 3 + 2]); let j = V.get(k); if (j === undefined) V.set(k, j = V.size); id[i] = j; }
  const F = new Float32Array(nt * 3), E = new Map(), T = new Uint8Array(nt * 3);
  for (let t = 0; t < nt; t++) { const [a, b, c] = [I[t * 3] * 3, I[t * 3 + 1] * 3, I[t * 3 + 2] * 3], u = [0, 1, 2].map(i => P[b + i] - P[a + i]), v = [0, 1, 2].map(i => P[c + i] - P[a + i]); let n = [u[1] * v[2] - u[2] * v[1], u[2] * v[0] - u[0] * v[2], u[0] * v[1] - u[1] * v[0]]; const l = hypot(...n) || 1, s = n[0] * (N[a] + N[b] + N[c]) + n[1] * (N[a + 1] + N[b + 1] + N[c + 1]) + n[2] * (N[a + 2] + N[b + 2] + N[c + 2]) < 0 ? -1 : 1; F.set(n.map(x => x / l * s), t * 3);
    for (let e = 0; e < 3; e++) { const p = id[I[t * 3 + (e + 1) % 3]], r = id[I[t * 3 + (e + 2) % 3]]; if (p === r) continue; const k = min(p, r) * 1048576 + max(p, r), L = E.get(k); L ? L.push(t * 3 + e) : E.set(k, [t * 3 + e]); } }
  for (const L of E.values()) { let m = 0; if (L.length !== 2) m = 1; else { const [a, b] = L, ta = a / 3 | 0, tb = b / 3 | 0, d = F[ta * 3] * F[tb * 3] + F[ta * 3 + 1] * F[tb * 3 + 1] + F[ta * 3 + 2] * F[tb * 3 + 2]; if (zona(I[ta * 3]) !== zona(I[tb * 3])) m = 1; else if (d < cs) { const o = I[b] * 3, r = I[ta * 3 + (a % 3 + 1) % 3] * 3; m = (P[o] - P[r]) * F[ta * 3] + (P[o + 1] - P[r + 1]) * F[ta * 3 + 1] + (P[o + 2] - P[r + 2]) * F[ta * 3 + 2] < 0 ? 2 : 1; } } if (m) for (const e of L) T[e] = m; }
  const src = [], O = [], ix = new Uint32Array(I.length), lib = new Int32Array(nv).fill(-1);
  for (let t = 0; t < nt; t++) { const w = T[t * 3] + T[t * 3 + 1] * 3 + T[t * 3 + 2] * 9; if (!w) { for (let e = 0; e < 3; e++) { const i = I[t * 3 + e]; if (lib[i] < 0) { lib[i] = src.length; src.push(i); O.push(9, 9, 9, 0); } ix[t * 3 + e] = lib[i]; } continue; }
    const p = [0, 1, 2].map(e => I[t * 3 + e] * 3), al = [0, 1, 2].map(e => { if (!T[t * 3 + e]) return 0; const a = p[(e + 1) % 3], b = p[(e + 2) % 3], c = p[e], x = P[b] - P[a], y = P[b + 1] - P[a + 1], z = P[b + 2] - P[a + 2], X = P[c] - P[a], Y = P[c + 1] - P[a + 1], Z = P[c + 2] - P[a + 2]; return max(hypot(y * Z - z * Y, z * X - x * Z, x * Y - y * X) / (hypot(x, y, z) || 1), W / .4); });
    for (let e = 0; e < 3; e++) { ix[t * 3 + e] = src.length; src.push(I[t * 3 + e]); for (let j = 0; j < 3; j++) O.push(T[t * 3 + j] ? j === e ? al[j] : 0 : 9); O.push(w); } }
  return { src, ix, O: Float32Array.from(O) }; }
export const TRAZO = /* glsl */`#include <color_fragment>
{ float px=max(length(dFdx(vLo)),length(dFdy(vLo)))+1e-6, le=1.-smoothstep(.012,.05,px), a=ru(vLo.xy*6.+vLo.z*4.3), b=ru(vLo.zy*19.+vLo.x*13.), c=ru(vLo.xz*46.+vLo.y*37.); int o=int(vO.w+.5), z=int(vK+.5); vec3 t=vec3(o%3,(o/3)%3,o/9);
  vec3 dt=mix(vec3(9.),vO.xyz,step(.5,t)*step(t,vec3(1.5))), db=mix(vec3(9.),vO.xyz,step(1.5,t)); float d1=min(min(dt.x,dt.y),dt.z), d2=min(min(db.x,db.y),db.z);
  if(z<2) diffuseColor.rgb*=mix(1.,mix(.84,1.10,smoothstep(.30,.70,a))*mix(.94,1.05,step(.5,b)),le);
  float g=max(.004+.011*b,px*.75), ti=(1.-smoothstep(g-px*.6,g+px*.6,d1))*(1.-.75*smoothstep(.02,.07,px)), h=max(.003+.007*c,px*.6), br=(1.-smoothstep(h-px*.6,h+px*.6,d2))*smoothstep(.34,.46,b+.22*(a-.5))*le;
  float f=1.-vFan; diffuseColor.rgb=mix(diffuseColor.rgb,min(diffuseColor.rgb*1.35+.15,vec3(1.)),br*.8*f); diffuseColor.rgb=mix(diffuseColor.rgb,vec3(.018,.012,.02),ti*.94*f); emi*=1.-ti*.9*f; }`;
