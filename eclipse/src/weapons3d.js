import * as THREE from '../vendor/three.module.min.js';
import {readGlb} from './glbread.js?v=51';
/* Armas 3D del héroe (GLB pasados por Blender: +Y = hoja/cañón, +Z = parte superior, origen = empuñadura; ver tools/weapons/wprep.py).
   WP: pose de montaje por arma sobre el socket de la mano: r = rotación (rad), p = posición; 'hold' = reposo/melé, 'aim' = apuntando (pistolas). */
const gm=new THREE.DataTexture(new Uint8Array([105,165,222,255]),4,1,THREE.RedFormat); gm.minFilter=gm.magFilter=THREE.NearestFilter; gm.needsUpdate=true;
const FILES={scythe:'scythe',sword:'sword',spear:'lance',pistolR:'pistolR',pistolL:'pistolL'}, D={};
export const WP={
  dual:{gun:1,hold:{r:[1.2,0,0],p:[0,0,0]},aim:{r:[-1.5708,0,0],p:[0,0,0]},holdL:{r:[1.2,0,0],p:[0,0,0]},aimL:{r:[-1.5708,0,0],p:[0,0,0]}},
  melee:{key:'scythe',hold:{r:[0,0,0],p:[0,0,0]}},
  sword:{key:'sword',hold:{r:[0,0,0],p:[0,0,0]}},
  spear:{key:'spear',hold:{r:[0,0,0],p:[0,0,0]}}};
async function one(k,f){ const {acc,pr,T,S,image}=readGlb(await (await fetch(new URL(`../assets/weapons/${f}.glb?v=51`,import.meta.url))).arrayBuffer());
  const g=new THREE.BufferGeometry(); g.setAttribute('position',new THREE.BufferAttribute(acc(pr.attributes.POSITION),3)); g.setAttribute('normal',new THREE.BufferAttribute(acc(pr.attributes.NORMAL),3)); g.setAttribute('uv',new THREE.BufferAttribute(acc(pr.attributes.TEXCOORD_0),2)); g.setIndex(new THREE.BufferAttribute(Uint32Array.from(acc(pr.indices)),1));
  const tex=new THREE.Texture(await image()); tex.flipY=false; tex.colorSpace=THREE.SRGBColorSpace; tex.anisotropy=8; tex.needsUpdate=true; D[k]={g,tex,T,S}; }
export async function loadWeapons(){ try{ await Promise.all(Object.entries(FILES).map(([k,f])=>one(k,f))); }catch(e){ console.warn('armas GLB no disponibles',e); for(const k in D)delete D[k]; } }
export const weaponsReady=()=>!!D.scythe;
function mesh(k,mats,accent){ const d=D[k], m=new THREE.MeshToonMaterial({map:d.tex,gradientMap:gm,emissive:0xffffff,emissiveMap:d.tex,emissiveIntensity:.22}); mats.push(m); const o=new THREE.Mesh(d.g,m); o.castShadow=true; if(d.T)o.position.fromArray(d.T); if(d.S)o.scale.fromArray(d.S); const gr=new THREE.Group(); gr.add(o); gr.visible=false; return gr; }
/* devuelve {id:{r,l?,gun}}: r = mano derecha, l = mano izquierda (solo pistolas) */
export function buildWeapons(mats,accent){ const W={}; if(!weaponsReady())return W; for(const id in WP){ const s=WP[id]; W[id]={gun:!!s.gun,r:mesh(s.gun?'pistolR':s.key,mats,accent),l:s.gun?mesh('pistolL',mats,accent):null}; } return W; }
