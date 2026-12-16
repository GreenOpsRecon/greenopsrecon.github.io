// Iluminación anime sci-fi: sol cálido direccional, hemisférica violeta-azulada (las sombras son frías, nunca negras), relleno azul y contraluz turquesa.
import * as THREE from '../../vendor/three.module.min.js';

export function setupAnimeLighting(root,{coarse=false,accent=0x7fe8ff}={}){
  const hemi=new THREE.HemisphereLight(0xb4c0ff,0x4a3f86,1.35); root.add(hemi);                    // cielo azul claro / suelo violeta profundo
  const sun=new THREE.DirectionalLight(0xffe4cc,1.9); sun.position.set(40,60,25); sun.castShadow=true;
  sun.shadow.mapSize.setScalar(coarse?1024:2048); const sh=sun.shadow.camera; sh.left=sh.bottom=-26; sh.right=sh.top=26; sh.near=1; sh.far=160; sun.shadow.bias=-.0004; sun.shadow.normalBias=.04; sun.shadow.radius=2;
  root.add(sun,sun.target);
  const fill=new THREE.DirectionalLight(0x7f9cff,.7); fill.position.set(-30,22,-34); root.add(fill);   // relleno frío: aclara sombras y separa del fondo
  const rim=new THREE.DirectionalLight(new THREE.Color(accent).lerp(new THREE.Color(0x7fe8ff),.6),.45); rim.position.set(-20,14,50); root.add(rim);   // contraluz de color: silueta de personajes y estructuras
  return {hemi,sun,fill,rim};
}
