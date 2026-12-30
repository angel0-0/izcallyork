// Relieve Copernicus GLO-30: lee solo la ventana necesaria del GeoTIFF
import { fromUrl } from 'geotiff'; import { CAJA as C, guardar } from './comun.mjs';
const t = await fromUrl('https://copernicus-dem-30m.s3.amazonaws.com/Copernicus_DSM_COG_10_N19_00_W100_00_DEM/Copernicus_DSM_COG_10_N19_00_W100_00_DEM.tif');
const im = await t.getImage(); const [ox, oy] = im.getOrigin(), [rx, ry] = im.getResolution(); const m = 0.02;
const x0 = Math.floor((C.w - m - ox) / rx), x1 = Math.ceil((C.e + m - ox) / rx), y0 = Math.floor((C.n + m - oy) / ry), y1 = Math.ceil((C.s - m - oy) / ry);
const [d] = await im.readRasters({ window: [x0, y0, x1, y1] });
let mn = 1e9, mx = -1e9; for (const v of d) { mn = Math.min(mn, v); mx = Math.max(mx, v); }
guardar('relieve.json', { w: x1 - x0, h: y1 - y0, lon0: ox + (x0 + .5) * rx, lat0: oy + (y0 + .5) * ry, dlon: rx, dlat: ry, min: mn, max: mx, z: Array.from(d, v => +v.toFixed(2)) });
console.log('relieve', x1 - x0, y1 - y0, 'min', mn, 'max', mx);
