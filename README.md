# Izcalli York

Cuautitlán Izcalli, Cuautitlán, Tultitlán, Tepotzotlán y Atizapán en 3D, con estilo cómic, para recorrerlos en el navegador a pie, volando, en carro o en moto.

## Abrir
Necesitas Node 20 o más nuevo.

    npm install
    node servidor.mjs

Abre http://localhost:8123

El mapa ya viene incluido en `web/mundo`, partido en bloques de 500 m: el juego solo descarga los que tienes cerca.

## Jugar en red local
    node servidor.mjs --lan

La consola y el menú Multijugador muestran la dirección que deben abrir los demás en la misma red. Caben 16 por sala.

## Volver a generar el mapa
    npm run datos                     # descarga los datos abiertos (lee unos 4 GB por streaming, guarda menos de 1)
    node --max-old-space-size=14000 scripts/5_mosaicos.mjs
    node scripts/6_lejanas.mjs

## Datos
- Calles, lugares y parte de los edificios: © colaboradores de OpenStreetMap (ODbL)
- Huellas de edificios: Microsoft Building Footprints (ODbL)
- Relieve: Copernicus GLO-30, © DLR/Airbus, provisto por ESA
- Alturas: Google Open Buildings 2.5D Temporal (CC BY 4.0)
- Huellas donde Microsoft no trae nada: Google Open Buildings v3 (CC BY 4.0)

Las alturas, fachadas y anchos de calle son aproximados: sirve para jugar, no para navegar.
