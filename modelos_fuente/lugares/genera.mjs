// node genera.mjs <archivo.mjs...>  → intermedio/<id>.bin/.json/.ficha.json
import path from 'path'; import { fileURLToPath, pathToFileURL } from 'url'; const D = path.dirname(fileURLToPath(import.meta.url));
for (const a of process.argv.slice(2)) { const m = await import(pathToFileURL(path.join(D, a + '.mjs'))); for (const l of [].concat(m.default)) l.guardar(D, m.fichas?.[l.id] || m.ficha || {}); }
