// Cuevas del Bosque (instancias separadas): cavernas cerradas con cúpula de roca, muro de rocas reales (Poly Haven CC0), estalactitas, cristales emisivos y luces de color. 3 variantes.
import * as THREE from '../vendor/three.module.min.js';
import {forestCache} from './forest.js?v=51';
import {rng} from './data.js?v=51';
export const CAVES=[
 {id:0,n:'Cueva Fúngica',sky:['#02100c','#06241a','#0a3a2a'],fog:0x082a20,glow:0x5fffd0,tint:0x6a8a78,desc:'Esporas bioluminiscentes y zánganos en enjambre.'},
 {id:1,n:'Cueva de Cristales',sky:['#0a0620','#1a0e44','#2a1a6a'],fog:0x140c34,glow:0x9a7aff,tint:0x7a7090,desc:'Una geoda gigante: los espinadores acechan entre los cristales.'},
 {id:2,n:'Nido de la Colmena',sky:['#1a0804','#3a140a','#5a2410'],fog:0x2a100a,glow:0xff8a4a,tint:0x8a6a5a,desc:'El corazón del nido: coloso quitinoso y ovoides ardientes.'}];
/* Material propio de cueva: triplanar procedural (sin UVs, vale para cúpula, suelo y mallas): roca de 2 octavas de ruido con vetas y humedad, teñida por cueva */
const cm={};
export function caveMat(c,floor,side){ const k=c.id+(floor?'f':'w'); if(cm[k])return cm[k]; const m=new THREE.MeshToonMaterial({color:c.tint,side:side||THREE.FrontSide}); const gl=new THREE.Color(c.glow);
  m.onBeforeCompile=sh=>{ sh.uniforms.uGlow={value:gl}; sh.uniforms.uSc={value:floor?.55:.32};
    sh.vertexShader=sh.vertexShader.replace('#include <common>','#include <common>\nvarying vec3 vWp; varying vec3 vWn;').replace('#include <begin_vertex>','#include <begin_vertex>\n vec4 wp4=modelMatrix*vec4(transformed,1.); vWp=wp4.xyz; vWn=normalize(mat3(modelMatrix)*normal);');
    sh.fragmentShader=sh.fragmentShader.replace('#include <common>',`#include <common>
varying vec3 vWp; varying vec3 vWn; uniform vec3 uGlow; uniform float uSc;
float h3(vec3 p){ p=fract(p*.3183099+.1); p*=17.; return fract(p.x*p.y*p.z*(p.x+p.y+p.z)); }
float vn(vec3 x){ vec3 i=floor(x),f=fract(x); f=f*f*(3.-2.*f); return mix(mix(mix(h3(i),h3(i+vec3(1,0,0)),f.x),mix(h3(i+vec3(0,1,0)),h3(i+vec3(1,1,0)),f.x),f.y),mix(mix(h3(i+vec3(0,0,1)),h3(i+vec3(1,0,1)),f.x),mix(h3(i+vec3(0,1,1)),h3(i+vec3(1,1,1)),f.x),f.y),f.z); }
float fb(vec3 p){ return vn(p)*.55+vn(p*2.3)*.3+vn(p*5.1)*.15; }`)
    .replace('#include <color_fragment>',`#include <color_fragment>
{ vec3 w=abs(normalize(vWn)); w=pow(w,vec3(4.)); w/=w.x+w.y+w.z; vec3 q=vWp*uSc;
 float n=fb(q.yzx)*w.x+fb(q.xzy*1.07)*w.y+fb(q.xyz*.93)*w.z;
 float vein=1.-smoothstep(0.,.07,abs(fb(q*.7+3.)-.5)); float strata=.5+.5*sin(vWp.y*2.1+n*5.);
 n=floor(n*5.+.5)/5.; diffuseColor.rgb*=mix(.4,1.3,n)*(.85+.15*strata); diffuseColor.rgb+=uGlow*vein*.18*(1.-w.y*.5); }`); };
  return cm[k]=m; }
export function caveFloor(c){ return caveMat(c,true); }
export function buildCave(root,scene,c,colliders,H,lights){ const FC=forestCache(), R=rng(900+c.id*31); if(!FC)return;
  const P=FC.props, M4=new THREE.Matrix4(), Q=new THREE.Quaternion(), V=new THREE.Vector3(), S=new THREE.Vector3(), E=new THREE.Euler(), tx=FC.isl[0].tx;
  const rock=caveMat(c,false,THREE.BackSide);
  const dome=new THREE.Mesh(new THREE.SphereGeometry(64,40,14,0,Math.PI*2,0,Math.PI/2).scale(1,.5,1),rock); dome.userData.keep=0; root.add(dome);
  const put=(name,n,fn)=>{ const parts=P[name]; if(!parts)return; const bb=new THREE.Box3(); for(const p of parts){ p.geo.computeBoundingBox(); bb.union(p.geo.boundingBox); } const sz=bb.getSize(V.clone()), ims=parts.map(p=>new THREE.InstancedMesh(p.geo,p.mat,n)); for(let i=0;i<n;i++){ const t=fn(i,sz,bb); E.set(t.rx||0,t.ry||0,t.rz||0); Q.setFromEuler(E); M4.compose(V.set(t.x,t.y,t.z),Q,S.set(t.sx,t.sy,t.sz)); ims.forEach(m=>m.setMatrixAt(i,M4)); } ims.forEach(m=>{ m.castShadow=false; root.add(m); }); };
  // muro perimetral de rocas (2 anillos) + colisiones
  const NW=44; put('rocks1',NW,(i,sz,bb)=>{ const a=i/NW*6.283+R()*.05, r=47+R()*2.5, k=(6.5+R()*3)/Math.max(sz.x,sz.z); return {x:Math.cos(a)*r,y:-bb.min.y*k-.3,z:Math.sin(a)*r,ry:R()*6.28,sx:k,sy:k*(1.6+R()*1.2),sz:k}; });
  for(let i=0;i<56;i++){ const a=i/56*6.283; colliders.push({x:Math.cos(a)*45.5,z:Math.sin(a)*45.5,r:3.4}); }
  put('rock9',26,(i,sz,bb)=>{ const a=R()*6.283, r=40+R()*6, k=(5+R()*4)/Math.max(sz.x,sz.z); return {x:Math.cos(a)*r,y:-bb.min.y*k,z:Math.sin(a)*r,ry:R()*6.28,sx:k,sy:k*1.4,sz:k}; });
  // estalactitas: rocas alargadas colgando de la cúpula
  put('rock7',70,(i,sz,bb)=>{ const a=R()*6.283, r=Math.sqrt(R())*54, y=32*Math.sqrt(Math.max(0,1-(r/64)**2)), k=(1.2+R()*1.6)/Math.max(sz.x,sz.z); return {x:Math.cos(a)*r,y:y+1,z:Math.sin(a)*r,rx:Math.PI,ry:R()*6.28,sx:k,sy:k*(3+R()*3),sz:k}; });
  // cristales emisivos en el suelo + luces de color
  const gm=new THREE.MeshToonMaterial({color:c.glow,emissive:c.glow,emissiveIntensity:1.1}), geo=new THREE.OctahedronGeometry(.5).scale(.5,2,.5).translate(0,1,0), N=46, im=new THREE.InstancedMesh(geo,gm,N); const ls=[];
  for(let i=0;i<N;i++){ const a=R()*6.283, r=14+R()*30, k=.7+R()*2.4; E.set((R()-.5)*.5,R()*6,(R()-.5)*.5); Q.setFromEuler(E); M4.compose(V.set(Math.cos(a)*r,-.1,Math.sin(a)*r),Q,S.set(k,k*(.8+R()*.8),k)); im.setMatrixAt(i,M4); if(i%11===0)ls.push([Math.cos(a)*r,Math.sin(a)*r]); }
  root.add(im); for(const [x,z] of ls){ const l=new THREE.PointLight(c.glow,90,34,2); l.position.set(x,3,z); root.add(l); lights.push(l); }
  const l0=new THREE.PointLight(c.glow,50,60,2); l0.position.set(0,9,0); root.add(l0); }
