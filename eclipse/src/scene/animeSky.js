// Cielo anime (estilo Genshin) para el bosque: cúpula con degradado de 3 colores, sol con halo, nubes de contorno duro por bandas (2 niveles: luz arriba, sombra azulada debajo) que se desplazan. Una sola malla, shader sin texturas.
import * as THREE from '../../vendor/three.module.min.js';
export function animeSky(top,mid,hor){ const u={uT:{value:new THREE.Color(top)},uM:{value:new THREE.Color(mid)},uH:{value:new THREE.Color(hor)},uTime:{value:0},uSun:{value:new THREE.Vector3(.5,.55,-.65).normalize()}};
  const m=new THREE.ShaderMaterial({uniforms:u,side:THREE.BackSide,depthWrite:false,fog:false,vertexShader:'varying vec3 vD; void main(){ vD=normalize(position); gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.); gl_Position.z=gl_Position.w*.9999; }',
   fragmentShader:`varying vec3 vD; uniform vec3 uT,uM,uH,uSun; uniform float uTime;
float h2(vec2 p){ return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453); }
float n2(vec2 p){ vec2 i=floor(p),f=fract(p); f=f*f*(3.-2.*f); return mix(mix(h2(i),h2(i+vec2(1,0)),f.x),mix(h2(i+vec2(0,1)),h2(i+vec2(1,1)),f.x),f.y); }
float fb(vec2 p){ return n2(p)*.55+n2(p*2.1)*.3+n2(p*4.3)*.15; }
void main(){ vec3 d=normalize(vD); float y=clamp(d.y,0.,1.);
 vec3 c=mix(uH,uM,smoothstep(0.,.28,y)); c=mix(c,uT,smoothstep(.15,.6,y));
 float sd=max(dot(d,uSun),0.); c+=vec3(1.,.86,.55)*(pow(sd,60.)*.5+pow(sd,6.)*.14); c=mix(c,vec3(1.,.97,.85),smoothstep(.9985,.9992,sd));
 if(d.y>.02){ vec2 q=d.xz/(d.y+.35)*.8+vec2(uTime*.012,uTime*.005); float n=fb(q*1.1), n2v=fb(q*1.1+vec2(.0,.11)); float cl=smoothstep(.62,.64,n), lit=smoothstep(.62,.64,n2v);
   float fade=smoothstep(.0,.2,d.y)*(1.-smoothstep(.6,.95,d.y)*.6); vec3 cc=mix(vec3(.62,.72,.9),vec3(1.,.99,.96),lit); cc=mix(cc,vec3(1.,.9,.8),pow(sd,3.)*.4); c=mix(c,cc,cl*fade*.92); }
 gl_FragColor=vec4(c,1.); }`});
  const mesh=new THREE.Mesh(new THREE.SphereGeometry(500,32,16),m); mesh.renderOrder=-10; mesh.frustumCulled=false; mesh.userData.keep=0; return {mesh,u}; }
