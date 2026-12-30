#!/bin/bash
# [T=id] bash vistas.sh salida.png '<json de vistas>' '<json ocultar>' [cols] [tw] [th]   (con T dibuja también el relieve del juego)
R=C:/Users/USER/Documents/blender/izcalli3d; BA=/c/Users/USER/Documents/blender/tools/baku/current/bin/ba.exe; X=""
if [ -n "$T" ]; then node $R/modelos_fuente/lugares/terreno_vista.mjs $T $M $PASO; X=",\"terreno\":\"$R/modelos_fuente/lugares/intermedio/_terreno.json\""; fi
$BA --session lugares script "$R/modelos_fuente/lugares/baku_vistas.js" --root $R --params "{\"salida\":\"$R/modelos_fuente/lugares/renders/$1\",\"vistas\":$2,\"ocultar\":${3:-[]},\"cols\":${4:-2},\"tw\":${5:-640},\"th\":${6:-420}$X}" | grep -io '"[^"]*error[^"]*"[^}]*' | head -c 600; echo listo $1
