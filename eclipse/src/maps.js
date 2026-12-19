// Mapas de misión (instancias): cada tipo de actividad usa un decorado distinto sobre la arena plana r=44.
import * as THREE from '../vendor/three.module.min.js';
import {rng} from './data.js?v=52';
import {M} from './materials/animeMaterials.js?v=52';
import {forestCache} from './forest.js?v=52';
export const THEME={mision:'base',infiltracion:'base',portal:'base',survival:'ruin',defensa:'ruin',cronometrado:'ruin'};
export const THEMES={base:{n:'Puesto humano abandonado',sky:['#0a1220','#1c3248','#4a6a7a'],fog:0x1a2c3a,accent:0x5fd8ff,g:[.58,.06,.26],noNature:1},
  ruin:{n:'Santuario ancestral',sky:['#1a1a3a','#4a4a7a','#c8b08a'],fog:0x4a4660,accent:0x5fffd0,g:[.28,.16,.3],noNature:1},
  hive:{n:'Cámara de la colmena',sky:['#1a0a2a','#3a1a4a','#6a3a6a'],fog:0x2a1238,accent:0xb04aff,g:[.78,.3,.2],noNature:1}};
function triUV(geo,sc){ geo=geo.index?geo.toNonIndexed():geo; const p=geo.attributes.position, nm=geo.attributes.normal, uv=new Float32Array(p.count*2); for(let i=0;i<p.count;i++){ const ax=Math.abs(nm.getX(i)), ay=Math.abs(nm.getY(i)), az=Math.abs(nm.getZ(i)); let u,v; if(ay>=ax&&ay>=az){ u=p.getX(i); v=p.getZ(i); } else if(ax>=az){ u=p.getZ(i); v=p.getY(i); } else { u=p.getX(i); v=p.getY(i); } uv[i*2]=u/sc; uv[i*2+1]=v/sc; } geo.setAttribute('uv',new THREE.BufferAttribute(uv,2)); return geo; }
export function buildTheme(root,theme,colliders,H){
  const R=rng(theme.length*977), pt=forestCache()?.isl[0].ptex, add=(geo,mat,x,y,z,ry=0)=>{ const m=new THREE.Mesh(geo,mat); m.position.set(x,y,z); m.rotation.y=ry; m.castShadow=m.receiveShadow=true; root.add(m); return m; }, ring=(r,n,f)=>{ for(let i=0;i<n;i++){ const a=i/n*6.283+R()*.2, rr=r+(R()-.5)*6; f(Math.cos(a)*rr,Math.sin(a)*rr,a,i); } };
  const col=(x,z,r)=>colliders.push({x,z,r});
  if(theme==='base'){ const cols=[0x4a5a68,0x6a4a3a,0x3a5a4a,0x58606a], stripe=M.glow(0xff8a3a,{t:.8}); ring(27,12,(x,z,a,i)=>{ if(i%4===3)return; const w=new THREE.MeshStandardMaterial({color:cols[i%4],roughness:.6,metalness:.55}); const b=add(new THREE.BoxGeometry(6.4,2.9,2.5),w,x,1.45,z,-a+1.5708); const s=add(new THREE.BoxGeometry(6.5,.25,2.6),stripe,x,2.2,z,-a+1.5708); s.castShadow=false; for(let k=-1;k<=1;k++)col(x+Math.cos(a+1.5708)*k*2.1,z+Math.sin(a+1.5708)*k*2.1,1.6); });
    ring(14,6,(x,z,a)=>{ const c=add(new THREE.BoxGeometry(2.4,1.6,2.4),new THREE.MeshStandardMaterial({color:0x6a4a3a,roughness:.7,metalness:.4}),x,.8,z,R()*3); col(x,z,1.7); });
    add(new THREE.CylinderGeometry(7,7.4,.5,32),new THREE.MeshStandardMaterial({color:0x44505c,roughness:.5,metalness:.6}),0,.25,0); const lm=M.glow(0x5fd8ff,{t:1});
    for(let i=0;i<4;i++){ const a=i*1.5708+.785, x=Math.cos(a)*6, z=Math.sin(a)*6; add(new THREE.CylinderGeometry(.18,.25,3.6,8),new THREE.MeshStandardMaterial({color:0x58606a,metalness:.7,roughness:.4}),x,1.8,z); add(new THREE.SphereGeometry(.35,10,8),lm,x,3.8,z).castShadow=false; col(x,z,.4); } }
  else if(theme==='ruin'){ const mk=(d,n)=>pt?new THREE.MeshStandardMaterial({map:pt[d],normalMap:pt[n],roughness:.9,emissive:0xffffff,emissiveMap:pt[d],emissiveIntensity:.7}):new THREE.MeshStandardMaterial({color:0x8a8478,roughness:.9}), br=mk('brick_d','brick_n'), cb=mk('cobble_d','cobble_n');
    ring(22,10,(x,z,a,i)=>{ const h=i%3===0?1.8+R()*1.4:5; add(triUV(new THREE.CylinderGeometry(.65,.75,h,12),2.2),br,x,h/2,z); if(h>4)add(triUV(new THREE.BoxGeometry(1.9,.5,1.9),2.2),br,x,h+.25,z); col(x,z,.8); });
    add(triUV(new THREE.CylinderGeometry(8,8.4,.6,32),3),cb,0,.3,0); add(new THREE.TorusGeometry(5,.08,6,48).rotateX(Math.PI/2),M.glow(0x5fffd0,{t:.9}),0,.65,0).castShadow=false; add(triUV(new THREE.BoxGeometry(2.6,1.1,1.6),2.2),br,0,1.1,0); col(0,0,1.6);
    for(const s of[-1,1]){ add(triUV(new THREE.BoxGeometry(1.2,6,1.2),2.2),br,s*3,3.3,-32); col(s*3,-32,.9); } add(triUV(new THREE.BoxGeometry(7.4,1.1,1.4),2.2),br,0,6.3,-32);
    ring(34,8,(x,z)=>{ add(triUV(new THREE.BoxGeometry(4+R()*3,1+R()*1.5,1),2.2),br,x,.9,z,R()*6); col(x,z,1.5); }); }
  else { const rm=new THREE.MeshStandardMaterial({color:0x3a2250,roughness:.8,emissive:0x1a0838,emissiveIntensity:.6}), em=M.glow(0x5fffd0,{t:.9}), pm=M.glow(0xb04aff,{t:.8});
    ring(26,18,(x,z,a,i)=>{ const geo=new THREE.DodecahedronGeometry(1,1), p=geo.attributes.position; for(let k=0;k<p.count;k++){ const f=1+.25*Math.sin(p.getX(k)*4+i)*Math.cos(p.getZ(k)*3.5); p.setXYZ(k,p.getX(k)*f*(2.2+R()),p.getY(k)*f*(2.6+R()*2),p.getZ(k)*f*(2.2+R())); } geo.computeVertexNormals(); add(geo,rm,x,0,z,R()*6); col(x,z,2.8); const v=add(new THREE.OctahedronGeometry(.4).scale(.5,2.4,.5),i%2?em:pm,x*.93,2.2,z*.93); v.castShadow=false; });
    ring(15,10,(x,z,a,i)=>{ const e=add(new THREE.SphereGeometry(.9,10,8).scale(1,1.5,1),i%3?pm:em,x,1.2,z); e.castShadow=false; col(x,z,1); });
    add(new THREE.CylinderGeometry(6,7,.4,28),rm,0,.2,0); add(new THREE.TorusGeometry(6,.1,6,40).rotateX(Math.PI/2),em,0,.5,0).castShadow=false; }
}
