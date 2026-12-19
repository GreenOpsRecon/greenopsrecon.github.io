import * as THREE from '../vendor/three.module.min.js';
import {readGlb} from './glbread.js?v=52';
/* Armas 3D del héroe (GLB pasados por Blender: +Y = hoja/cañón, +Z = parte superior, origen = empuñadura; ver tools/weapons/wprep.py).
   WP: pose de montaje por arma sobre el socket de la mano: r = rotación (rad), p = posición; 'hold' = reposo/melé, 'aim' = apuntando (pistolas). */
const gm=new THREE.DataTexture(new Uint8Array([105,165,222,255]),4,1,THREE.RedFormat); gm.minFilter=gm.magFilter=THREE.NearestFilter; gm.needsUpdate=true;
const FILES={scythe:'scythe',sword:'sword',spear:'lance',pistolR:'pistolR',pistolL:'pistolL'}, D={};
export const WP={
  dual:{gun:1,hold:{r:[1.2,0,0],p:[0,0,0]},aim:{r:[-1.5708,0,0],p:[0,0,0]},holdL:{r:[1.2,0,0],p:[0,0,0]},aimL:{r:[-1.5708,0,0],p:[0,0,0]}},
  melee:{key:'scythe',carry:[.5,.8,.35],hold:{r:[0,0,0],p:[0,0,0]}},
  sword:{key:'sword',carry:[.6,.75,.45],hold:{r:[0,0,0],p:[0,0,0]}},
  spear:{key:'spear',carry:[.35,.6,.7],hold:{r:[0,0,0],p:[0,0,0]}}};
async function one(k,f){ const {acc,pr,T,S,image}=readGlb(await (await fetch(new URL(`../assets/weapons/${f}.glb?v=52`,import.meta.url))).arrayBuffer());
  const g=new THREE.BufferGeometry(); g.setAttribute('position',new THREE.BufferAttribute(acc(pr.attributes.POSITION),3)); g.setAttribute('normal',new THREE.BufferAttribute(acc(pr.attributes.NORMAL),3)); g.setAttribute('uv',new THREE.BufferAttribute(acc(pr.attributes.TEXCOORD_0),2)); g.setIndex(new THREE.BufferAttribute(Uint32Array.from(acc(pr.indices)),1));
  const tex=new THREE.Texture(await image()); tex.flipY=false; tex.colorSpace=THREE.SRGBColorSpace; tex.anisotropy=8; tex.needsUpdate=true; D[k]={g,tex,T,S}; }
export async function loadWeapons(){ try{ await Promise.all(Object.entries(FILES).map(([k,f])=>one(k,f))); }catch(e){ console.warn('armas GLB no disponibles',e); for(const k in D)delete D[k]; } }
export const weaponsReady=()=>!!D.scythe;
function mesh(k,mats,accent){ const d=D[k], m=new THREE.MeshToonMaterial({map:d.tex,gradientMap:gm,emissive:0xffffff,emissiveMap:d.tex,emissiveIntensity:.22}); mats.push(m); const o=new THREE.Mesh(d.g,m); o.castShadow=true; if(d.T)o.position.fromArray(d.T); if(d.S)o.scale.fromArray(d.S); const gr=new THREE.Group(); gr.add(o); gr.visible=false; return gr; }
/* devuelve {id:{r,l?,gun}}: r = mano derecha, l = mano izquierda (solo pistolas) */
export function buildWeapons(mats,accent){ const W={}; if(!weaponsReady())return W; for(const id in WP){ const s=WP[id]; W[id]={gun:!!s.gun,r:mesh(s.gun?'pistolR':s.key,mats,accent),l:s.gun?mesh('pistolL',mats,accent):null}; } return W; }

/* Estela de golpe: cinta aditiva entre dos puntos de la hoja, en coordenadas de mundo */
export const TR={melee:[.45,.98,0x66ffee],sword:[.2,1.02,0xbfe8ff],spear:[.6,1.2,0xffd27a]};
export class Trail{ constructor(n=16){ this.n=n; this.pts=[]; const g=new THREE.BufferGeometry(); this.pos=new Float32Array(n*6); this.col=new Float32Array(n*8); g.setAttribute('position',new THREE.BufferAttribute(this.pos,3)); g.setAttribute('color',new THREE.BufferAttribute(this.col,4));
    const ix=[]; for(let i=0;i<n-1;i++){ const a=i*2; ix.push(a,a+1,a+2,a+1,a+3,a+2); } g.setIndex(ix); this.c=new THREE.Color();
    this.mesh=new THREE.Mesh(g,new THREE.MeshBasicMaterial({vertexColors:true,transparent:true,blending:THREE.AdditiveBlending,depthWrite:false,side:THREE.DoubleSide})); this.mesh.frustumCulled=false; this.mesh.renderOrder=6; this.mesh.visible=false; }
  update(dt,on,a,b,hex){ const P=this.pts; for(const p of P)p.t+=dt; while(P.length&&P[P.length-1].t>.3)P.pop(); if(on){ P.unshift({a:a.clone(),b:b.clone(),t:0}); if(P.length>this.n)P.pop(); this.c.setHex(hex); }
    this.mesh.visible=P.length>1; if(!this.mesh.visible)return; const n=this.n, ps=this.pos, cl=this.col, c=this.c;
    for(let i=0;i<n;i++){ const p=P[Math.min(i,P.length-1)], al=i<P.length?Math.max(0,1-p.t/.3)*.85:0; ps.set([p.a.x,p.a.y,p.a.z,p.b.x,p.b.y,p.b.z],i*6); cl.set([c.r,c.g,c.b,al*.35,c.r,c.g,c.b,al],i*8); }
    this.mesh.geometry.attributes.position.needsUpdate=true; this.mesh.geometry.attributes.color.needsUpdate=true; }
}
