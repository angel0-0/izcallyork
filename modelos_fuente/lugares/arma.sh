#!/bin/bash
# bash arma.sh <id>  → genera la malla, exporta con Baku y verifica el GLB
set -eo pipefail; R=C:/Users/USER/Documents/blender/izcalli3d; BA=/c/Users/USER/Documents/blender/tools/baku/current/bin/ba.exe; cd $R/modelos_fuente/lugares
node genera.mjs ${2:-$1}; $BA --session lugares script "$R/modelos_fuente/lugares/baku_exporta.js" --root $R --params "{\"id\":\"$1\",\"base\":\"$R\"}" | node -e "let s='';process.stdin.on('data',d=>s+=d).on('end',()=>{const j=JSON.parse(s);console.log(JSON.stringify(j.result?.r||j).slice(0,900))})"
node verifica.mjs $1
