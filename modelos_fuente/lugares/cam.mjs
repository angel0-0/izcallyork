// node cam.mjs: convierte vistas [etiqueta, s,v,z, s2,v2,z2, lente] del marco del atrio a coordenadas del .blend
const K=Math.SQRT1_2,P=(s,v,z)=>[+(2277+(-s+v)*K-2303).toFixed(2),+(261+(s+v)*K-237.5).toFixed(2),z];
console.log(JSON.stringify(JSON.parse(process.argv[2]).map(([label,s,v,z,a,b,c,lens])=>({label,location:P(s,v,z),target:P(a,b,c),lens:lens||18}))));
