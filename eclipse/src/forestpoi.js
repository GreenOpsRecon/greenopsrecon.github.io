// Zona 1 (Bosque): puntos de interés calculados sobre el relieve real: cuevas (al pie de los acantilados), ruinas modulares, caminos (Dijkstra sobre el campo) y puentes (donde el camino cruza el agua).
import * as THREE from '../vendor/three.module.min.js';
import {rng} from './data.js?v=51';
import {M, outline} from './materials/animeMaterials.js?v=51';
const WL=-.3, ST=4;
export const RUINS=[{id:'ruins0',name:'Ruinas del Alba'},{id:'ruins1',name:'Templo Hundido'},{id:'ruins2',name:'Santuario Olvidado'}];
export function computePOI(F,L,Z){
  const N=F.N, n=N/ST|0, R=rng(777), cx=a=>a*ST+2, ij=(x,z)=>[Math.round(F.fx(x)),Math.round(F.fz(z))];
  const wat=(i,j,r=2)=>{ for(let b=-r;b<=r;b++)for(let a=-r;a<=r;a++){ const ii=i+a, jj=j+b; if(ii>=0&&jj>=0&&ii<N&&jj<N&&F.F[jj*N+ii]===1)return true; } return false; };
  const cell=(a,b)=>{ const i=cx(a), j=cx(b), k=j*N+i; if(F.F[k]===2)return 0; if(F.F[k]===1)return 3; if(!F.blocked[k])return 1; return wat(i,j,3)?1.4:0; };
  const cost=new Float32Array(n*n); for(let b=0;b<n;b++)for(let a=0;a<n;a++)cost[b*n+a]=cell(a,b);
  const wxz=(a,b)=>[F.wx(cx(a)),F.wz(cx(b))], cl=(x,z)=>{ const [i,j]=ij(x,z); return [Math.min(n-1,Math.max(0,i/ST|0)),Math.min(n-1,Math.max(0,j/ST|0))]; };
  const pts=[L.spawn,L.forge,L.beacon,L.arena,L.dungeon,L.gate,...L.camps,...L.chests], far=(x,z,d)=>pts.every(p=>Math.hypot(p.x-x,p.z-z)>d);
  const hat=(x,z)=>F.h(x,z), flat=(x,z,r)=>{ let lo=1e9,hi=-1e9; for(let a=0;a<8;a++){ const t=a*.785, y=hat(x+Math.cos(t)*r,z+Math.sin(t)*r); if(!F.walk(x+Math.cos(t)*r,z+Math.sin(t)*r))return 9; lo=Math.min(lo,y); hi=Math.max(hi,y); } return hi-lo; };
  // ---- cuevas: celdas andables junto a la pared de roca (bloqueadas no-agua) y lejos del spawn
  const cave=[], rock=(i,j)=>{ let sx=0,sz=0,c=0; for(let b=-9;b<=9;b++)for(let a=-9;a<=9;a++){ const ii=i+a, jj=j+b; if(ii<0||jj<0||ii>=N||jj>=N)continue; const k=jj*N+ii; if(F.F[k]===0&&F.blocked[k]){ sx+=a; sz+=b; c++; } } return [c,sx,sz]; };
  const cand=[]; for(let b=3;b<n-3;b++)for(let a=3;a<n-3;a++){ if(cost[b*n+a]!==1)continue; const [x,z]=wxz(a,b), [c,sx,sz]=rock(cx(a),cx(b)); if(c<28||c>120)continue; if(Math.hypot(x-L.spawn.x,z-L.spawn.z)<80||!far(x,z,26)||H2(x,z)<.4)continue; if(wat(cx(a),cx(b),6))continue; const fl=flat(x,z,3); if(fl>.9)continue; cand.push({x,z,c,ang:Math.atan2(-sx,-sz),fl}); }
  function H2(x,z){ return hat(x,z)-WL; }
  for(let i=cand.length-1;i>0;i--){ const j=Math.floor(R()*(i+1)); [cand[i],cand[j]]=[cand[j],cand[i]]; }
  cand.sort((p,q)=>q.c-p.c+ (R()-.5)*40);
  for(const c of cand){ if(cave.length>=3)break; if(cave.every(q=>Math.hypot(q.x-c.x,q.z-c.z)>110))cave.push({x:c.x,z:c.z,ang:c.ang,id:'cave'+cave.length,i:cave.length}); }
  // ---- ruinas: claros llanos (0 cerca del camino al inicio, 1 y 2 lejos)
  const ru=[], rc=[]; for(let b=3;b<n-3;b++)for(let a=3;a<n-3;a++){ if(cost[b*n+a]!==1)continue; const [x,z]=wxz(a,b); if(!far(x,z,24)||H2(x,z)<.6||wat(cx(a),cx(b),5)||cave.some(q=>Math.hypot(q.x-x,q.z-z)>0&&Math.hypot(q.x-x,q.z-z)<50))continue; const fl=flat(x,z,7); if(fl>1.1)continue; rc.push({x,z,d:Math.hypot(x-L.spawn.x,z-L.spawn.z),fl}); }
  rc.sort(()=>R()-.5);
  const pick=(f)=>{ const c=rc.find(c=>f(c.d)&&ru.every(q=>Math.hypot(q.x-c.x,q.z-c.z)>95)); if(c)ru.push({x:c.x,z:c.z,ang:R()*6.28,...RUINS[ru.length],i:ru.length}); };
  pick(d=>d>55&&d<110); pick(d=>d>130); pick(d=>d>95);
  // ---- cruces: tramos estrechos del río/lago (ancho mínimo en alguna dirección) con orillas andables
  const cross=[], isW=(x,z)=>{ const [i,j]=ij(x,z); return i>=0&&j>=0&&i<N&&j<N&&F.F[j*N+i]===1; }, land=(x,z)=>F.walk(x,z)&&!isW(x,z);
  { const cc=[]; for(let b=2;b<n-2;b++)for(let a=2;a<n-2;a++){ if(cost[b*n+a]!==3)continue; const [x,z]=wxz(a,b); let best=null; for(let t=0;t<12;t++){ const th=t*.2618, dx=Math.cos(th), dz=Math.sin(th); let l1=0,l2=0; while(l1<30&&isW(x+dx*l1,z+dz*l1))l1+=1; while(l2<30&&isW(x-dx*l2,z-dz*l2))l2+=1; const w=l1+l2; if(w>=5&&w<=26&&(!best||w<best.w)){ const A={x:x-dx*(l2+2.2),z:z-dz*(l2+2.2)}, B={x:x+dx*(l1+2.2),z:z+dz*(l1+2.2)}; if(land(A.x,A.z)&&land(B.x,B.z)&&Math.abs(F.h(A.x,A.z)-F.h(B.x,B.z))<2.2&&flat(A.x,A.z,2)<1.2&&flat(B.x,B.z,2)<1.2)best={w,A,B}; } } if(best&&far((best.A.x+best.B.x)/2,(best.A.z+best.B.z)/2,25)&&[...ru,...cave].every(q=>Math.hypot(q.x-best.A.x,q.z-best.A.z)>30))cc.push(best); }
    cc.sort(()=>R()-.5); cc.sort((p,q)=>Math.abs(p.w-13)-Math.abs(q.w-13)+(R()-.5)*8); for(const c of cc){ if(cross.length>=3)break; const mx=(c.A.x+c.B.x)/2, mz=(c.A.z+c.B.z)/2; if(cross.every(q=>Math.hypot(q.mx-mx,q.mz-mz)>90))cross.push({...c,mx,mz}); } }
  // ---- caminos: Dijkstra con agua cara; cada destino se une al camino ya existente (árbol)
  const road=new Uint8Array(n*n), paths=[], [sa,sb]=cl(L.spawn.x,L.spawn.z); road[sb*n+sa]=1;
  const dest=[...ru,...cave,...cross.flatMap(c=>[c.A,c.B]),L.arena,L.dungeon,L.gate,L.forge].filter(Boolean).sort((p,q)=>Math.hypot(p.x-L.spawn.x,p.z-L.spawn.z)-Math.hypot(q.x-L.spawn.x,q.z-L.spawn.z));
  const dist=new Float64Array(n*n), prev=new Int32Array(n*n), D8=[[1,0,1],[-1,0,1],[0,1,1],[0,-1,1],[1,1,1.41],[-1,1,1.41],[1,-1,1.41],[-1,-1,1.41]];
  for(const d of dest){ const [a0,b0]=cl(d.x,d.z); dist.fill(1e9); prev.fill(-1); const hp=[[0,b0*n+a0]]; dist[b0*n+a0]=0; let goal=-1;
    const push=(c,k)=>{ hp.push([c,k]); let i=hp.length-1; while(i>0){ const p=(i-1)>>1; if(hp[p][0]<=hp[i][0])break; [hp[p],hp[i]]=[hp[i],hp[p]]; i=p; } }, pop=()=>{ const t=hp[0], l=hp.pop(); if(hp.length){ hp[0]=l; let i=0; for(;;){ let m=i, a=2*i+1, b=a+1; if(a<hp.length&&hp[a][0]<hp[m][0])m=a; if(b<hp.length&&hp[b][0]<hp[m][0])m=b; if(m===i)break; [hp[m],hp[i]]=[hp[i],hp[m]]; i=m; } } return t; };
    if(cost[b0*n+a0]===0)cost[b0*n+a0]=1;
    while(hp.length){ const [c,k]=pop(); if(c>dist[k])continue; if(road[k]){ goal=k; break; } const a=k%n, b=k/n|0; for(const [da,db,w] of D8){ const aa=a+da, bb=b+db; if(aa<0||bb<0||aa>=n||bb>=n)continue; const kk=bb*n+aa, cc=cost[kk]; if(!cc)continue; const nc=c+w*cc; if(nc<dist[kk]){ dist[kk]=nc; prev[kk]=k; push(nc,kk); } } }
    if(goal<0)continue; const cells=[]; for(let k=goal;k>=0;k=prev[k]){ cells.push(k); road[k]=1; } paths.push(cells.map(k=>{ const [x,z]=wxz(k%n,k/n|0); return {x,z}; })); }
  // suavizado + remuestreo a ~2 m; los extremos se anclan al destino
  const smooth=p=>{ let q=p; for(let it=0;it<4;it++)q=q.map((v,i)=>i&&i<q.length-1?{x:(q[i-1].x+v.x*2+q[i+1].x)/4,z:(q[i-1].z+v.z*2+q[i+1].z)/4}:v); const o=[q[0]]; for(let i=1;i<q.length;i++){ const a=o[o.length-1], b=q[i], l=Math.hypot(b.x-a.x,b.z-a.z); if(l>=2.2)o.push(b); } return o; };
  const roads=paths.map(smooth).filter(p=>p.length>2);
  // ---- puentes: tramos mojados de cada camino
  const mkb=(a,b,nat)=>{ const len=Math.hypot(b.x-a.x,b.z-a.z), dx=(b.x-a.x)/len, dz=(b.z-a.z)/len; return {from:0,to:0,ax:a.x,az:a.z,ay:Math.max(F.h(a.x,a.z),WL+.55),bx:b.x,bz:b.z,by:Math.max(F.h(b.x,b.z),WL+.55),dx,dz,len,w:1.8,forest:1,nat}; };
  const br=cross.map((c,i)=>mkb(c.A,c.B,i===1)), isWet=(x,z)=>{ const [i,j]=ij(x,z); return !F.walk(x,z)&&wat(i,j,1); };
  for(const p of roads){ for(let i=1;i<p.length-1;i++){ if(!isWet(p[i].x,p[i].z))continue; let s=i-1, e=i; while(e<p.length-1&&(isWet(p[e].x,p[e].z)||(e+1<p.length&&isWet(p[e+1].x,p[e+1].z))))e++; const a=p[Math.max(0,s-1)], b=p[Math.min(p.length-1,e+1)], len=Math.hypot(b.x-a.x,b.z-a.z); i=e;
      if(len<4||len>70||br.some(q=>Math.hypot((q.ax+q.bx-a.x-b.x)/2,(q.az+q.bz-a.z-b.z)/2)<12))continue; 
      br.push(mkb(a,b,false)); } }
  return {caves:cave,ruins:ru,roads,bridges:br};
}

/* ------------------------------ construcción ------------------------------ */
const WOODMAT=()=>{ const c=document.createElement('canvas'); c.width=c.height=256; const x=c.getContext('2d'); x.fillStyle='#7a5535'; x.fillRect(0,0,256,256); for(let i=0;i<8;i++){ x.fillStyle=i%2?'#8a6040':'#6e4b2d'; x.fillRect(0,i*32+1,256,30); for(let k=0;k<40;k++){ x.fillStyle='rgba(40,20,8,.18)'; x.fillRect(Math.random()*256,i*32+3+Math.random()*26,20+Math.random()*60,1); } } const t=new THREE.CanvasTexture(c); t.wrapS=t.wrapT=THREE.RepeatWrapping; t.colorSpace=THREE.SRGBColorSpace; t.anisotropy=4; return t; };
function triUV(geo,sc){ geo=geo.index?geo.toNonIndexed():geo; const p=geo.attributes.position, nm=geo.attributes.normal, uv=new Float32Array(p.count*2); for(let i=0;i<p.count;i++){ const ax=Math.abs(nm.getX(i)), ay=Math.abs(nm.getY(i)), az=Math.abs(nm.getZ(i)); let u,v; if(ay>=ax&&ay>=az){ u=p.getX(i); v=p.getZ(i); } else if(ax>=az){ u=p.getZ(i); v=p.getY(i); } else { u=p.getX(i); v=p.getY(i); } uv[i*2]=u/sc; uv[i*2+1]=v/sc; } geo.setAttribute('uv',new THREE.BufferAttribute(uv,2)); return geo; }
export function buildPOI(root,Z,H,colliders,coarse){
  const I=Z.isl[0], P=I.poi, tx=I.tx, R=rng(5150); if(!P)return null;
  const mk=(d,n,rep)=>{ return new THREE.MeshStandardMaterial({map:d,normalMap:n,roughness:.92,metalness:0,color:0xffffff,emissive:0xffffff,emissiveMap:d,emissiveIntensity:.8}); };
  const brick=mk(I.ptex.brick_d,I.ptex.brick_n), cob=mk(I.ptex.cobble_d,I.ptex.cobble_n), rock=new THREE.MeshStandardMaterial({map:tx[3],roughness:.95,color:0xb8b2a6}), wm=new THREE.MeshStandardMaterial({map:WOODMAT(),roughness:.9}), wdark=new THREE.MeshStandardMaterial({color:0x4a3220,roughness:.95});
  const add=(g,geo,mat,x,y,z,ry=0,rx=0,rz=0,cast=true)=>{ const m=new THREE.Mesh(geo,mat); m.position.set(x,y,z); m.rotation.set(rx,ry,rz); m.castShadow=cast&&!coarse; m.receiveShadow=true; g.add(m); return m; };
  const bx=(w,h,d,sc=2.2)=>triUV(new THREE.BoxGeometry(w,h,d),sc), cy=(r0,r1,h,sc=2.2,s=12)=>triUV(new THREE.CylinderGeometry(r0,r1,h,s),sc);
  // ---------- puentes: de madera (tablones, barandas, postes) y natural (tronco caído con musgo)
  for(const b of Z.br){ const g=new THREE.Group(), L=b.len, W=b.w; g.position.set(b.ax,b.ay,b.az); g.rotation.y=Math.atan2(b.dx,b.dz); g.userData.keep=1;
    const slope=Math.atan2(b.by-b.ay,L), deck=new THREE.Group(); deck.rotation.x=-slope; g.add(deck);
    if(!b.nat){ const wt=wm.clone(); wt.map=wm.map.clone(); wt.map.needsUpdate=true; wt.map.repeat.set(1,L/2.5); add(deck,new THREE.BoxGeometry(W*2,.22,L),wt,0,-.12,L/2);
      for(const s of[-1,1]){ add(deck,new THREE.BoxGeometry(.2,.3,L+.4),wdark,s*(W-.1),-.3,L/2); add(deck,new THREE.BoxGeometry(.12,.12,L),wdark,s*(W-.1),.95,L/2); for(let t=0;t<=L;t+=2.4){ const p=add(deck,new THREE.CylinderGeometry(.09,.11,1.15,6),wdark,s*(W-.1),.45,Math.min(L,t)); p.castShadow=false; } }
      for(let t=1;t<L;t+=4)for(const s of[-1,1])add(g,new THREE.CylinderGeometry(.14,.18,Math.max(2.6,L*0+3),6),wdark,s*(W-.4),-1.5,t,0,0,0,false); }
    else { const geo=triUV(new THREE.CylinderGeometry(.55,.7,L+3,9),1.5).rotateX(Math.PI/2); for(const o of[-.95,0,.95]){ const m=add(deck,geo,wm,o,-.35+(o?0:.12),L/2); m.rotation.z=o*.03; } add(deck,bx(W*2,.12,L-1,1.5),new THREE.MeshStandardMaterial({map:tx[5],roughness:1,color:0x9ab07a}),0,.0,L/2,0,0,0,false); }
    root.add(g); }
  // ---------- caminos de tierra: cinta que sigue el relieve (omite los tramos sobre agua = puentes)
  { const am=document.createElement('canvas'); am.width=64; am.height=4; const ax=am.getContext('2d'), gr=ax.createLinearGradient(0,0,64,0); gr.addColorStop(0,'#000'); gr.addColorStop(.28,'#fff'); gr.addColorStop(.72,'#fff'); gr.addColorStop(1,'#000'); ax.fillStyle=gr; ax.fillRect(0,0,64,4);
    const mt=tx[2].clone(); mt.repeat.set(1,1); mt.needsUpdate=true; const rm=new THREE.MeshStandardMaterial({map:mt,alphaMap:new THREE.CanvasTexture(am),transparent:true,roughness:1,color:0xb09a80,polygonOffset:true,polygonOffsetFactor:-3,polygonOffsetUnits:-3,depthWrite:false});
    for(const p of P.roads){ const pos=[], uv=[], idx=[]; let v=0; p.forEach((q,i)=>{ const a=p[Math.max(0,i-1)], b=p[Math.min(p.length-1,i+1)], dx=b.x-a.x, dz=b.z-a.z, l=Math.hypot(dx,dz)||1, nx=-dz/l*1.7, nz=dx/l*1.7; if(i)v+=Math.hypot(q.x-p[i-1].x,q.z-p[i-1].z)/3.5; pos.push(q.x-nx,H(q.x-nx,q.z-nz)+.14,q.z-nz,q.x+nx,H(q.x+nx,q.z+nz)+.14,q.z+nz); uv.push(0,v,1,v); if(i&&Z.field.walk(q.x,q.z)&&Z.field.walk(p[i-1].x,p[i-1].z)&&!Z.field.strip(q.x,q.z)){ const k=i*2; idx.push(k-2,k-1,k,k-1,k+1,k); } });
      if(!idx.length)continue; const g=new THREE.BufferGeometry(); g.setAttribute('position',new THREE.Float32BufferAttribute(pos,3)); g.setAttribute('uv',new THREE.Float32BufferAttribute(uv,2)); g.setIndex(idx); g.computeVertexNormals(); const m=new THREE.Mesh(g,rm); m.receiveShadow=true; m.renderOrder=1; m.frustumCulled=false; m.userData.keep=1; root.add(m); } }
  // ---------- ruinas modulares
  const ruin=(S)=>{ const g=new THREE.Group(), gy=(()=>{ let m=-1e9; for(let a=0;a<12;a++)m=Math.max(m,H(S.x+Math.cos(a*.52)*7,S.z+Math.sin(a*.52)*7)); return Math.max(m,H(S.x,S.z)); })(); g.position.set(S.x,0,S.z); g.rotation.y=S.ang; const lp=(lx,lz)=>[S.x+lx*Math.cos(S.ang)+lz*Math.sin(S.ang), S.z-lx*Math.sin(S.ang)+lz*Math.cos(S.ang)], col=(lx,lz,r)=>{ const [x,z]=lp(lx,lz); colliders.push({x,z,r}); };
    const y0=gy+.08; add(g,cy(7.6,7.9,1.4,3,28),cob,0,y0-.7,0,0,0,0,false); add(g,cy(5.6,5.6,.12,3,28),brick,0,y0+.04,0,0,0,0,false); add(g,cy(1.5,1.5,.1,3,6),cob,0,y0+.1,0,0,0,0,false);
    const rune=add(g,new THREE.TorusGeometry(3.6,.07,6,40).rotateX(Math.PI/2),M.glow(0x5fffd0,{t:.9}),0,y0+.12,0,0,0,0,false); rune.userData.rune=1;
    for(let i=0;i<8;i++){ const a=i/8*6.283, x=Math.cos(a)*5.8, z=Math.sin(a)*5.8, br=R()<.45, h=br?1.2+R()*1.4:4.2, ang=a;
      if(i===0||i===1&&false)continue; add(g,cy(.55,.62,h,2.2,10),brick,x,y0+h/2,z); add(g,bx(1.5,.3,1.5),brick,x,y0+.15,z); if(!br){ add(g,bx(1.6,.4,1.6),brick,x,y0+h+.2,z); } else { add(g,cy(.55,.6,2.2,2.2,10),brick,x+Math.cos(a)*1.4,y0+.55,z+Math.sin(a)*1.4,0,0,1.45+R()*.2,false).rotation.y=a; }
      col(x,z,.65); }
    // arco de entrada (lado +z) con piedra angular brillante
    for(const s of[-1,1]){ add(g,bx(1.1,4.8,1.1),brick,s*2.2,y0+2.4,7.6); col(s*2.2,7.6,.7); } add(g,bx(6.2,1.0,1.3),brick,0,y0+5.1,7.6); add(g,new THREE.OctahedronGeometry(.45),M.glow(0x5fffd0,{t:1}),0,y0+4.1,7.6,0,0,0,false);
    // muros rotos
    for(const [mx,mz,ry,w] of[[-6.2,-3.6,.5,5],[6,-4.2,-.6,4.2]]){ const m=new THREE.Group(); m.position.set(mx,y0,mz); m.rotation.y=ry; g.add(m); add(m,bx(w,2.6,.8),brick,0,1.3,0); add(m,bx(w*.5,1.1,.8),brick,-w*.25,3.15,0); add(m,bx(w+.4,.5,1.1),cob,0,.25,0,0,0,0,false); for(let t=-w/2+.6;t<=w/2-.4;t+=1.2){ const lx=mx+Math.cos(ry)*t, lz=mz-Math.sin(ry)*t; col(lx,lz,.6); } }
    // altar con gema flotante y bloques caídos
    add(g,bx(2.4,1.1,1.5),cob,0,y0+.55,-1); add(g,bx(2.8,.3,1.9),brick,0,y0+1.25,-1); const gem=add(g,new THREE.OctahedronGeometry(.5).scale(.7,1.4,.7),M.crystal(0x5fffd0),0,y0+2.5,-1,0,0,0,false); gem.userData.gem=y0+2.5; col(0,-1,1.5);
    for(let i=0;i<5;i++){ const a=R()*6.28, r=2.5+R()*4; add(g,bx(.6+R()*.9,.5+R()*.6,.6+R()*.9),R()<.5?brick:cob,Math.cos(a)*r,y0+.25,Math.sin(a)*r,R()*3,R()*.4,R()*.4); }
    root.add(g); return gem; };
  const gems=P.ruins.map(ruin);
  // ---------- bocas de cueva: arco de roca con interior oscuro y cristales
  for(const C of P.caves){ const g=new THREE.Group(), gy=H(C.x,C.z); g.position.set(C.x,gy,C.z); g.rotation.y=C.ang; const rk=(w,h,d,x,y,z,ry)=>{ const geo=new THREE.DodecahedronGeometry(1,1), p=geo.attributes.position; for(let i=0;i<p.count;i++){ const k=1+.18*Math.sin(p.getX(i)*5.3+p.getY(i)*3.1+C.i)*Math.cos(p.getZ(i)*4.7); p.setXYZ(i,p.getX(i)*k*w,p.getY(i)*k*h,p.getZ(i)*k*d); } geo.computeVertexNormals(); const m=add(g,triUV(geo,3),rock,x,y,z,ry); return m; };
    rk(1.9,3.6,2.2,-3,1.8,0,.3); rk(1.9,3.6,2.2,3,1.8,0,-.4); rk(4.2,1.6,2.6,0,4.4,0,0); rk(2.6,2.4,2.2,-4.8,1.2,1.4,1); rk(2.6,2.4,2.2,4.8,1.2,1.4,2); rk(6,3,3,0,3.2,-2.6,0);
    const hole=add(g,new THREE.CircleGeometry(2.7,24),new THREE.MeshBasicMaterial({color:0x04020a,fog:false}),0,2.3,-.6,0,0,0,false); hole.scale.y=1.05;
    const cm=M.crystal(CAVE_GLOW[C.i%3]); for(let i=0;i<5;i++)add(g,new THREE.OctahedronGeometry(.4).scale(.5,1.8,.5),cm,(i-2)*1.3+(R()-.5)*.5,.6,1.9+R()*.8,0,0,(R()-.5)*.5,(R()-.5)*.5,false);
    root.add(g); for(const s of[-1,1])colliders.push({x:C.x+Math.cos(C.ang)*s*3.2,z:C.z-Math.sin(C.ang)*s*3.2,r:1.6}); }
  return (t)=>{ gems.forEach(g=>{ g.position.y=g.userData.gem+Math.sin(t*1.6)*.15; g.rotation.y=t*.8; }); };
}
const CAVE_GLOW=[0x5fffd0,0x9a7aff,0xff8a4a];
