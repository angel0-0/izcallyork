// Construye, exporta, verifica con three.js y escribe web/modelos/vehiculos.json
// uso: node modelos_fuente/exporta.mjs [modelo ...]   (sin argumentos: todos los que existan)
import { execFileSync } from 'child_process';
import fs from 'fs';
import path from 'path';
import { fileURLToPath } from 'url';
import { lee } from './verifica.mjs';
const AQUI = path.dirname(fileURLToPath(import.meta.url)).replace(/\\/g, '/'), SAL = AQUI + '/../web/modelos', TMP = process.env.TMP_MODELOS || AQUI + '/revision';
const BA = process.env.BA || AQUI + '/../../tools/baku/current/bin/ba.exe';
const TODOS = ['sedan', 'vocho', 'deportivo', 'moto', 'pickup', 'combi', 'suv', 'motoneta', 'taxi', 'microbus', 'camion', 'ws150', 'ft150', 'pulsar', 'dominar', 'cf450nk', 'cf450sr', 'panigale', 'scout', 'gs1250', 'hayabusa'];
fs.mkdirSync(TMP, { recursive: true }); fs.mkdirSync(SAL, { recursive: true });
const fj = SAL + '/vehiculos.json', J = fs.existsSync(fj) ? JSON.parse(fs.readFileSync(fj, 'utf8')) : {};
const r3 = (x) => +x.toFixed(3);
for (const m of process.argv.length > 2 ? process.argv.slice(2) : TODOS.filter((q) => fs.existsSync(`${AQUI}/${q}.js`))) {
  const tmp = path.resolve(TMP).replace(/\\/g, '/');
  const o = JSON.parse(execFileSync(BA, ['--session', 'vehiculos', 'script', AQUI + '/construye.js', '--root', tmp, '--module_paths', AQUI, '--params', JSON.stringify({ modelo: m, hoja: `${tmp}/${m}.png`, exportar: `${tmp}/${m}.glb` })], { encoding: 'utf8', maxBuffer: 1e8 }));
  if (!o.result) { console.error(m, 'FALLÓ', JSON.stringify(o).slice(0, 800)); process.exitCode = 1; continue; }
  const v = await lee(`${tmp}/${m}.glb`), i = o.result.info, moto = !!v.nodos.rueda_d;
  console.log(m.padEnd(10), v.tris, 'tris', JSON.stringify(v.medidas), v.kb + ' KB', v.fallas.length ? 'FALLAS: ' + v.fallas.join('; ') : 'ok', v.extraMat.length ? 'materiales extra: ' + v.extraMat : '');
  if (v.fallas.length) { process.exitCode = 1; continue; }
  fs.copyFileSync(`${tmp}/${m}.glb`, `${SAL}/${m}.glb`);
  J[m + '.glb'] = {
    largo: v.medidas.largo, ancho: v.medidas.ancho, ancho_sin_espejos: moto ? v.medidas.ancho : v.anchoBajo, alto: v.medidas.alto, distancia_ejes: i.wb, via: i.via[0], via_trasera: i.via[1], radio_rueda: i.r[0], radio_rueda_trasera: i.r[1],
    altura_cm: i.cm, masa_kg: i.masa, ojos_conductor: [i.ojos[0], i.ojos[2], -i.ojos[1]].map(r3), triangulos: v.tris, tipo: moto ? 'moto' : 'coche',
    caja_min: v.min, caja_max: v.max, ...(v.extraMat.length ? { materiales_extra: v.extraMat } : {}),
    ...(v.nodos.volante ? { volante: { pos: v.nodos.volante.pos, inclinacion_x: v.nodos.volante.rot[0], gira_en: 'z local' } } : {}), ...(moto ? { manubrio: { pos: v.nodos.manubrio.pos, inclinacion_x: v.nodos.manubrio.rot[0], gira_en: 'y local' } } : {}),
  };
  fs.writeFileSync(fj, JSON.stringify(Object.fromEntries(TODOS.map((q) => [q + '.glb', J[q + '.glb']]).filter((q) => q[1])), null, 1));
}
