// Nave nodriza: plataforma de mando flotando en el espacio (modelo glTF optimizado de assets/hub). Aquí apareces al iniciar y desde la consola eliges la zona de despliegue.
// Colisión: rejilla horneada con tools/bakehub.mjs (altura del suelo por celda + máscara transitable); el modelo está en metros, base de la plataforma a y≈-1,09.
import * as THREE from '../vendor/three.module.min.js';
import {readGlb} from './glbread.js?v=24';
import {setField} from './world.js?v=24';
import {setupAnimeLighting} from './scene/animeLighting.js?v=24';
import {toonRamp} from './textures/proceduralTextures.js?v=24';
import {rng} from './data.js?v=24';

let CACHE=null;
const url=f=>new URL('../assets/hub/'+f+'?v=24',import.meta.url);
// descarga y analiza el GLB (una sola vez) y la rejilla de colisión
export async function loadHubAssets(){ if(CACHE)return CACHE;
  const [a,b]=await Promise.all([fetch(url('hub.glb')),fetch(url('hub.bin'))]); if(!a.ok||!b.ok)throw new Error('hub '+a.status+'/'+b.status);
  const [gb,bb]=await Promise.all([a.arrayBuffer(),b.arrayBuffer()]), {acc,pr,T,S,image}=readGlb(gb), P=acc(pr.attributes.POSITION), Nn=acc(pr.attributes.NORMAL), UV=acc(pr.attributes.TEXCOORD_0), Ix=acc(pr.indices);
  const geo=new THREE.BufferGeometry(); geo.setAttribute('position',new THREE.BufferAttribute(P,3)); geo.setAttribute('normal',new THREE.BufferAttribute(Nn,3)); geo.setAttribute('uv',new THREE.BufferAttribute(UV,2)); geo.setIndex(new THREE.BufferAttribute(Uint32Array.from(Ix),1));
  const tex=new THREE.Texture(await image()); tex.flipY=false; tex.colorSpace=THREE.SRGBColorSpace; tex.anisotropy=8; tex.needsUpdate=true;
  const m=new Float32Array(bb,0,10), [k,base,ox,oz,cell,N,spx,spz,cx,cz]=m, hg=new Float32Array(bb,40,N*N), ok=new Uint8Array(bb,40+N*N*4,N*N);
  const at=(x,z)=>[Math.floor((x-ox)/cell),Math.floor((z-oz)/cell)], cl=v=>Math.max(0,Math.min(N-1,v));
  const F={ h(x,z){ const fx=(x-ox)/cell-.5, fz=(z-oz)/cell-.5, x0=Math.floor(fx), z0=Math.floor(fz), tx=fx-x0, tz=fz-z0, g=(i,j)=>hg[cl(j)*N+cl(i)];
      return (g(x0,z0)*(1-tx)+g(x0+1,z0)*tx)*(1-tz)+(g(x0,z0+1)*(1-tx)+g(x0+1,z0+1)*tx)*tz; },
    top(x,z){ return F.h(x,z); },
    walk(x,z){ const [i,j]=at(x,z); return i>=0&&j>=0&&i<N&&j<N&&ok[j*N+i]===1; },
    nearest(x,z){ const [i0,j0]=at(x,z); let bd=1e9,bx=spx,bz=spz; for(let j=0;j<N;j++)for(let i=0;i<N;i++) if(ok[j*N+i]){ const d=(i-i0)**2+(j-j0)**2; if(d<bd){ bd=d; bx=ox+(i+.5)*cell; bz=oz+(j+.5)*cell; } } return [bx,bz]; } };
  return CACHE={geo,tex,k,S,T,F,spawn:{x:spx,z:spz},center:{x:cx,z:cz},base}; }

// escena del hub; misma interfaz que buildWorld ({colliders,root,sun,field,layout,addIsland,setIsland,dispose,update})
export function buildHub(scene,A){
  setField(A.F); const root=new THREE.Group(); scene.add(root); scene.fog=null; scene.background=new THREE.Color(0x05040d);
  const {sun,hemi}=setupAnimeLighting(root,{coarse:matchMedia('(pointer:coarse)').matches,accent:0xffd9a0}); hemi.intensity=1.05; sun.position.set(30,25,-20);
  const mesh=new THREE.Mesh(A.geo,new THREE.MeshToonMaterial({map:A.tex,gradientMap:toonRamp([.34,.62,.86,1]),emissive:0xffffff,emissiveMap:A.tex,emissiveIntensity:.16,side:THREE.DoubleSide}));
  mesh.scale.set(A.S[0]*A.k,A.S[1]*A.k,A.S[2]*A.k); mesh.position.set(A.T[0]*A.k,A.T[1]*A.k,A.T[2]*A.k); mesh.receiveShadow=true; mesh.frustumCulled=false; mesh.userData.keep=1; root.add(mesh);
  // espacio: estrellas, sol lejano, planeta con anillo
  const R=rng(42), n=1800, sp=new Float32Array(n*3), sc=new Float32Array(n*3), c=new THREE.Color();
  for(let i=0;i<n;i++){ const u=R()*2-1, a=R()*6.283, r=Math.sqrt(1-u*u); sp.set([r*Math.cos(a)*600,u*600,r*Math.sin(a)*600],i*3); c.setHSL(R()<.3?.08:.62,.35,.7+R()*.3); sc.set([c.r,c.g,c.b],i*3); }
  const sg=new THREE.BufferGeometry(); sg.setAttribute('position',new THREE.BufferAttribute(sp,3)); sg.setAttribute('color',new THREE.BufferAttribute(sc,3));
  const stars=new THREE.Points(sg,new THREE.PointsMaterial({size:2.2,sizeAttenuation:false,vertexColors:true,fog:false,depthWrite:false})); stars.frustumCulled=false; root.add(stars);
  const sunM=new THREE.Mesh(new THREE.SphereGeometry(26,24,16),new THREE.MeshBasicMaterial({color:0xffe2a8,fog:false})); sunM.position.set(330,150,-380); root.add(sunM);
  const halo=new THREE.Mesh(new THREE.RingGeometry(26,70,40),new THREE.MeshBasicMaterial({color:0xffc070,fog:false,transparent:true,opacity:.18,blending:THREE.AdditiveBlending,depthWrite:false,side:THREE.DoubleSide})); halo.position.copy(sunM.position); root.add(halo);
  const pl=new THREE.Mesh(new THREE.SphereGeometry(130,40,28),new THREE.MeshToonMaterial({color:0x9a6a4a,gradientMap:toonRamp([.18,.5,.8,1]),fog:false})); pl.position.set(-300,-190,-420); root.add(pl);
  const ring=new THREE.Mesh(new THREE.RingGeometry(170,250,60),new THREE.MeshBasicMaterial({color:0xd8b88a,fog:false,transparent:true,opacity:.5,side:THREE.DoubleSide,depthWrite:false})); ring.position.copy(pl.position); ring.rotation.x=1.25; ring.rotation.y=.3; root.add(ring);
  // holograma sobre la consola de despliegue
  const holo=new THREE.Group(), hm=new THREE.MeshBasicMaterial({color:0xffb347,wireframe:true,transparent:true,opacity:.8,fog:false});
  const core=new THREE.Mesh(new THREE.IcosahedronGeometry(.55,1),hm), orb=new THREE.Mesh(new THREE.TorusGeometry(.95,.025,6,48),new THREE.MeshBasicMaterial({color:0xffd27a,fog:false})); holo.add(core,orb); holo.position.set(A.center.x,A.base+2.6,A.center.z); root.add(holo);
  const layout={spawn:A.spawn,forge:{x:A.center.x+9999,z:A.center.z},beacon:{x:A.center.x,z:A.center.z}};
  return {colliders:[],root,sun,field:A.F,layout,addIsland(){},setIsland(){},
    dispose(){ setField(null); root.traverse(o=>{ if(o.userData.keep){ const m=o.material; if(m){ m.map=null; m.emissiveMap=null; m.dispose(); } return; } o.geometry?.dispose(); o.material?.dispose?.(); }); scene.remove(root); scene.background=null; },
    update(t,pp){ holo.rotation.y=t*.6; orb.rotation.x=t*.9; core.rotation.x=t*.4; holo.position.y=A.base+2.6+Math.sin(t*1.5)*.08; pl.rotation.y=t*.01; sun.position.set(pp.x+30,pp.y+25,pp.z-20); sun.target.position.copy(pp); } };
}
