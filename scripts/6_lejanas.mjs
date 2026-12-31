// Texturas para ver la ciudad de lejos: 2 km por imagen, con los techos pintados
import fs from 'fs'; import path from 'path'; import { createCanvas } from '@napi-rs/canvas'; import { RAIZ } from './comun.mjs'; import { pintaSuelo } from '../web/js/pintar.js';
const M = process.env.MUNDO || path.join(RAIZ, 'web', 'mundo'), I = JSON.parse(fs.readFileSync(path.join(M, 'indice.json'))), N = 4, PX = 128; fs.mkdirSync(path.join(M, 'l'), { recursive: true });
const TE = ['#c4b298', '#be6a4e', '#cec8bc', '#b4967c', '#d6cec0', '#a6a09a'], NA = ['#ced2d4', '#e2e0d6', '#96b0c6', '#c4c8be', '#d6c4a0', '#b0bac4', '#ececea'];
const techos = b => { const h = Math.abs(b[3] * 7919 + b[4] * 104729); return b[0] === 3 ? NA[h % 7] : b[0] === 6 ? '#d6d6d0' : TE[h % 6]; };
let n = 0, by = 0; const sup = [];
for (let a = Math.floor(I.I0 / N); a * N < I.I1; a++) for (let b = Math.floor(I.J0 / N); b * N < I.J1; b++) {
  const cv = createCanvas(N * PX, N * PX), g = cv.getContext('2d'); let hay = 0;
  for (let i = 0; i < N; i++) for (let j = 0; j < N; j++) { const f = path.join(M, 't', `${a * N + i}_${b * N + j}.json`); const d = fs.existsSync(f) ? JSON.parse(fs.readFileSync(f)) : {}; if (d.b || d.r) hay++; const c = createCanvas(PX, PX); pintaSuelo(c.getContext('2d'), d, 0, 0, 500, PX, { todo: true, techos }); g.drawImage(c, i * PX, (N - 1 - j) * PX); }
  const o = await cv.encode('webp', 82); fs.writeFileSync(path.join(M, 'l', `${a}_${b}.webp`), o); by += o.length; n++; sup.push([a, b]);
}
I.sup = sup; fs.writeFileSync(path.join(M, 'indice.json'), JSON.stringify(I)); console.log('imágenes', n, (by / 1e6).toFixed(1) + ' MB');
