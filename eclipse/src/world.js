import * as THREE from '../vendor/three.module.min.js';
import {WORLD_R, ARENA, CAMPS, smooth, rng, clamp} from './data.js?v=2';

export function H(x,z){
  let h = Math.sin(x*.07)*Math.cos(z*.06)*2.4 + Math.sin(x*.15+z*.11)*.8 + Math.cos(z*.05+x*.03)*1.6;
  const d0=Math.hypot(x,z), da=Math.hypot(x-ARENA.x,z-ARENA.z);
  return h*smooth(7,18,d0)*smooth(ARENA.r+2,ARENA.r+12,da);
}
export function buildWorld(scene){
  const colliders=[]; const R=rng(7);
  // cielo y niebla
  const sky=document.createElement('canvas'); sky.width=2; sky.height=256; const sc=sky.getContext('2d');
  const g=sc.createLinearGradient(0,0,0,256); g.addColorStop(0,'#1b1642'); g.addColorStop(.55,'#7a5aa8'); g.addColorStop(1,'#f0b6a0'); sc.fillStyle=g; sc.fillRect(0,0,2,256);
  scene.background=new THREE.CanvasTexture(sky); scene.fog=new THREE.Fog(0xb890b8,60,210);
  // eclipse en el cielo
  const ecl=new THREE.Group();
  ecl.add(new THREE.Mesh(new THREE.CircleGeometry(26,48),new THREE.MeshBasicMaterial({color:0x07040f,fog:false})));
  const corona=new THREE.Mesh(new THREE.RingGeometry(26,36,48),new THREE.MeshBasicMaterial({color:0xffb0e0,fog:false,transparent:true,opacity:.55,blending:THREE.AdditiveBlending,depthWrite:false}));
  corona.position.z=-.1; ecl.add(corona); ecl.position.set(40,95,-300); ecl.lookAt(0,20,0); scene.add(ecl);
  // luces
  scene.add(new THREE.HemisphereLight(0xcdb6ff,0x4a3a5a,1.05));
  const sun=new THREE.DirectionalLight(0xffd9c0,2.1); sun.position.set(40,60,25); sun.castShadow=true;
  sun.shadow.mapSize.set(2048,2048); const sh=sun.shadow.camera; sh.left=sh.bottom=-34; sh.right=sh.top=34; sh.near=1; sh.far=160; sun.shadow.bias=-.0006;
  scene.add(sun); scene.add(sun.target);
  // terreno
  const N=110, geo=new THREE.PlaneGeometry(WORLD_R*2.4,WORLD_R*2.4,N,N); geo.rotateX(-Math.PI/2);
  const p=geo.attributes.position, col=new Float32Array(p.count*3), c=new THREE.Color();
  for(let i=0;i<p.count;i++){
    const x=p.getX(i),z=p.getZ(i),h=H(x,z); p.setY(i,h);
    const da=Math.hypot(x-ARENA.x,z-ARENA.z), n=(Math.sin(x*.3)*Math.cos(z*.27)+1)*.5;
    c.setHSL(.28+n*.05,.45,.3+h*.02+n*.06);
    if(da<ARENA.r+6) c.lerp(new THREE.Color(0x6b6478),smooth(ARENA.r+6,ARENA.r-2,da));
    if(Math.hypot(x,z)<9) c.lerp(new THREE.Color(0xc2b48a),smooth(9,4,Math.hypot(x,z)));
    col.set([c.r,c.g,c.b],i*3);
  }
  geo.setAttribute('color',new THREE.BufferAttribute(col,3)); geo.computeVertexNormals();
  const ground=new THREE.Mesh(geo,new THREE.MeshLambertMaterial({vertexColors:true})); ground.receiveShadow=true; scene.add(ground);
  // árboles (instanciados)
  const trunkG=new THREE.CylinderGeometry(.25,.4,2.2,6).translate(0,1.1,0), leafG=new THREE.ConeGeometry(1.7,4.2,7).translate(0,4,0);
  const spots=[]; const free=(x,z)=>{ if(Math.hypot(x,z)<14)return false; if(Math.hypot(x-ARENA.x,z-ARENA.z)<ARENA.r+8)return false; for(const k of CAMPS) if(Math.hypot(x-k.x,z-k.z)<13)return false; return true; };
  while(spots.length<170){ const a=R()*Math.PI*2, r=14+R()*(WORLD_R-10), x=Math.cos(a)*r, z=Math.sin(a)*r; if(free(x,z))spots.push([x,z,.8+R()*.9]); }
  const trunks=new THREE.InstancedMesh(trunkG,new THREE.MeshLambertMaterial({color:0x4a3328}),spots.length);
  const leaves=new THREE.InstancedMesh(leafG,new THREE.MeshLambertMaterial({color:0xffffff}),spots.length);
  const m=new THREE.Matrix4(), q=new THREE.Quaternion(), s=new THREE.Vector3();
  spots.forEach(([x,z,k],i)=>{ m.compose(new THREE.Vector3(x,H(x,z),z),q,s.set(k,k,k)); trunks.setMatrixAt(i,m); leaves.setMatrixAt(i,m);
    leaves.setColorAt(i,new THREE.Color().setHSL(.33+R()*.12,.5,.22+R()*.12)); colliders.push({x,z,r:.7*k}); });
  trunks.castShadow=leaves.castShadow=true; scene.add(trunks,leaves);
  // rocas
  const rockG=new THREE.DodecahedronGeometry(1,0), rocks=new THREE.InstancedMesh(rockG,new THREE.MeshLambertMaterial({color:0x7a7088,flatShading:true}),50); let ri=0;
  while(ri<50){ const a=R()*Math.PI*2,r=12+R()*(WORLD_R-8),x=Math.cos(a)*r,z=Math.sin(a)*r; if(!free(x,z))continue; const k=.8+R()*1.6;
    m.compose(new THREE.Vector3(x,H(x,z)+k*.3,z),new THREE.Quaternion().setFromEuler(new THREE.Euler(R(),R()*6,R())),s.set(k,k*.8,k)); rocks.setMatrixAt(ri++,m); colliders.push({x,z,r:k*.85}); }
  rocks.castShadow=true; scene.add(rocks);
  // pilares y cristales del anillo de la arena
  const pillarG=new THREE.BoxGeometry(2,9,2).translate(0,4.5,0), pm=new THREE.MeshLambertMaterial({color:0x8c849c});
  const crystalG=new THREE.OctahedronGeometry(.9), crystalM=new THREE.MeshBasicMaterial({color:0xff4fa0});
  for(let i=0;i<12;i++){ const a=i/12*Math.PI*2, x=ARENA.x+Math.cos(a)*(ARENA.r+1), z=ARENA.z+Math.sin(a)*(ARENA.r+1);
    if(i===3){continue} // entrada (lado +z hacia el jugador)
    const pl=new THREE.Mesh(pillarG,pm); pl.position.set(x,H(x,z),z); pl.castShadow=true; scene.add(pl);
    const cr=new THREE.Mesh(crystalG,crystalM); cr.position.set(x,H(x,z)+10.2,z); cr.scale.y=1.6; scene.add(cr); colliders.push({x,z,r:1.5}); }
  // cristales de corrupción en cada campamento + faro de inicio
  const corG=new THREE.ConeGeometry(.6,3,5).translate(0,1.5,0), corM=new THREE.MeshBasicMaterial({color:0xa050ff});
  for(const k of CAMPS) for(let i=0;i<5;i++){ const a=i*1.3,x=k.x+Math.cos(a)*2.2,z=k.z+Math.sin(a)*2.2; const c2=new THREE.Mesh(corG,corM); c2.position.set(x,H(x,z),z); c2.rotation.z=(R()-.5)*.5; c2.scale.setScalar(.6+R()*.9); scene.add(c2); }
  const beacon=new THREE.Mesh(new THREE.OctahedronGeometry(.8),new THREE.MeshBasicMaterial({color:0x7fe8ff})); beacon.position.set(0,H(0,0)+2.2,-4); beacon.scale.y=1.7; scene.add(beacon);
  colliders.push({x:0,z:-4,r:.9});
  return {colliders, update(t,playerPos){ beacon.rotation.y=t; beacon.position.y=H(0,0)+2.2+Math.sin(t*2)*.15; corona.material.opacity=.45+Math.sin(t*.8)*.1;
    sun.position.set(playerPos.x+40,60,playerPos.z+25); sun.target.position.copy(playerPos); }};
}
// resuelve colisión círculo-vs-obstáculos y límites del mundo (muta pos)
export function collide(world,pos,rad){
  for(const c of world.colliders){ const dx=pos.x-c.x,dz=pos.z-c.z,d=Math.hypot(dx,dz),m=c.r+rad; if(d<m&&d>1e-4){pos.x=c.x+dx/d*m;pos.z=c.z+dz/d*m;} }
  const d=Math.hypot(pos.x,pos.z); if(d>WORLD_R){pos.x*=WORLD_R/d;pos.z*=WORLD_R/d;}
  pos.y=H(pos.x,pos.z);
}
