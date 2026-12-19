// Nave 2.5D independiente: imagen isométrica como escenario (cámara ortográfica), colisión horneada (assets/ship25.bin),
// paredes oclusoras con la misma textura y un personaje simple. Ejes en metros: X,Z suelo, Y arriba; la cámara mira hacia −X−Z.
import * as THREE from 'three';
const [J,buf,img]=await Promise.all([fetch('assets/ship25.json').then(r=>r.json()),fetch('assets/ship25.bin').then(r=>r.arrayBuffer()),new Promise((ok,ko)=>{const i=new Image();i.onload=()=>ok(i);i.onerror=ko;i.src='assets/ship.jpg';})]);
// --- rejilla de colisión / altura (RLE: v=0 bloqueado, v-1 = altura/0.02) ---
const dv=new DataView(buf),[X0,Z0,CELL,NX,NZ]=new Float32Array(buf.slice(0,20)),G=new Uint8Array(NX*NZ);
for(let o=20,p=0;o<buf.byteLength;o+=3){const n=dv.getUint16(o+1,true);G.fill(dv.getUint8(o),p,p+n);p+=n;}
const at=(i,j)=>i<0||j<0||i>=NX||j>=NZ?0:G[j*NX+i];
const walk=(x,z)=>at(Math.floor((x-X0)/CELL),Math.floor((z-Z0)/CELL))>0;
function hgt(x,z){const fx=(x-X0)/CELL-.5,fz=(z-Z0)/CELL-.5,i=Math.floor(fx),j=Math.floor(fz),tx=fx-i,tz=fz-j;let s=0,w=0;
  for(const[a,b,k]of[[i,j,(1-tx)*(1-tz)],[i+1,j,tx*(1-tz)],[i,j+1,(1-tx)*tz],[i+1,j+1,tx*tz]]){const v=at(a,b);if(v&&k>0){s+=(v-1)*.02*k;w+=k;}}
  return w>0?s/w:0;}
// --- escena y cámara ---
const canvas=document.getElementById('c'),renderer=new THREE.WebGLRenderer({canvas,antialias:true});renderer.setPixelRatio(Math.min(devicePixelRatio,2));
const scene=new THREE.Scene();scene.background=new THREE.Color(0x03030a);
const S=J.S,OX=J.OX,OY=J.OY,W=J.W,HH=J.H,T=J.T,CP=Math.sqrt(1-T*T),C=Math.SQRT1_2,el=Math.asin(T);
const proj=(X,Z,Y=0)=>[OX+(X-Z)*C*S,OY+(X+Z)*C*T*S-Y*CP*S];
const f=new THREE.Vector3(-Math.cos(el)*C,-Math.sin(el),-Math.cos(el)*C),r=new THREE.Vector3(C,0,-C),u=new THREE.Vector3(-Math.sin(el)*C,Math.cos(el),-Math.sin(el)*C);
const cam=new THREE.PerspectiveCamera();cam.position.copy(f).multiplyScalar(-10);cam.lookAt(0,0,0);cam.updateMatrixWorld();const Q=cam.quaternion.clone();
let zoom=15;const MAXZ=HH/S;
cam.updateProjectionMatrix=function(){const h=zoom/2,w=h*innerWidth/innerHeight;this.projectionMatrix.makeOrthographic(-w,w,h,-h,1,500);this.projectionMatrixInverse.copy(this.projectionMatrix).invert();};
const resize=()=>{renderer.setSize(innerWidth,innerHeight,false);cam.updateProjectionMatrix();};addEventListener('resize',resize);resize();
const tex=new THREE.Texture(img);tex.colorSpace=THREE.SRGBColorSpace;tex.anisotropy=8;tex.minFilter=THREE.LinearMipmapLinearFilter;tex.needsUpdate=true;
const bg=new THREE.Mesh(new THREE.PlaneGeometry(W/S,HH/S),new THREE.MeshBasicMaterial({map:tex,toneMapped:false}));
bg.quaternion.copy(Q);bg.position.copy(r).multiplyScalar((W/2-OX)/S).addScaledVector(u,-(HH/2-OY)/S).addScaledVector(f,70);bg.frustumCulled=false;scene.add(bg);
// paredes oclusoras: plano 3D con la misma textura (UV = proyección) y hueco de puerta; escriben profundidad
for(const w of J.walls){const[ax,az]=w.a,[bx,bz]=w.b,L=Math.hypot(bx-ax,bz-az),P=[[ax,az,0],[bx,bz,0],[bx,bz,w.h],[ax,az,w.h]],g=new THREE.BufferGeometry();
  g.setAttribute('position',new THREE.Float32BufferAttribute(P.flatMap(([x,z,y])=>[x,y,z]),3));
  g.setAttribute('uv',new THREE.Float32BufferAttribute(P.flatMap(([x,z,y])=>{const[px,py]=proj(x,z,y);return[px/W,1-py/HH];}),2));
  g.setAttribute('wl',new THREE.Float32BufferAttribute([0,0,L,0,L,w.h,0,w.h],2));g.setIndex([0,1,2,0,2,3]);
  const dr=new Float32Array(4).fill(-9);w.doors.slice(0,4).forEach((d,i)=>dr[i]=d);
  const m=new THREE.MeshBasicMaterial({map:tex,toneMapped:false,side:THREE.DoubleSide});
  m.onBeforeCompile=sh=>{sh.uniforms.uD={value:dr};sh.uniforms.uDim={value:new THREE.Vector2(J.doorW/2,J.doorH)};
    sh.vertexShader=sh.vertexShader.replace('#include <common>','#include <common>\nattribute vec2 wl; varying vec2 vWL;').replace('#include <begin_vertex>','#include <begin_vertex>\nvWL=wl;');
    sh.fragmentShader=sh.fragmentShader.replace('#include <common>','#include <common>\nvarying vec2 vWL; uniform float uD[4]; uniform vec2 uDim;').replace('#include <map_fragment>',
      'for(int i=0;i<4;i++){ if(uD[i]<-1.) continue; float dx=abs(vWL.x-uD[i]), hs=uDim.y-uDim.x; if(dx<uDim.x&&(vWL.y<hs||dx*dx+(vWL.y-hs)*(vWL.y-hs)<uDim.x*uDim.x)) discard; }\n#include <map_fragment>');};
  m.customProgramCacheKey=()=>'wall';const mesh=new THREE.Mesh(g,m);mesh.frustumCulled=false;scene.add(mesh);}
// --- personaje simple (figura de cajas) ---
scene.add(new THREE.AmbientLight(0xdfe8ff,1.1));const dl=new THREE.DirectionalLight(0xfff0dc,1.4);dl.position.set(8,14,10);scene.add(dl);
const hero=new THREE.Group(),mt=c=>new THREE.MeshToonMaterial({color:c}),bx=(w,h,d,c,x,y,z)=>{const m=new THREE.Mesh(new THREE.BoxGeometry(w,h,d),mt(c));m.position.set(x,y,z);return m;};
const torso=bx(.55,.7,.32,0xe8782a,0,1.25,0),head=bx(.3,.3,.3,0xf1d2b0,0,1.8,0),legL=bx(.2,.8,.22,0x1d2a4a,-.14,.4,0),legR=bx(.2,.8,.22,0x1d2a4a,.14,.4,0),armL=bx(.14,.62,.16,0xe8782a,-.36,1.25,0),armR=bx(.14,.62,.16,0xe8782a,.36,1.25,0);
for(const[m,py]of[[legL,.8],[legR,.8],[armL,1.55],[armR,1.55]]){const p=new THREE.Group();p.position.y=py;m.position.y-=py;p.add(m);hero.add(p);m.userData.p=p;}
hero.add(torso,head,bx(.5,.08,.34,0x20d8e8,0,.97,0));scene.add(hero);
const shadow=new THREE.Mesh(new THREE.CircleGeometry(.5,24),new THREE.MeshBasicMaterial({color:0,transparent:true,opacity:.38,depthWrite:false}));shadow.rotation.x=-Math.PI/2;scene.add(shadow);
// --- control ---
const pos={x:J.spawn[0],z:J.spawn[1]};let face=0,ph=0,cx=null,cy=null,fit=false,z0=15;const keys=new Set();
addEventListener('keydown',e=>{keys.add(e.code);if(e.code==='KeyV'){fit=!fit;if(fit){z0=zoom;zoom=MAXZ;}else zoom=z0;cam.updateProjectionMatrix();}});addEventListener('keyup',e=>keys.delete(e.code));
addEventListener('wheel',e=>{zoom=Math.max(7,Math.min(MAXZ,zoom*(e.deltaY>0?1.1:.91)));cam.updateProjectionMatrix();},{passive:true});
const down=(...c)=>c.some(k=>keys.has(k));let last=performance.now();
function tick(now){const dt=Math.min(.05,(now-last)/1000);last=now;
  // W = arriba en pantalla = (−X,−Z); D = derecha = (+X,−Z)
  let ix=(down('KeyD','ArrowRight')?1:0)-(down('KeyA','ArrowLeft')?1:0),iy=(down('KeyW','ArrowUp')?1:0)-(down('KeyS','ArrowDown')?1:0),mx=0,mz=0;
  if(ix||iy){mx=(ix-iy)*C;mz=(-ix-iy)*C;const l=Math.hypot(mx,mz);mx/=l;mz/=l;const sp=down('ShiftLeft','ShiftRight')?7:4.2;
    const nx=pos.x+mx*sp*dt,nz=pos.z+mz*sp*dt; if(walk(nx,nz)){pos.x=nx;pos.z=nz;}else if(walk(nx,pos.z))pos.x=nx;else if(walk(pos.x,nz))pos.z=nz;
    face=Math.atan2(mx,mz);ph+=dt*sp*2.2;}
  const y=hgt(pos.x,pos.z),sw=(mx||mz)?Math.sin(ph)*.7:0;hero.position.set(pos.x,y,pos.z);hero.rotation.y=face;shadow.position.set(pos.x,y+.04,pos.z);
  legL.userData.p.rotation.x=sw;legR.userData.p.rotation.x=-sw;armL.userData.p.rotation.x=-sw;armR.userData.p.rotation.x=sw;
  // cámara: sigue al personaje sin salir de la imagen
  const[px,py]=proj(pos.x,pos.z,y+1),vh=zoom*S,vw=vh*innerWidth/innerHeight;
  const tx=vw>=W?W/2:Math.max(vw/2,Math.min(W-vw/2,px)),ty=vh>=HH?HH/2:Math.max(vh/2,Math.min(HH-vh/2,py));
  if(cx===null){cx=tx;cy=ty;}const k=fit?1:1-Math.pow(.0008,dt);cx+=(tx-cx)*k;cy+=(ty-cy)*k;
  const tg=new THREE.Vector3(pos.x,y+1,pos.z).addScaledVector(r,(cx-px)/S).addScaledVector(u,-(cy-py)/S);
  cam.position.copy(tg).addScaledVector(f,-200);cam.quaternion.copy(Q);cam.updateMatrixWorld();
  renderer.render(scene,cam);requestAnimationFrame(tick);}
requestAnimationFrame(tick);window.__nave={pos,walk,hgt};
