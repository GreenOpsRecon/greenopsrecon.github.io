// Hierba anime (estilo Genshin): penachos de hojas con degradado oscuro→claro, mecidos por el viento, instanciados alrededor del jugador (se recolocan cada 5 m sobre las zonas de hierba del mapa de control).
import * as THREE from '../vendor/three.module.min.js';
import {rng} from './data.js?v=52';
export function buildGrass(root,H,ctlAt,F,coarse){
  const R=rng(77), pos=[], col=[]; const BL=5;   /* 5 hojas por penacho */
  for(let b=0;b<BL;b++){ const a=b/BL*Math.PI*2+R()*.6, h=.55+R()*.5, w=.11, lean=.12+R()*.2, cx=Math.cos(a)*.06, cz=Math.sin(a)*.06, sx=-Math.sin(a), sz=Math.cos(a);
    const P=[[cx-sx*w,0,cz-sz*w],[cx+sx*w,0,cz+sz*w],[cx+Math.cos(a)*lean,h,cz+Math.sin(a)*lean]]; P.forEach((p,i)=>{ pos.push(...p); const t=i===2?1:0; col.push(.1+.46*t,.36+.5*t,.08+.12*t); }); }
  const g=new THREE.BufferGeometry(); g.setAttribute('position',new THREE.Float32BufferAttribute(pos,3)); g.setAttribute('color',new THREE.Float32BufferAttribute(col,3));
  const N=coarse?2600:5200, RAD=coarse?30:40, mat=new THREE.MeshBasicMaterial({vertexColors:true,side:THREE.DoubleSide}); let U=null;
  mat.onBeforeCompile=sh=>{ U=sh.uniforms; sh.uniforms.uT={value:0}; sh.vertexShader=sh.vertexShader.replace('void main() {','uniform float uT;\nvoid main() {').replace('#include <begin_vertex>','#include <begin_vertex>\n { float hh=position.y; transformed.x+=sin(uT*1.9+instanceMatrix[3].x*.6+instanceMatrix[3].z*.45)*.16*hh*hh; transformed.z+=cos(uT*1.5+instanceMatrix[3].z*.5)*.1*hh*hh; }'); };
  mat.customProgramCacheKey=()=>'animeGrass';
  const im=new THREE.InstancedMesh(g,mat,N); im.frustumCulled=false; im.count=0; im.userData.keep=0; im.setColorAt(0,new THREE.Color(1,1,1)); root.add(im);
  const M4=new THREE.Matrix4(), Q=new THREE.Quaternion(), E=new THREE.Euler(), V=new THREE.Vector3(), S=new THREE.Vector3(), C=new THREE.Color(); let lx=1e9, lz=1e9, la=9; const cam=new THREE.Vector3(); const CS=1.15;
  const hash=(i,j)=>{ let h=(i*374761393+j*668265263)|0; h=(h^(h>>>13))*1274126177|0; return ((h^(h>>>16))>>>0)/4294967296; };
  return (t,pp,camera)=>{ if(U)U.uT.value=t; let fx=0,fz=0,ang=la; if(camera){ camera.getWorldDirection(cam); const l=Math.hypot(cam.x,cam.z)||1; fx=cam.x/l; fz=cam.z/l; ang=Math.atan2(fx,fz); } let da=Math.abs(ang-la); da=Math.min(da,6.283-da); if(Math.hypot(pp.x-lx,pp.z-lz)<5&&da<.5)return; lx=pp.x; lz=pp.z; la=ang; let n=0; const i0=Math.floor((pp.x-RAD)/CS), i1=Math.floor((pp.x+RAD)/CS), j0=Math.floor((pp.z-RAD)/CS), j1=Math.floor((pp.z+RAD)/CS);
    for(let i=i0;i<=i1&&n<N;i++)for(let j=j0;j<=j1&&n<N;j++){ const h1=hash(i,j), x=(i+hash(j,i+7))*CS, z=(j+h1)*CS, d=Math.hypot(x-pp.x,z-pp.z); const fw=camera&&d>3?((x-pp.x)*fx+(z-pp.z)*fz)/d:1, rr=RAD*(fw>.25?1:fw>-.2?.6:.3); if(d>rr||h1>1-d/rr*.75)continue; /* solo hierba en el cono de visión */ if(!F.walk(x,z))continue; const c=ctlAt(x,z); if(c.g>.35||c.b>.3)continue; const y=H(x,z); if(y<.15)continue;
      E.set(0,h1*6.28,0); Q.setFromEuler(E); const k=.45+hash(i+3,j+9)*.45; M4.compose(V.set(x,y-.02,z),Q,S.set(k,k*(.8+h1*.7),k)); im.setMatrixAt(n,M4); C.setHSL(.24+hash(i,j+5)*.08,.55+.1*h1,.5+.12*hash(i+9,j)); im.setColorAt(n,C); n++; }
    im.count=n; im.instanceMatrix.needsUpdate=true; if(im.instanceColor)im.instanceColor.needsUpdate=true; }; }
