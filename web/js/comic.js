// Pase final: contornos de tinta por profundidad y color de cómic
import * as THREE from '../lib/three.module.js';
export class Comic {
  constructor(r) { this.r = r; this.inv = r.capabilities.reversedDepthBuffer === true;
    const dt = new THREE.DepthTexture(4, 4, THREE.FloatType); dt.format = THREE.DepthFormat;
    this.rt = new THREE.WebGLRenderTarget(4, 4, { type: THREE.HalfFloatType, depthTexture: dt, samples: 4 });
    this.u = { tC: { value: this.rt.texture }, tD: { value: dt }, px: { value: new THREE.Vector2() }, near: { value: .2 }, far: { value: 60000 }, grosor: { value: 1.5 }, tinta: { value: 1 }, noche: { value: 0 }, vel: { value: 0 }, golpe: { value: 0 } };
    this.m = new THREE.ShaderMaterial({ uniforms: this.u, depthTest: false, depthWrite: false, defines: this.inv ? { INVERSA: 1 } : {}, vertexShader: 'varying vec2 v;void main(){v=uv;gl_Position=vec4(position.xy,0.,1.);}', fragmentShader: /* glsl */`
varying vec2 v; uniform sampler2D tC,tD; uniform vec2 px; uniform float near,far,grosor,tinta,noche,vel,golpe;
// w = 1/distancia: es lineal en pantalla sobre cualquier plano, así que solo truena en aristas y siluetas
float W(vec2 p){ float d=texture2D(tD,p).r;
#ifdef INVERSA
 return max(0.,(d*(far-near)+near)/(near*far));
#else
 return max(0.,(far-d*(far-near))/(near*far));
#endif
}
float h(vec2 p){return fract(sin(dot(p,vec2(12.9898,78.233)))*43758.5453);}
void main(){ float c=W(v); float z=1./max(c,1e-6); float g=grosor*mix(1.,.5,smoothstep(25.,420.,z)); vec2 o=px*g; 
 float l=W(v-vec2(o.x,0)),r=W(v+vec2(o.x,0)),u=W(v+vec2(0,o.y)),d=W(v-vec2(0,o.y)); float a=W(v+o*.75),b=W(v-o*.75),e=W(v+vec2(o.x,-o.y)*.75),f=W(v+vec2(-o.x,o.y)*.75);
 float M=max(max(max(l,r),max(u,d)),c)+1e-7; float lap=max(max(abs(l+r-2.*c),abs(u+d-2.*c)),max(abs(a+b-2.*c),abs(e+f-2.*c)))/M; float zz=1./M;
 float um=mix(.0045,.05,smoothstep(20.,900.,zz)); float k=smoothstep(um,um*2.6,lap); k*=1.-smoothstep(700.,4200.,zz)*.94;
 vec3 q=texture2D(tC,v).rgb;
 if(vel>.01){ vec2 dd=(v-.5); float m=smoothstep(.22,.7,length(dd))*vel; vec3 s=q; for(int i=1;i<6;i++) s+=texture2D(tC,v-dd*m*.05*float(i)).rgb; q=s/6.; k*=1.-m*.4; }
 q=pow(max(q,0.),vec3(1./2.2)); float L=dot(q,vec3(.3,.59,.11)); q=mix(vec3(L),q,1.22); q=mix(q,q*q*(3.-2.*q),.35); q+=vec3(.02,.008,-.012)*(1.-noche);
 q=mix(q,vec3(.075,.06,.095)*(1.-.4*noche),k*tinta); float vi=length((v-.5)*vec2(1.05,1.)); q*=1.-.32*smoothstep(.45,.85,vi); q=mix(q,vec3(.75,.08,.06),golpe*smoothstep(.3,.8,vi)*.7); q+=(h(v*917.)-.5)*.008; gl_FragColor=vec4(clamp(q,0.,1.),1.); }` });
    this.q = new THREE.Mesh(new THREE.PlaneGeometry(2, 2), this.m); this.q.frustumCulled = false; this.e = new THREE.Scene(); this.e.add(this.q); this.c = new THREE.OrthographicCamera(-1, 1, 1, -1, 0, 1); }
  tam(w, h) { this.rt.setSize(w, h); this.u.px.value.set(1 / w, 1 / h); this.esc = h / 1080; }
  pinta(es, cam) { const r = this.r; this.u.near.value = cam.near; this.u.far.value = cam.far; this.u.grosor.value = Math.max(1, 1.9 * this.esc); r.setRenderTarget(this.rt); r.render(es, cam); r.setRenderTarget(null); r.render(this.e, this.c); }
}
