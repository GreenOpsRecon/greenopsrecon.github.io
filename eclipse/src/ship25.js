// Nave nodriza 2.5D (estilo Warframe): la imagen isométrica de la nave es el fondo (cámara ortográfica fija, 45° / 27°), el héroe 3D camina por encima.
// - Colisión y alturas: rejilla de 0,1 m horneada de la imagen (tools/ship25/bake.py → assets/ship25/ship25.bin). 3 niveles (cubierta 0, pasarela 1,4, cúpula 2,8) + escaleras + pasillos ocultos tras las puertas.
// - Oclusión: cada pared es un plano 3D con la MISMA textura (UV = proyección de la imagen), que escribe profundidad: el héroe queda tapado al pasar por detrás y se ve por el hueco de la puerta.
// Ejes (m): X,Z suelo; Y arriba. La cámara mira hacia −X−Z: W = hacia arriba en pantalla.
import * as THREE from '../vendor/three.module.min.js';
import {setField} from './world.js?v=52';

const url=f=>new URL('../assets/ship25/'+f+'?v=52',import.meta.url);
const E=Math.asin; let CACHE=null;

export async function loadShip25(){ if(CACHE)return CACHE;
  const [J,buf,img]=await Promise.all([fetch(url('ship25.json')).then(r=>r.json()),fetch(url('ship25.bin')).then(r=>r.arrayBuffer()),new Promise((ok,ko)=>{ const i=new Image(); i.onload=()=>ok(i); i.onerror=ko; i.src=url('ship.jpg').href; })]);
  const dv=new DataView(buf), [X0,Z0,cell,NX,NZ]=new Float32Array(buf.slice(0,20)), G=new Uint8Array(NX*NZ);
  for(let o=20,p=0;o<buf.byteLength;o+=3){ const v=dv.getUint8(o), n=dv.getUint16(o+1,true); G.fill(v,p,p+n); p+=n; }
  const at=(i,j)=>i<0||j<0||i>=NX||j>=NZ?0:G[j*NX+i];
  const F={
    walk(x,z){ return at(Math.floor((x-X0)/cell),Math.floor((z-Z0)/cell))>0; },
    // altura bilineal entre celdas transitables (escaleras suaves); fuera de la rejilla busca la celda cercana
    h(x,z){ const fx=(x-X0)/cell-.5, fz=(z-Z0)/cell-.5, i=Math.floor(fx), j=Math.floor(fz), tx=fx-i, tz=fz-j; let s=0,w=0;
      for(const [a,b,k] of [[i,j,(1-tx)*(1-tz)],[i+1,j,tx*(1-tz)],[i,j+1,(1-tx)*tz],[i+1,j+1,tx*tz]]){ const v=at(a,b); if(v&&k>0){ s+=(v-1)*.02*k; w+=k; } }
      if(w>0)return s/w;
      for(let r=1;r<=6;r++)for(let a=-r;a<=r;a++)for(let b=-r;b<=r;b++){ if(Math.max(Math.abs(a),Math.abs(b))!==r)continue; const v=at(Math.round(fx)+a,Math.round(fz)+b); if(v)return (v-1)*.02; }
      return 0; },
    top(x,z){ return F.h(x,z); }, inside(x,z){ return F.walk(x,z); },
    nearest(x,z){ if(F.walk(x,z))return [x,z]; for(let r=.2;r<40;r+=.2)for(let a=0,n=Math.ceil(r*14);a<n;a++){ const t=a/n*6.2832, px=x+Math.cos(t)*r, pz=z+Math.sin(t)*r; if(F.walk(px,pz))return [px,pz]; } return [x,z]; } };
  const tex=new THREE.Texture(img); tex.colorSpace=THREE.SRGBColorSpace; tex.anisotropy=8; tex.generateMipmaps=true; tex.minFilter=THREE.LinearMipmapLinearFilter; tex.needsUpdate=true;
  return CACHE={J,F,tex,spawn:{x:J.spawn[0],z:J.spawn[1]}}; }

export function buildShip25(scene,A){
  const {J,F,tex}=A, S=J.S, OX=J.OX, OY=J.OY, W=J.W, Hh=J.H, T=J.T, CP=Math.sqrt(1-T*T), C=Math.SQRT1_2, el=E(T);
  const cam=scene.userData.cam; setField(F); scene.fog=null; scene.background=new THREE.Color(0x03030a);
  const root=new THREE.Group(); scene.add(root);
  // base de la cámara: f = dirección de la vista, r = derecha, u = arriba (pantalla)
  const f=new THREE.Vector3(-Math.cos(el)*C,-Math.sin(el),-Math.cos(el)*C), r=new THREE.Vector3(C,0,-C), u=new THREE.Vector3(-Math.sin(el)*C,Math.cos(el),-Math.sin(el)*C);
  const proj=(X,Z,Y=0)=>[OX+(X-Z)*C*S, OY+(X+Z)*C*T*S-Y*CP*S];
  const c0=new THREE.PerspectiveCamera(); c0.position.copy(f).multiplyScalar(-10); c0.lookAt(0,0,0); c0.updateMatrixWorld(); const Q=c0.quaternion.clone();
  // fondo: la imagen en un plano perpendicular a la vista, muy por detrás de todo
  const bgM=new THREE.MeshBasicMaterial({map:tex,toneMapped:false,fog:false}), bg=new THREE.Mesh(new THREE.PlaneGeometry(W/S,Hh/S),bgM);
  bg.quaternion.copy(Q); bg.position.copy(r).multiplyScalar((W/2-OX)/S).addScaledVector(u,-(Hh/2-OY)/S).addScaledVector(f,70); bg.frustumCulled=false; root.add(bg);
  // paredes oclusoras (mismo UV que el fondo → invisibles salvo por la profundidad), con huecos de puerta
  const mats=[bgM]; let dW=J.doorW/2, dH=J.doorH;
  for(const w of J.walls){ const [ax,az]=w.a, [bx,bz]=w.b, L=Math.hypot(bx-ax,bz-az), P=[[ax,az,0],[bx,bz,0],[bx,bz,w.h],[ax,az,w.h]];
    const g=new THREE.BufferGeometry(); g.setAttribute('position',new THREE.Float32BufferAttribute(P.flatMap(([x,z,y])=>[x,y,z]),3));
    g.setAttribute('uv',new THREE.Float32BufferAttribute(P.flatMap(([x,z,y])=>{ const [px,py]=proj(x,z,y); return [px/W,1-py/Hh]; }),2));
    g.setAttribute('wl',new THREE.Float32BufferAttribute([0,0,L,0,L,w.h,0,w.h],2)); g.setIndex([0,1,2,0,2,3]);
    const dr=new Float32Array(4).fill(-9); w.doors.slice(0,4).forEach((d,i)=>dr[i]=d);
    const m=new THREE.MeshBasicMaterial({map:tex,toneMapped:false,side:THREE.DoubleSide,fog:false});
    m.onBeforeCompile=sh=>{ sh.uniforms.uD={value:dr}; sh.uniforms.uDim={value:new THREE.Vector2(dW,dH)};
      sh.vertexShader=sh.vertexShader.replace('#include <common>','#include <common>\nattribute vec2 wl; varying vec2 vWL;').replace('#include <begin_vertex>','#include <begin_vertex>\nvWL=wl;');
      sh.fragmentShader=sh.fragmentShader.replace('#include <common>','#include <common>\nvarying vec2 vWL; uniform float uD[4]; uniform vec2 uDim;').replace('#include <map_fragment>',
        'for(int i=0;i<4;i++){ if(uD[i]<-1.) continue; float dx=abs(vWL.x-uD[i]), hs=uDim.y-uDim.x; if(dx<uDim.x&&(vWL.y<hs||dx*dx+(vWL.y-hs)*(vWL.y-hs)<uDim.x*uDim.x)) discard; }\n#include <map_fragment>'); };
    m.customProgramCacheKey=()=>'ship25wall'; mats.push(m); const mesh=new THREE.Mesh(g,m); mesh.frustumCulled=false; root.add(mesh); }
  // iluminación para el héroe 3D
  root.add(new THREE.AmbientLight(0xdfe8ff,.8)); const dl=new THREE.DirectionalLight(0xfff0dc,1.25); dl.position.set(8,14,10); root.add(dl); const rim=new THREE.DirectionalLight(0x6fe8ff,.7); rim.position.set(-8,6,-10); root.add(rim);
  // baliza de la consola de despliegue (cúpula de mando) + sombra del jugador
  const bc={x:J.dome[0],z:J.dome[1]}, by=F.h(bc.x,bc.z), beacon=new THREE.Group(), ringM=new THREE.MeshBasicMaterial({color:0x4fe8ff,transparent:true,opacity:.8,side:THREE.DoubleSide,depthWrite:false});
  const ring=new THREE.Mesh(new THREE.RingGeometry(1.2,1.4,48),ringM); ring.rotation.x=-Math.PI/2; ring.position.y=.04; const beam=new THREE.Mesh(new THREE.CylinderGeometry(.9,.9,2.6,24,1,true),new THREE.MeshBasicMaterial({color:0x4fe8ff,transparent:true,opacity:.18,blending:THREE.AdditiveBlending,depthWrite:false,side:THREE.DoubleSide})); beam.position.y=1.3;
  const core=new THREE.Mesh(new THREE.BoxGeometry(.8,.9,.5),new THREE.MeshToonMaterial({color:0x20344a,emissive:0x1b6a88})); core.position.y=.45; beacon.add(ring,beam,core); beacon.position.set(bc.x,by,bc.z); root.add(beacon);
  const sh=new THREE.Mesh(new THREE.CircleGeometry(.55,24),new THREE.MeshBasicMaterial({color:0x000000,transparent:true,opacity:.38,depthWrite:false})); sh.rotation.x=-Math.PI/2; root.add(sh);
  mats.push(ringM,beam.material,core.material,sh.material);
  // cámara ortográfica: la altura visible (m) es `zoom`; se recorta para no salir de la imagen
  const state={view:'in',person:'tp',zoom:15,fit:false,cx:null,cy:null}, MAXZ=Hh/S;
  cam.near=1; cam.far=500; cam.updateProjectionMatrix=function(){ const h=state.zoom/2, w=h*(this.aspect||innerWidth/innerHeight); this.projectionMatrix.makeOrthographic(-w,w,h,-h,1,500); this.projectionMatrixInverse.copy(this.projectionMatrix).invert(); }; cam.updateProjectionMatrix();
  const setZoom=z=>{ state.zoom=Math.max(7,Math.min(MAXZ,z)); cam.updateProjectionMatrix(); };
  const onWheel=e=>{ if(document.getElementById('start')?.style.display!=='none'&&false)return; setZoom(state.zoom*(e.deltaY>0?1.1:.91)); }; addEventListener('wheel',onWheel,{passive:true});
  const tgt=new THREE.Vector3();
  return {colliders:[],root,ortho:true,hubSpd:[.62,.95],sun:{castShadow:false,position:new THREE.Vector3(),target:{position:new THREE.Vector3()}},field:F,layout:{spawn:A.spawn,forge:{x:9999,z:0},beacon:bc},addIsland(){},setIsland(){},fpv:true,state,
    togglePerson(){ setZoom(state.zoom>12?9:15); }, toggleView(){ state.fit=!state.fit; if(state.fit){ state.z0=state.zoom; setZoom(MAXZ); } else setZoom(state.z0||15); },
    camera(c,P,I){ I.yaw=Math.PI/4; I.pitch=.3; P.wrap.visible=true;
      // objetivo = el jugador, en coordenadas de la imagen; se limita para que la vista no salga del dibujo
      const [px,py]=proj(P.pos.x,P.pos.z,P.pos.y+1.0), vh=state.zoom*S, vw=vh*(c.aspect||innerWidth/innerHeight);
      let tx=px, ty=py; tx=vw>=W?W/2:Math.max(vw/2,Math.min(W-vw/2,tx)); ty=vh>=Hh?Hh/2:Math.max(vh/2,Math.min(Hh-vh/2,ty));
      if(state.cx===null){ state.cx=tx; state.cy=ty; } const k=state.fit?1:1-Math.pow(.0008,Math.min(.1,this._dt||.016)); state.cx+=(tx-state.cx)*k; state.cy+=(ty-state.cy)*k;
      const sx=(state.cx-px)/S, sy=-(state.cy-py)/S;   // desplazamiento en el plano de pantalla
      tgt.set(P.pos.x,P.pos.y+1.0,P.pos.z).addScaledVector(r,sx).addScaledVector(u,sy);
      c.position.copy(tgt).addScaledVector(f,-200); c.quaternion.copy(Q); c.updateMatrixWorld(); },
    dispose(){ removeEventListener('wheel',onWheel); setField(null); delete cam.updateProjectionMatrix; cam.near=.1; cam.far=600; cam.fov=58; cam.updateProjectionMatrix();
      root.traverse(o=>{ if(o.geometry)o.geometry.dispose(); }); for(const m of mats){ if(m.map===tex)m.map=null; m.dispose(); } scene.remove(root); scene.background=null; },
    update(t,pp){ const dt=Math.min(.1,t-(this._t||t)); this._t=t; this._dt=dt; sh.position.set(pp.x,pp.y+.04,pp.z); ring.rotation.z+=dt*.8; ringM.opacity=.55+.25*Math.sin(t*3); beam.scale.setScalar(1+.04*Math.sin(t*2)); } };
}
