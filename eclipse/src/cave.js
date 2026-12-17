// Cuevas del Bosque (instancias separadas): cavernas cerradas con cúpula de roca, muro de rocas reales (Poly Haven CC0), estalactitas, cristales emisivos y luces de color. 3 variantes.
import * as THREE from '../vendor/three.module.min.js';
import {forestCache} from './forest.js?v=51';
import {rng} from './data.js?v=51';
export const CAVES=[
 {id:0,n:'Cueva Fúngica',sky:['#02100c','#06241a','#0a3a2a'],fog:0x082a20,glow:0x5fffd0,tint:0x6a8a78,desc:'Esporas bioluminiscentes y zánganos en enjambre.'},
 {id:1,n:'Cueva de Cristales',sky:['#0a0620','#1a0e44','#2a1a6a'],fog:0x140c34,glow:0x9a7aff,tint:0x7a7090,desc:'Una geoda gigante: los espinadores acechan entre los cristales.'},
 {id:2,n:'Nido de la Colmena',sky:['#1a0804','#3a140a','#5a2410'],fog:0x2a100a,glow:0xff8a4a,tint:0x8a6a5a,desc:'El corazón del nido: coloso quitinoso y ovoides ardientes.'}];
export function caveFloor(c){ const tx=forestCache()?.isl[0].tx; if(!tx)return null; const [,,mu,ro,,,, ,rn]=tx, d=ro.clone(), n=rn.clone(); for(const t of[d,n]){ t.repeat.set(10,10); t.needsUpdate=true; } const m=new THREE.MeshToonMaterial({map:d,normalMap:n,color:c.tint}); return m; }
export function buildCave(root,scene,c,colliders,H,lights){ const FC=forestCache(), R=rng(900+c.id*31); if(!FC)return;
  const P=FC.props, M4=new THREE.Matrix4(), Q=new THREE.Quaternion(), V=new THREE.Vector3(), S=new THREE.Vector3(), E=new THREE.Euler(), tx=FC.isl[0].tx;
  const dm=tx[3].clone(); dm.repeat.set(14,5); dm.needsUpdate=true; const rock=new THREE.MeshToonMaterial({map:dm,color:c.tint,side:THREE.BackSide});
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
