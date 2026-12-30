# Izcalli York

Cuautitlán Izcalli, Cuautitlán, Tultitlán, Tepotzotlán y Atizapán en 3D, con estilo cómic, para recorrerlos en el navegador a pie, volando, en carro o en moto.

## Abrir
Necesitas Node 20 o más nuevo.

    npm install
    node servidor.mjs

Abre http://localhost:8123

## Volver a generar el mapa
    npm run datos                     # descarga los datos abiertos
    node --max-old-space-size=14000 scripts/5_mosaicos.mjs
    node scripts/6_lejanas.mjs

## Datos
- Calles, lugares y parte de los edificios: © colaboradores de OpenStreetMap (ODbL)
- Huellas de edificios: Microsoft Building Footprints (ODbL)
- Relieve: Copernicus GLO-30, © DLR/Airbus, provisto por ESA
- Alturas: Google Open Buildings 2.5D Temporal (CC BY 4.0)

Las alturas, fachadas y anchos de calle son aproximados: sirve para jugar, no para navegar.
