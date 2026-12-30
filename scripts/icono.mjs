// saca los PNG del ícono a partir de web/icono.svg
import fs from 'fs'; import { createCanvas, loadImage } from '@napi-rs/canvas';
const m = await loadImage(fs.readFileSync('web/icono.svg')); for (const n of [192, 512]) { const c = createCanvas(n, n); c.getContext('2d').drawImage(m, 0, 0, n, n); fs.writeFileSync(`web/icono-${n}.png`, c.toBuffer('image/png')); }
