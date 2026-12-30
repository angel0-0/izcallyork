import { guardar } from './comun.mjs';
const q = `[out:json][timeout:60];rel["boundary"="administrative"]["admin_level"="6"]["name"~"^(Cuautitlán Izcalli|Cuautitlán|Tultitlán|Tepotzotlán|Atizapán de Zaragoza|Nicolás Romero|Tlalnepantla de Baz|Teoloyucan|Coyotepec|Melchor Ocampo|Tultepec|Coacalco de Berriozábal|Villa del Carbón|Isidro Fabela|Jilotzingo|Naucalpan de Juárez|Huehuetoca)$"](19.4,-99.5,19.95,-98.95);out geom;`;
const r = await fetch('https://overpass-api.de/api/interpreter', { method: 'POST', headers: { 'User-Agent': 'mapa-3d/1.0', 'Content-Type': 'application/x-www-form-urlencoded' }, body: 'data=' + encodeURIComponent(q) });
const t = await r.text(); const j = JSON.parse(t); guardar('osm_municipios.json', t);
for (const e of j.elements) console.log(e.tags.name, e.bounds);
