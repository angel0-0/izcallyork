# Izcalli York

Cuautitlán Izcalli, Cuautitlán, Tultitlán, Tepotzotlán y Atizapán en 3D, con estilo cómic, para recorrerlos en el navegador a pie, volando, en carro o en moto.

## Abrir
Necesitas Node 20 o más nuevo.

    npm install
    node servidor.mjs

Abre http://localhost:8123

El mapa ya viene incluido en `web/mundo`, partido en bloques de 500 m: el juego solo descarga los que tienes cerca.

## Qué se puede hacer
- Volar, caminar y manejar 11 vehículos (carros, motos, combi, microbús, camión), con velocidad ajustable. La tecla C cambia de cámara: de cerca, desde el volante o desde el cofre.
- Correr carreras contra rivales por calles reales, o por una ruta sorpresa.
- Elegir el tráfico (sin, ligero, medio, pesado) y su carácter (normal, realista o agresivo).
- Entrar a lugares como Luna Parc, Galerías Perinorte o el Palacio Municipal: 16 por ahora.
- Subirse al Tren Suburbano: para en Tlalnepantla, San Rafael, Lechería, Tultitlán y Cuautitlán, y hay un ramal al AIFA (tecla F en el andén).
- Cambiar la hora y el clima (teclas T y U): con lluvia hay charcos y menos agarre.
- Ver crecer la ciudad de 2016 a 2023 (tecla L).

![Lluvia](capturas/16-lluvia.jpg)
![Tren Suburbano](capturas/13-tren.jpg)
![Desde el volante](capturas/08-cabina.jpg)

## Jugar en red local
    node servidor.mjs --lan

La consola y el menú Multijugador muestran la dirección que deben abrir los demás en la misma red. Caben 16 por sala.

## Volver a generar el mapa
    npm run datos                     # descarga los datos abiertos (lee unos 4 GB por streaming, guarda menos de 1)
    npm run mapa

## Datos
- Calles, lugares y parte de los edificios: © colaboradores de OpenStreetMap (ODbL)
- Huellas de edificios: Microsoft Building Footprints (ODbL)
- Relieve: Copernicus GLO-30, © DLR/Airbus, provisto por ESA
- Alturas y año en que aparece cada edificio: Google Open Buildings 2.5D Temporal (CC BY 4.0)
- Huellas donde Microsoft no trae nada: Google Open Buildings v3 (CC BY 4.0)

El año de cada edificio es el primero en que el satélite lo detecta con claridad: es una estimación, no un registro de obra. Los lugares se modelaron a ojo; qué es real y qué es inventado está en `modelos_fuente/lugares/FICHAS.md`. Las alturas, fachadas y anchos de calle son aproximados: sirve para jugar, no para navegar.
