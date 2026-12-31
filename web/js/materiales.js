// Materiales estilo cómic: luz por escalones, tramado en sombra y fachadas dibujadas con tinta
import * as THREE from '../lib/three.module.js';
export const U = { uNoche: { value: 0 }, uT: { value: 0 }, uSol: { value: new THREE.Color(1, 1, 1) }, uTrama: { value: 1 }, uPuntos: { value: 1 }, uAnio: { value: 7 }, uLluvia: { value: 0 }, uDentro: { value: 0 } };
const g = new THREE.DataTexture(new Uint8Array([0, 0, 0, 0, 150, 205, 255, 255]), 8, 1, THREE.RedFormat); g.minFilter = g.magFilter = THREE.NearestFilter; g.needsUpdate = true;
export const degradado = g;
const RUIDO = /* glsl */`
#define TINTA vec3(.105,.085,.125)
float h11(float p){p=fract(p*.1031);p*=p+33.33;p*=p+p;return fract(p);}
float h21(vec2 p){vec3 q=fract(vec3(p.xyx)*.1031);q+=dot(q,q.yzx+33.33);return fract((q.x+q.y)*q.z);}
float ru(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(h21(i),h21(i+vec2(1,0)),f.x),mix(h21(i+vec2(0,1)),h21(i+vec2(1,1)),f.x),f.y);}
float cj(vec2 p,vec2 c,vec2 h){vec2 q=abs(p-c)-h;return max(q.x,q.y);}
void pon(inout vec3 c,float d,vec3 k,float lw,float px){c=mix(k,c,smoothstep(-px,px,d));c=mix(c,TINTA,(1.-smoothstep(lw,lw+px*1.4,abs(d)))*clamp(lw*2.2/px,0.,1.));}
void raya(inout vec3 c,float d,float lw,float px,float a){c=mix(c,TINTA,a*(1.-smoothstep(lw,lw+px*1.3,abs(d)))*clamp(lw*2.2/px,0.,1.));}
`;
// medio tono (puntos tipo serigrafía) solo en la sombra que cae sobre el piso; paredes, autos y gente en sombra llevan color plano más oscuro.
// Los puntos van pegados al mundo y su celda salta por octavas para verse pareja a cualquier distancia
const TRAMA = /* glsl */`
{ vec3 dif=max(diffuseColor.rgb,vec3(.003)); float luz=dot(reflectedLight.directDiffuse,vec3(.3333))*PI/(dot(dif*uSol,vec3(.3333))+1e-4), esp=0.;
#if NUM_DIR_LIGHTS > 0
  esp=texture2D(gradientMap,vec2(dot(normal,directionalLights[0].direction)*.5+.5,0.)).r;
#endif
  // bajo techo no llega el sol: la luz sale de las lámparas (de arriba y un poco desde la cámara), sin puntos ni rayado por toda la figura
  float lam=0.; if(uDentro>.01){ lam=texture2D(gradientMap,vec2(dot(normal,normalize((viewMatrix*vec4(.35,.8,.3,0.)).xyz+vec3(.15,.1,.75)))*.5+.5,0.)).r; esp=mix(esp,lam,step(.5,uDentro)); }
  float dorso=1.-step(.3,esp), som=(1.-dorso)*clamp(1.-luz/max(esp,.3),0.,1.)*(1.-uDentro);
  float piso=smoothstep(.62,.72,abs(normalize(cross(dFdx(vMundo),dFdy(vMundo))).y))*step(.01,FUERZA);
  outgoingLight*=mix(vec3(1.),vec3(.80,.77,.87),max(dorso,som*(1.-piso))*uTrama*(1.-uNoche*.55));
#ifdef TINTADO
#ifndef TINTO
#define TINTO 1.
#endif
  { // achurado a pluma en la sombra, pegado al objeto; el trazo cambia de grueso y se corta. Brillo pintado en la orilla iluminada
  vec3 an=abs(vNo); vec2 q=an.x>an.y&&an.x>an.z?vLo.zy:an.y>an.z?vLo.xz:vLo.xy; float w=max(length(dFdx(q)),length(dFdy(q)))+1e-6, nv=log2(w*7.5), n0=floor(nv), me=smoothstep(.6,1.,nv-n0);
  outgoingLight+=diffuseColor.rgb*uDentro*(.10+.55*lam);
  float osc=max(dorso,som*.42)*(1.-.35*uDentro), medio=(1.-dorso)*(1.-step(.75,esp)), ton=osc*.62+medio*.26, mk=0.;
  for(int i=0;i<2;i++){ float cel=exp2(n0+float(i)), t=(q.x+q.y)/cel+.35*ru(q/cel*.35), la=(q.x-q.y)/cel, id=floor(t), gr=ton*(.45+1.0*ru(vec2(id*7.3,la*.16+id))), aa=w/cel*1.5; mk+=(1.-smoothstep(gr-aa,gr+aa,abs(fract(t)-.5)*2.))*step(.05,ton)*(i==0?1.-me:me); }
  outgoingLight=mix(outgoingLight,outgoingLight*vec3(.27,.23,.33),clamp(mk,0.,1.)*.8*TINTO*uTrama*(1.-uNoche*.4));
  float ori=1.-abs(dot(normal,normalize(vViewPosition))); outgoingLight+=diffuseColor.rgb*step(.75,esp)*(1.-som)*smoothstep(.5,.56,ori+.12*ru(vLo.xy*40.+vLo.z*31.))*(1.-smoothstep(.70,.76,ori))*.38*TINTO*uSol; }
#endif
  if(som*piso>.02){ vec2 q=vMundo.xz;
  float w=max(length(dFdx(q)),length(dFdy(q)))+1e-6, niv=log2(w*TAM_PUNTO), n0=floor(niv), me=smoothstep(.55,1.,niv-n0);
  float tono=.40*smoothstep(.10,.95,som)*piso*(.80+.35*ru(q*.35))*FUERZA;
  float canto=smoothstep(.26,.52,min(length(dFdx(q)),length(dFdy(q)))/w), marca=0.; if(uPuntos>.5){ for(int i=0;i<2;i++){ float cel=exp2(n0+float(i)); vec2 g=mat2(.7071,-.7071,.7071,.7071)*q/cel; vec2 ce=fract(g)-.5; float r=sqrt(tono/PI)*1.12, aa=w/cel*.9; marca+=(1.-smoothstep(r-aa,r+aa,length(ce)))*step(.02,tono)*(i==0?1.-me:me); } }
  else { float cel=exp2(n0)*1.2, t=(q.x+q.y)/cel, aa=fwidth(t); marca=1.-smoothstep(tono*.42,tono*.42+aa,abs(fract(t)-.5)); marca*=step(.02,tono); }
  marca=mix(tono*.9,marca,canto);
  outgoingLight=mix(outgoingLight,outgoingLight*vec3(.40,.36,.48),clamp(marca,0.,1.)*uTrama*(1.-uNoche*.55)); } }
#include <opaque_fragment>`;
// color a brochazos y tinta de grueso irregular en las uniones
const TINTAR = /* glsl */`#include <color_fragment>
{ float a=ru(vLo.xy*24.+vLo.z*17.), b=ru(vLo.zy*66.+vLo.x*41.), px=fwidth(vLo.x)+fwidth(vLo.y)+fwidth(vLo.z), le=1.-smoothstep(.012,.05,px); diffuseColor.rgb*=mix(1.,mix(.80,1.12,smoothstep(.28,.72,a))*mix(.93,1.05,step(.5,b)),le*.85); diffuseColor.rgb=mix(diffuseColor.rgb,vec3(.018,.012,.02),smoothstep(.36,.56,vTz*(.62+.75*b))*.95); diffuseColor.rgb=mix(diffuseColor.rgb,min(diffuseColor.rgb*1.35+.16,vec3(1.)),step(vTz,-.5)*smoothstep(.12,.3,b+.25*a)); }`;
// telas: 1 rayas, 2 rayas finas paradas, 3 cuadros, 4 puntos, 5 flores, 6 rombos, 7 camuflaje, 8 sarape, 9 talavera, 10 flamas, 11 mezclilla, 12 nebulosa, 13 lentejuela, 14 luz, 15 remendada. r = segundo color entre el primero, c = primer color
export const ESTAMPA = /* glsl */`vec3 estampa(int k,vec3 p,vec3 n,vec3 r,vec3 c,inout vec3 e){ vec3 a=abs(n), f=vec3(1.)/max(c,vec3(.004)), o=vec3(1.); vec2 q=a.y>.8?p.xz:a.x>a.z?p.zy:p.xy; float w=fwidth(q.x)+fwidth(q.y)+1e-5;
 if(k==1) o=mix(o,r,step(.5,fract(p.y*13.)));
 else if(k==2) o=mix(o,r,step(.72,fract((a.x>a.z?p.z:p.x)*28.)));
 else if(k==3){ vec2 g=step(.5,fract(q*11.)), h=step(.86,fract(q*11.+.32)); o=mix(o,r,(g.x+g.y)*.5); o*=1.-.45*max(h.x,h.y); }
 else if(k==4){ vec2 g=q*17.; g.x+=.5*mod(floor(g.y),2.); o=mix(o,r,1.-smoothstep(.27,.27+w*17.,length(fract(g)-.5))); }
 else if(k==5){ vec2 g=q*8.; g.x+=.5*mod(floor(g.y),2.); vec2 i=floor(g); float h=h21(i+3.); vec2 d=fract(g)-.5-.12*vec2(h-.5,.5-h); float t=atan(d.y,d.x)+h*6., l=length(d), m=.25+.13*cos(t*5.); o=mix(o,vec3(.05,.28,.10)*f,step(.72,ru(q*20.+7.))); o=mix(o,h>.45?r:vec3(.95,.90,.80)*f,step(l,m)); o=mix(o,vec3(.95,.55,.04)*f,step(l,.085)); }
 else if(k==6){ vec2 g=q*vec2(12.,8.); float d=abs(fract(g.x)-.5)+abs(fract(g.y)-.5); o=mix(o,r,step(d,.5)); vec2 h=abs(fract(vec2(g.x+g.y,g.x-g.y)+.5)-.5); o=mix(o,vec3(.9,.82,.65)*f,step(min(h.x,h.y),.035)); }
 else if(k==7){ float m=ru(q*11.+p.z*3.), s=ru(q*13.+31.); o=mix(o,r,step(.56,m)); o=mix(o,vec3(.02,.02,.015)*f,step(.66,s)); o=mix(o,o*.45,step(.62,ru(q*9.+60.))); }
 else if(k==8){ float t=fract(p.y*3.6+.1)*14.; int i=int(t); vec3 s=i==1||i==9?vec3(.9,.82,.65):i==2?vec3(.75,.05,.03):i==3?vec3(.92,.55,.04):i==4?vec3(.02,.42,.33):i==7?vec3(.03,.2,.55):i==8?vec3(.8,.12,.35):vec3(-1.); if(i==5||i==6) s=step(.5,fract(q.x*16.+(i==5?.5:0.)))>.5?r*c:vec3(.9,.82,.65); if(s.x>=0.) o=s*f; }
 else if(k==9){ vec2 g=q*7.5, d=abs(fract(g)-.5); float l=length(d), t=atan(d.y,d.x); vec3 b=vec3(.88,.86,.8), z=vec3(.02,.09,.45); vec3 s=mix(b,z,step(abs(l-.36-.05*cos(t*4.)),.045)); s=mix(s,vec3(.92,.5,.03),step(l,.2+.09*cos(t*8.))); s=mix(s,z,step(l,.085)); s=mix(s,z,step(.47,max(d.x,d.y))); s=mix(s,z,step(length(d-.5),.15)); o=s*f; }
 else if(k==10){ float y=p.y+.32, h=.13+.16*ru(vec2(q.x*22.,3.))+.05*sin(q.x*60.); o=mix(o,vec3(.75,.05,.02)*f,step(y,h+.045)); o=mix(o,vec3(.95,.3,.02)*f,step(y,h)); o=mix(o,vec3(.98,.68,.06)*f,step(y,h*.62)); }
 else if(k==11){ float t=step(.5,fract((q.x+q.y)*95.)); o*=1.-.13*t*clamp(1.3-w*90.,0.,1.); o=mix(o,o*1.9+.1,smoothstep(.55,.8,ru(q*9.+4.))*.6); o=mix(o,vec3(.85,.42,.06)*f,step(abs(a.x>a.z?p.z:abs(p.x)-.06),.0022)*step(.4,fract(q.y*45.))); }
 else if(k==12){ float m=ru(q*7.+uT*.06), s=ru(q*17.-uT*.09); vec3 z=mix(vec3(.02,.005,.12),vec3(.55,.06,.70),smoothstep(.35,.75,m)); z=mix(z,vec3(.05,.25,.95),smoothstep(.55,.85,s)); vec2 g=q*26.; float h=h21(floor(g)); z+=vec3(1.)*step(.86,h)*step(length(fract(g)-.5),.16)*(.55+.45*sin(uT*3.+h*80.)); o=z*f; e+=z*.35; }
 else if(k==13){ vec2 g=q*46.; g.x+=.5*mod(floor(g.y),2.); float h=h21(floor(g)), l=length(fract(g)-.5); float b=.5+.5*sin(h*40.+uT*2.6+dot(vMundo.xz,vec2(9.,7.))); o*=mix(.35,1.,step(l,.46))*(.65+.6*b); o=mix(o,vec3(1.)*f,step(.93,b)*step(l,.4)); }
 else if(k==14){ e+=vec3(.55,.56,.60)*(.8+.2*sin(uT*2.+p.y*14.)); float s=fract(p.y*3.1+p.x*2.3+p.z*1.7-uT*.35); o=mix(vec3(1.),vec3(1.,.72,.16),step(.86,s)+step(.74,s)*step(s,.78))*f; }
 else if(k==15){ vec2 g=q*7.+.3, i=floor(g), d=abs(fract(g)-.5); float h=h21(i+9.); if(h>.55&&max(d.x,d.y)<.36){ o=h>.8?r:r*.55+.3; o*=.85+.3*step(.5,fract((q.x+q.y)*60.)); } if(h>.55&&abs(max(d.x,d.y)-.38)<.03&&fract((q.x+q.y)*42.)>.45) o=vec3(.9,.8,.6)*f; }
 return o; }
// dibujos para vehículos, en metros del propio vehículo: 20 franjas, 21 taxi viejo, 22 flamas al frente, 23 fileteado, 25 óxido, 26 calcas, 27 cinta de precaución; h = medio largo. Los demás son las telas de arriba, más grandes
vec3 dibujo(int k,vec3 p,vec3 n,float h,vec3 r,vec3 c,inout vec3 e){ if(k<20) return estampa(k,p*(k==3||k==8?.42:.3),n,r,c,e); vec3 a=abs(n), f=vec3(1.)/max(c,vec3(.004)), o=vec3(1.); vec2 q=a.y>.7?p.xz:a.x>a.z?p.zy:p.xy; float x=abs(p.x);
 if(k==20) o=mix(o,r,step(a.x,.8)*step(.09,x)*step(x,.30));
 else if(k==21){ o=mix(o,vec3(.93,.91,.85)*f,step(1.02,p.y)); vec2 g=floor(vec2(p.z*7.,p.y*7.)); if(a.x>.5&&p.y>.572&&p.y<.857) o=mod(g.x+g.y,2.)<.5?vec3(.015)*f:vec3(.93,.91,.85)*f; }
 else if(k==22){ float d=p.z+h, t=p.y*9.+p.x*7., l=.35+1.5*pow(ru(vec2(t*.55,3.)),1.6)+.16*sin(t*1.9); o=mix(o,vec3(.72,.04,.02)*f,step(d,l+.11)); o=mix(o,vec3(.95,.28,.02)*f,step(d,l)); o=mix(o,vec3(.98,.66,.05)*f,step(d,l*.62)); }
 else if(k==23){ float w=.012, z=p.z*3.2, y0=.70+.07*sin(z), y1=.70-.07*sin(z), l=min(abs(p.y-y0),abs(p.y-y1)); vec2 d=vec2(fract(z/3.1416)-.5,p.y-.70); if(a.x>.5){ o=mix(o,r,step(l,w)); o=mix(o,r,step(abs(length(vec2(d.x*.98,d.y))-.05),.010)); o=mix(o,r,step(abs(p.y-.52),.008)+step(abs(p.y-.49),.004)); } else { float v=abs(x-.32-.10*sin(p.z*4.)); o=mix(o,r,step(v,w)+step(abs(x-.32+.10*sin(p.z*4.)),w)+step(abs(length(vec2(x-.32,mod(p.z,1.5708)-.785))-.06),.010)); } }
 else if(k==25){ float m=ru(q*2.1+p.x)*.62+ru(q*7.)*.38, b=smoothstep(1.3,.2,p.y)*.10; vec3 ox=mix(vec3(.20,.055,.015),vec3(.42,.15,.04),step(.5,ru(q*23.))); o=mix(o,vec3(.06,.03,.02)*f,step(.665,m+b)); o=mix(o,ox*f,step(.68,m+b)); }
 else if(k==26){ vec2 g=q*3.1; g.x+=.37*floor(g.y); vec2 i=floor(g); float u=h21(i+5.), t=(h21(i+17.)-.5)*1.4; vec2 d=mat2(cos(t),-sin(t),sin(t),cos(t))*(fract(g)-.5); float b=u<.4?length(d)-.33:u<.7?max(abs(d.x)-.40,abs(d.y)-.22):length(d)-.22-.09*cos(atan(d.y,d.x)*5.); vec3 z=u<.15?vec3(.8,.05,.03):u<.3?vec3(.95,.55,.04):u<.5?vec3(.03,.24,.6):u<.65?vec3(.75,.12,.35):u<.8?vec3(.06,.45,.2):vec3(.02); if(u>.12){ o=mix(o,vec3(.92)*f,step(b,.05)); o=mix(o,z*f,step(b,0.)); o=mix(o,vec3(.93,.88,.7)*f,step(b,0.)*(u<.5?step(length(d),.12):step(abs(d.y),.035)*step(abs(d.x),.2))); } }
 else if(k==27){ float s=a.x>a.z?p.z:p.x; if(p.y>.42&&p.y<.66&&a.y<.7) o=mix(vec3(.015),vec3(.93,.60,.03),step(.5,fract((s+p.y)*2.6)))*f; }
 return o; }`;
export function comic(op = {}, ex = {}) {
  const m = new THREE.MeshToonMaterial({ gradientMap: g, ...op });
  m.onBeforeCompile = s => { Object.assign(s.uniforms, U, ex.uniforms || {});
    s.vertexShader = s.vertexShader.replace('#include <common>', '#include <common>\nvarying vec3 vMundo;\n' + (ex.vp || '')).replace('#include <project_vertex>', `#include <project_vertex>
{ vec4 wp=vec4(transformed,1.);
#ifdef USE_INSTANCING
 wp=instanceMatrix*wp;
#endif
 vMundo=(modelMatrix*wp).xyz; }\n` + (ex.vm || ''));
    if (ex.tinta) { s.vertexShader = s.vertexShader.replace('#include <common>', '#include <common>\nattribute float tz; varying float vTz; varying vec3 vLo, vNo;').replace('#include <begin_vertex>', '#include <begin_vertex>\nvTz=tz; vLo=position; vNo=objectNormal;'); s.fragmentShader = s.fragmentShader.replace('#include <common>', '#include <common>\n#define TINTADO\nvarying float vTz; varying vec3 vLo, vNo;').replace('#include <color_fragment>', TINTAR); }
    if (ex.trazo) s.fragmentShader = s.fragmentShader.replace('#include <common>', '#include <common>\n#define TINTADO').replace('#include <color_fragment>', ex.trazo);
    if (ex.vb) s.vertexShader = s.vertexShader.replace('#include <begin_vertex>', '#include <begin_vertex>\n' + ex.vb);
    s.fragmentShader = s.fragmentShader.replace('#include <common>', '#include <common>\nvarying vec3 vMundo;\n#define TAM_PUNTO 6.\n#define FUERZA ' + (ex.fuerza ?? 1).toFixed(2) + '\nuniform float uNoche,uT,uTrama,uPuntos,uLluvia,uDentro; uniform vec3 uSol;\n' + RUIDO + (ex.fp || ''))
      .replace('#include <map_fragment>', '#include <map_fragment>\nvec3 emi=vec3(0.);\n' + (ex.fm || '')).replace('#include <emissivemap_fragment>', '#include <emissivemap_fragment>\ntotalEmissiveRadiance+=emi;').replace('#include <opaque_fragment>', ex.sinTrama ? '#include <opaque_fragment>' : TRAMA); };
  m.customProgramCacheKey = () => (ex.clave || '') + (ex.sinTrama ? 's' : 'c') + (ex.tinta ? 't' : '') + (ex.trazo ? 'z' : ''); return m;
}
const FACHADA = /* glsl */`
varying vec2 vU; varying vec3 vC; flat varying vec4 vD; flat varying float vK;
vec3 PALC(float h){ h*=10.; return h<1.?vec3(.95,.85,.62):h<2.?vec3(.97,.93,.82):h<3.?vec3(.89,.45,.28):h<4.?vec3(.95,.66,.28):h<5.?vec3(.93,.56,.48):h<6.?vec3(.56,.77,.64):h<7.?vec3(.47,.71,.82):h<8.?vec3(.97,.80,.32):h<9.?vec3(.80,.34,.34):vec3(.86,.78,.70); }
vec3 HERR(float h){ h*=6.; return h<1.?vec3(.16,.15,.18):h<2.?vec3(.42,.22,.13):h<3.?vec3(.12,.30,.24):h<4.?vec3(.86,.84,.80):h<5.?vec3(.14,.24,.42):vec3(.55,.14,.12); }
void ventana(inout vec3 c,inout vec3 e,vec2 p,vec2 ce,vec2 h,float s,float px,float rejas){
  float d=cj(p,ce,h); vec2 q=(p-ce)/h; if(d<.25){
  vec3 v=mix(vec3(.10,.22,.30),vec3(.22,.42,.50),smoothstep(-.9,.9,q.y+q.x*.35)); float br=q.x*.8+q.y; v=mix(v,vec3(.72,.88,.90),step(.25,br)*step(br,.5)+step(.62,br)*step(br,.70));
  float cor=h11(s*3.1); if(cor<.55){ float k=step(cor<.3?.35:.0,abs(q.x)); v=mix(v,mix(vec3(.93,.88,.76),vec3(.80,.42,.36),h11(s*7.7)),k*.85);} 
  float on=step(h11(s*5.3+2.),.12+.42*uNoche)*uNoche; e+=on*step(d,0.)*mix(vec3(1.,.72,.30),vec3(.75,.88,1.),step(.86,h11(s*9.1)))*(.55+.45*step(.0,v.g-.3))*1.15; 
  c=mix(c,vec3(.95,.93,.88)*mix(1.,.55,step(.5,h11(s*2.3))),1.-smoothstep(-px,px,d-.07)); pon(c,d,v,.035,px); raya(c,p.x-ce.x,.022,px,step(d,0.)); raya(c,d-.09,.025,px,1.);
  if(rejas>.5&&d<0.){ float r=abs(fract(p.x*6.)-.5)/6.; c=mix(c,TINTA,(1.-smoothstep(.012,.012+px,r))*clamp(.03/px,0.,1.)*.85); raya(c,q.y*h.y,.018,px,1.);} } }
vec3 fachada(out vec3 e){ e=vec3(0.); float k=vK; vec2 p=vU; float px=max(fwidth(p.x),fwidth(p.y))*.75+1e-4; vec3 c=vC; float s=vD.x, pis=max(1.,vD.y), fr=mod(vD.z,2.), L=vD.w*.5;
  if(k<1.5||(k>3.5&&k<5.5)||k==7.){ // casas, departamentos, escuelas, iglesias y servicios
    bool casa=k<.5, dep=k==1.; float lw=casa?7.2:dep?9.:12.; float n=max(1.,floor(L/lw+.5)); lw=L/n; float lo=floor(p.x/lw); p.x-=lo*lw; float hs=h11(s*1.7+lo*13.1+.5); if(casa&&n>1.5&&lo>.5) c=PALC(hs);
    float f=2.75, ip=floor(max(p.y,0.)/f), y=p.y-ip*f; 
    if(fr>.5||dep||k>3.){
      if(casa&&h11(hs*31.)>.45&&p.y<1.) c=mix(c*vec3(.62,.55,.55),PALC(h11(hs*17.))*.8,step(.5,h11(hs*5.)));
      if(k==4.) c=mix(c,p.y<1.4?vec3(.18,.42,.62):c,1.); if(k==5.){ float pi=abs(fract(p.x/6.)-.5)*6.; c*=mix(.86,1.,step(.5,pi)); }
      if(casa){ if(ip<.5){ if(lw>3.6){ float gw=min(1.45,lw*.23), gx=lw*(hs<.5?.29:.71), dx=lw*(hs<.5?.76:.22); vec3 he=HERR(h11(hs*91.)); float d=cj(p,vec2(gx,1.12),vec2(gw,1.12)); vec3 gg=he; float r=abs(fract(p.x*4.5)-.5)/4.5; gg=mix(gg*1.5+.05,gg*.7,1.-smoothstep(.025,.025+px,r)); if(p.y>1.75) gg=mix(gg,vec3(.08,.12,.16),step(.03,r)*.8); pon(c,d,gg,.05,px); raya(c,max(abs(p.x-gx)-.01,p.y-2.2),.03,px,step(d,0.)); 
            if(lw>5.4){ pon(c,cj(p,vec2(dx,1.05),vec2(.46,1.05)),HERR(h11(hs*47.)),.045,px); raya(c,length(p-vec2(dx+.3,1.)),.04,px,1.); if(lw>7.2) ventana(c,e,p,vec2(dx+(hs<.5?-1.25:1.25),1.5),vec2(.5,.55),s+lo*3.+.1,px,1.); } }
          else pon(c,cj(p,vec2(lw*.5,1.05),vec2(min(.5,lw*.3),1.05)),HERR(hs),.045,px); }
        else if(lw>3.2){ float w=min(.78,lw*.13); ventana(c,e,vec2(p.x,y),vec2(lw*.28,1.45),vec2(w,.62),s+lo*3.+ip*7.,px,step(.5,h11(hs*3.))); ventana(c,e,vec2(p.x,y),vec2(lw*.72,h11(hs*8.)>.6?1.25:1.45),vec2(w,h11(hs*8.)>.6?.95:.62),s+lo*5.+ip*11.,px,0.); 
          if(h11(hs*8.)>.6&&ip==1.){ float d=cj(vec2(p.x,y),vec2(lw*.72,.55),vec2(w+.25,.5)); float r=abs(fract(p.x*7.)-.5)/7.; if(d<0.) c=mix(c,TINTA,(1.-smoothstep(.014,.014+px,r))*clamp(.03/px,0.,1.)); raya(c,d,.03,px,1.);} }
        else ventana(c,e,vec2(p.x,y),vec2(lw*.5,1.45),vec2(min(.55,lw*.3),.55),s+ip*7.,px,1.); }
      else if(k==5.){ float a=6.,x=mod(p.x,a); float d=max(cj(vec2(x,p.y),vec2(a*.5,3.6),vec2(.6,1.5)),length((vec2(x,p.y)-vec2(a*.5,4.6))*vec2(1.,step(4.6,p.y)))-.75); pon(c,d,vec3(.16,.26,.42),.06,px); if(fr>.5&&p.y<3.4&&abs(p.x-lw*.5)<1.4) pon(c,cj(p,vec2(lw*.5,1.6),vec2(1.2,1.6)),vec3(.34,.18,.10),.07,px); }
      else { float a=dep?3.:3.4, m=max(1.,floor(lw/a)), w=lw/m, x=mod(p.x,w), id=floor(p.x/w); if(dep&&mod(id,3.)==1.&&ip>.5){ vec2 q=vec2(x,y); ventana(c,e,q,vec2(w*.5,1.2),vec2(w*.32,1.02),s+id*3.+ip*7.+lo,px,0.); float d=cj(q,vec2(w*.5,.5),vec2(w*.42,.46)); vec3 b=c; pon(b,d,vC*.8,.04,px); c=mix(b,c,step(.12,d)); }
        else if(ip<.5&&fr>.5&&mod(id,4.)==2.) pon(c,cj(vec2(x,y),vec2(w*.5,1.1),vec2(.8,1.1)),vec3(.20,.22,.26),.05,px); else ventana(c,e,vec2(x,y),vec2(w*.5,1.5),vec2(w*(k==4.?.38:.27),k==4.?.55:.62),s+id*3.+ip*7.+lo*2.,px,dep?0.:step(ip,.5)); }
      if(ip>.5) raya(c,y,.045,px,.9); raya(c,min(p.x,lw-p.x),.03,px,casa&&n>1.5?1.:0.); }
    else { float de=h11(hs*7.+.3); if(de<.55){ c=mix(vec3(.66,.61,.56),vec3(.74,.60,.50),step(.3,de)); vec2 b=vec2(p.x/.4+.5*mod(floor(p.y/.2),2.),p.y/.2); float fa=clamp(.05/px,0.,1.); vec2 a=abs(fract(b)-.5); c*=1.-.20*fa*max(smoothstep(.40,.5,a.y),smoothstep(.45,.5,a.x)); raya(c,y-.06,.05,px,.55*step(.5,ip)); } else c*=.93; 
      if(h11(hs*3.3)>.62&&ip>.5&&lw>3.) ventana(c,e,vec2(p.x,y),vec2(lw*.5,1.7),vec2(.42,.4),s+ip*7.,px,0.); }
    float es=ru(vec2(p.x*1.6+s,p.y*.16)); float al=vD.y*f+.3; c*=1.-.24*smoothstep(.62,.72,es)*smoothstep(al-2.6,al,p.y); c*=1.-.22*smoothstep(.55,.0,p.y)*step(.42,ru(vec2(p.x*2.1,s))); }
  else if(k==2.){ float a=5., m=max(1.,floor(L/a+.5)), w=L/m, x=mod(p.x,w), id=floor(p.x/w), h2=h11(s+id*7.3); if(fr>.5){ if(p.y<3.1){ float d=cj(vec2(x,p.y),vec2(w*.5,1.35),vec2(w*.44,1.32)); vec3 v=mix(vec3(.12,.24,.30),vec3(.35,.55,.60),step(.4,fract((x+p.y)*.35))); if(h2<.3){ v=vec3(.62,.62,.60)*(.82+.18*step(.5,fract(p.y*5.))); } else e+=step(d,0.)*uNoche*vec3(1.,.82,.5)*.9; pon(c,d,v,.06,px); raya(c,x-w*.5,.03,px,step(d,0.)*step(.3,h2)); }
        float d=cj(vec2(x,p.y),vec2(w*.5,3.65),vec2(w*.46,.48)); vec3 an=PALC(h11(id*3.7+s)); vec2 t=vec2(x-w*.12,p.y-3.42); float le=step(0.,t.x)*step(t.x,w*.76)*step(0.,t.y)*step(t.y,.46)*step(.28,fract(t.x*2.3))*step(.18,h21(floor(vec2(t.x*9.,t.y*7.))+id)); vec3 av=mix(an,vec3(.98,.96,.90)*step(.5,h2)+TINTA*step(h2,.5),le); pon(c,d,av,.06,px); e+=step(d,0.)*uNoche*av*.5;
      if(p.y>4.6){ float yy=mod(p.y-4.6,3.4); ventana(c,e,vec2(x,yy),vec2(w*.5,1.6),vec2(w*.36,.7),s+id*3.+floor(p.y/3.4),px,0.); } } else c*=.92; float es=ru(vec2(p.x*.9,p.y*.12+s)); c*=1.-.15*smoothstep(.6,.7,es); }
  else if(k==3.){ float r=abs(fract(p.x*1.25)-.5); c*=1.-.16*smoothstep(.30,.42,r)*clamp(.3/px,0.,1.); if(p.y<1.2) c=mix(c,vec3(.62,.60,.57),1.); raya(c,p.y-1.2,.04,px,1.); float al=vD.y*6.; vec3 ba=PALC(h11(s*3.3)); if(abs(p.y-al*.8)<.55) c=ba; raya(c,abs(p.y-al*.8)-.55,.05,px,1.); if(fr>.5){ float w=9., x=mod(p.x,w), id=floor(p.x/w); if(p.x>2.&&p.x<L-w*.5&&h11(id+s)>.35){ float d=cj(vec2(x,p.y),vec2(w*.5,2.1),vec2(1.7,2.1)); vec3 v=vec3(.80,.80,.76)*(.80+.2*step(.5,fract(p.y*2.4))); pon(c,d,v,.07,px); pon(c,cj(vec2(x,p.y),vec2(w*.5,.35),vec2(1.95,.35)),vec3(.95,.76,.12),.05,px);} } 
    c*=1.-.2*smoothstep(.62,.7,ru(vec2(p.x*.7,p.y*.09+s))); }
  else if(k==11.){ c*=.94+.12*step(.5,ru(p*.45)); float cr=abs(ru(p*.8+s)-.5); raya(c,cr*.6,.012,px,.55); c*=1.-.16*step(.68,ru(p*1.7+9.)); }
  else if(k==12.){ float r=abs(fract((p.x+p.y*.0)*.9)-.5); c*=1.-.14*smoothstep(.30,.42,r)*clamp(.4/px,0.,1.); vec2 q=vec2(mod(p.x,8.),mod(p.y,14.)); if(h21(floor(vec2(p.x/8.,p.y/14.))+s)>.72) pon(c,cj(q,vec2(4.,7.),vec2(.7,3.)),vec3(.80,.90,.88),.06,px); c*=1.-.2*smoothstep(.6,.68,ru(p*.13+s)); }
  else if(k==20.){ float w=vD.w*.25, u=p.x, v=p.y, n=vD.x, uno=mod(vD.y,2.); c*=.95+.08*step(.5,ru(vec2(u,v)*.6)); vec3 bl=vec3(.95,.93,.86), am=vec3(.95,.76,.22); float la=w/n, x=mod(u,la), lin=abs(x-la*.5)-la*.5; float marca=(1.-smoothstep(.07,.07+px,-lin))*step(fract(v/10.),.42)*step(la*.5,u)*step(u,w-la*.5); if(uno<.5&&abs(u-w*.5)<.4){ marca=0.; float d=abs(abs(u-w*.5)-.16)-.06; c=mix(c,am,1.-smoothstep(0.,px,d)); } c=mix(c,bl,marca); c=mix(c,uno>.5?am:bl,1.-smoothstep(.07,.07+px,abs(u-.4))); c=mix(c,bl,1.-smoothstep(.07,.07+px,abs(u-w+.4))); raya(c,min(u,w-u)-.04,.09,px,1.); }
  else if(k==22.){ float id=floor(p.x/14.), h=h11(id*3.1+s+floor(vMundo.x*.01)); if(h>.55){ vec3 b=PALC(h11(h*77.)); c=mix(vec3(.97,.95,.90),b,step(p.y,.7)); vec2 q=vec2(mod(p.x,14.)-1.,p.y-.95); float t=step(0.,q.x)*step(q.x,12.)*step(0.,q.y)*step(q.y,.95)*step(.24,fract(q.x*.95))*step(.22,h21(floor(vec2(q.x*4.,q.y*3.6))+id)); c=mix(c,b*.75,t); } raya(c,p.y-2.3,.06,px,1.); c*=1.-.18*smoothstep(.6,.7,ru(p*vec2(1.,.4))); }
  else { c*=1.-.14*smoothstep(.6,.68,ru(vec2(p.x*.8,p.y*.5)+vMundo.xz*.05)); }
  return c; }
`;
const BROTA = 'float fa=clamp(uAnio-aA.x+1.,0.,1.); fa=1.-(1.-fa)*(1.-fa); transformed.y-=(1.-fa)*(aA.y*2.+2.);';
export const edificios = comic({ side: THREE.DoubleSide }, { clave: 'edif',
  vp: 'uniform float uAnio; attribute vec4 aA; flat varying float vNu; attribute vec2 aU; attribute vec4 aC,aD; varying vec2 vU; varying vec3 vC; flat varying vec4 vD; flat varying float vK;', vb: 'vU=aU; vC=aC.rgb/255.; vK=aC.a; vD=aD; vNu=0.; if(aA.x>.5){ ' + BROTA + ' vNu=step(uAnio,6.999)*(1.-smoothstep(.6,1.6,uAnio-aA.x)); }',
  fp: 'flat varying float vNu;' + FACHADA, fm: 'vec3 fa=fachada(emi); diffuseColor.rgb=pow(mix(fa,vec3(1.,.72,.12)*(.45+.55*dot(fa,vec3(.3333))),vNu*.8),vec3(2.2));' });
// la sombra de un edificio que aún no existe también se hunde
export const sombraEdif = new THREE.MeshDepthMaterial({ side: THREE.DoubleSide }); sombraEdif.onBeforeCompile = s => { s.uniforms.uAnio = U.uAnio; s.vertexShader = s.vertexShader.replace('#include <common>', '#include <common>\nuniform float uAnio; attribute vec4 aA;').replace('#include <begin_vertex>', '#include <begin_vertex>\nif(aA.x>.5){ ' + BROTA + ' }'); };
export const suelo = mapa => { const m = comic({ map: mapa }, { clave: 'suelo', fm: `
#ifdef USE_MAP
 { float w=max(fwidth(vMundo.x),fwidth(vMundo.z)); if(w<.11){ // de cerca la textura se estira: se afilan las rayas pintadas
  vec2 t=1.1/vec2(textureSize(map,0)); vec3 a=texture2D(map,vMapUv+vec2(t.x,0.)).rgb, b=texture2D(map,vMapUv-vec2(t.x,0.)).rgb, c=texture2D(map,vMapUv+vec2(0.,t.y)).rgb, d=texture2D(map,vMapUv-vec2(0.,t.y)).rgb, s=diffuseColor.rgb, mi=min(s,min(min(a,b),min(c,d))), ma=max(s,max(max(a,b),max(c,d))); diffuseColor.rgb=clamp(s+(s-(a+b+c+d)*.25)*3.4*smoothstep(.11,.03,w),mi,ma); } }
#endif
 { // guarnición: franja de concreto con filo de tinta, trazada con la distancia a la orilla que viene en la transparencia (ver orilla() en pintar.js)
 float dq=(.5-(diffuseColor.a-.549)/.451)*1.5, pw=clamp(fwidth(dq),.006,.6), lt=clamp(pw*.7,.028,.11); if(abs(dq)<.7){ vec3 ti=vec3(.012,.009,.015); diffuseColor.rgb=mix(diffuseColor.rgb,vec3(.60,.56,.48),smoothstep(-pw,pw,dq)*(1.-smoothstep(-pw,pw,dq-.2))*clamp(.3/pw,0.,1.)); diffuseColor.rgb=mix(diffuseColor.rgb,ti,(1.-smoothstep(lt,lt+pw,abs(dq)))*clamp(.16/pw,0.,.92)); diffuseColor.rgb=mix(diffuseColor.rgb,ti,(1.-smoothstep(.012,.012+pw,abs(dq-.2)))*clamp(.03/pw,0.,.7)); } }
 { vec2 q=vMundo.xz; float w=max(fwidth(q.x),fwidth(q.y)); float a=ru(q*.9), b=ru(q*3.7+a*2.); diffuseColor.rgb*=1.-.10*step(.58,b)*clamp(1.4-w*3.,0.,1.); diffuseColor.rgb*=.95+.10*step(.5,ru(q*.21)); float verde=diffuseColor.g-max(diffuseColor.r,diffuseColor.b); if(verde>.03){ float t=fract((q.x*.8+q.y*.35)*3.+ru(q*2.)*2.); diffuseColor.rgb*=1.-.22*step(.72,t)*step(.45,ru(q*1.3+5.))*clamp(1.4-w*7.,0.,1.);}
 if(uLluvia>.01){ float n=ru(q*.13)*.62+ru(q*.47+3.)*.38, ch=smoothstep(.632,.638,n)*step(verde,.03)*uLluvia, li=(1.-smoothstep(.006,.010,abs(n-.635)))*step(verde,.03)*uLluvia*clamp(1.3-w*5.,0.,1.); vec3 V=normalize(vMundo-cameraPosition); float fr=pow(1.-clamp(-V.y,0.,1.),2.5); vec3 ci=mix(vec3(.52,.62,.72),vec3(.10,.10,.24),uNoche); vec2 g=floor(q*1.7), f=fract(q*1.7)-.5; float h=h21(g), t=fract(uT*1.4+h*7.), d=length(f-(vec2(h21(g+3.),h21(g+9.))-.5)*.4), an=step(abs(d-t*.34),.026)*(1.-t)*step(h,.75)*clamp(1.2-w*11.,0.,1.)*uLluvia; diffuseColor.rgb*=1.-.34*uLluvia; diffuseColor.rgb=mix(diffuseColor.rgb,ci*.55,ch*(.45+.4*fr)); diffuseColor.rgb*=1.-.55*li; emi+=ci*ch*(.10+.42*fr)*.6+ci*an*(.22+.4*ch); } }` }); return m; };
export const agua = comic({ color: 0x2f8fb0, transparent: true, opacity: .93 }, { clave: 'agua', sinTrama: true, fm: `{ vec2 q=vMundo.xz*.11; float w=fwidth(q.x); float a=ru(q+uT*.12)+.5*ru(q*2.3-uT*.17); float l=abs(fract(a*2.6)-.5); diffuseColor.rgb=mix(diffuseColor.rgb,vec3(.55,.86,.90),(1.-smoothstep(.05,.05+fwidth(a)*3.,l))*.75*clamp(1.-w*3.,0.,1.)); diffuseColor.rgb*=.9+.2*step(.75,a); }` });
export const lineas = new THREE.LineBasicMaterial({ color: 0x17131c, depthWrite: false });
export const vegetal = comic({ vertexColors: true }, { clave: 'veg', vb: `
#ifdef USE_INSTANCING
 { float f=instanceMatrix[3].x*.13+instanceMatrix[3].z*.17; transformed.x+=sin(uT*1.3+f)*.012*position.y*position.y; transformed.z+=cos(uT*1.1+f)*.008*position.y*position.y; }
#endif`, vp: 'uniform float uT;' });
export const pintado = comic({ vertexColors: true }, { clave: 'pint' });
export const luzNoche = comic({ vertexColors: true }, { clave: 'luzn', fm: 'emi=diffuseColor.rgb*uNoche*1.6*step(.85,diffuseColor.r)*step(diffuseColor.b,.75);' });

// charcos de luz en el piso: bajo las luminarias (disco) y frente a los faros (haz)
const HAZ = haz => new THREE.ShaderMaterial({ transparent: true, depthWrite: false, blending: THREE.AdditiveBlending, polygonOffset: true, polygonOffsetFactor: -4, polygonOffsetUnits: -8, uniforms: { uNoche: U.uNoche }, vertexShader: `varying vec2 v; varying vec3 w; void main(){ v=uv; vec4 p=vec4(position,1.);
#ifdef USE_INSTANCING
 p=instanceMatrix*p;
#endif
 p=modelMatrix*p; w=p.xyz; gl_Position=projectionMatrix*viewMatrix*p; }`, fragmentShader: `varying vec2 v; varying vec3 w; uniform float uNoche; void main(){ ${haz ? 'float x=abs(v.x-.5)*2., d=max(x*x*.9+v.y*.25,v.y); d=max(d,1.-smoothstep(0.,.10,v.y));' : 'float d=length(v-.5)*2.;'} float a=.16*(1.-step(.92,d))+.16*(1.-step(.62,d))+.14*(1.-step(.30,d)); vec2 g=mat2(.7071,-.7071,.7071,.7071)*w.xz*3.2; float r=length(fract(g)-.5); a+=.13*(1.-smoothstep(.0,.06,r-.42*(1.-d)))*step(d,1.); gl_FragColor=vec4(vec3(1.,.74,.36)*a*uNoche*${haz ? '.75' : '.85'},1.); }` });
export const charco = HAZ(false), haz = HAZ(true);
