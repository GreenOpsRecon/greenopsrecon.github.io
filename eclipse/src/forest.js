// ZONA 2 · Bosque de los Ancestros: terreno de relieve real generado (tools/forest.py → assets/zones/forest.bin + forest_ctl.png), 6 capas PBR CC0 (Poly Haven), vegetación y rocas = modelos glTF reales (CC0) instanciados por celdas con LOD y colisiones, agua animada, luciérnagas.
import * as THREE from '../vendor/three.module.min.js';
import {Field, Archi, makeLayout, analyse, connect, ZSC} from './zones.js?v=51';
import {rng} from './data.js?v=51';
import {loadProp,WIND} from './props.js?v=51';
import {buildGrass} from './grass.js?v=51';
import {toonRamp} from './textures/proceduralTextures.js?v=51';
import {computePOI, buildPOI} from './forestpoi.js?v=51';
import {forestTerrainMat, M} from './materials/animeMaterials.js?v=51';

export const FZONE={key:'forest',name:'Bosque de los Ancestros',lvl:[5,9],hint:[.3,.62],arenaH:[.76,.3],dungeon:'Ruinas Arcanas',pal:{sky:['#16305a','#5fa6b8','#f6ecc4'],fog:0xa6cdb4,accent:0x7dff9a}};
export const WL=-.3;                       /* nivel del agua (m) */
let FC=null; export const forestCache=()=>FC;
const AS=new URL('../assets/',import.meta.url), TL=new THREE.TextureLoader();
const ltex=(n,srgb)=>TL.loadAsync(new URL('forest/tex/'+n+'.jpg?v=51',AS)).then(t=>{ t.wrapS=t.wrapT=THREE.RepeatWrapping; t.anisotropy=8; t.colorSpace=srgb?THREE.SRGBColorSpace:THREE.NoColorSpace; return t; });
// definición de la vegetación/rocas: size = dimensión máxima objetivo (m); lod = [[dmin,dmax,fracción de hojas,escala],…]; ground = pendiente máxima
const DEFS=[
 {id:'atree',file:'atree',size:11,n:170,minD:11,s:[.75,1.2],r:.8,dens:c=>.12+.88*c.r,lod:[[0,18,1,1,'atree'],[18,60,1,1,'atree_l1'],[60,150,1,1,'atree_l2']],cast:1,sl:.5},
 {id:'gtree',file:'gtree',size:10.5,n:70,minD:11,s:[.75,1.15],r:.8,dens:c=>.1+.6*c.r,lod:[[0,18,1,1,'gtree'],[18,60,1,1,'gtree_l1'],[60,150,1,1,'gtree_l2']],cast:1,sl:.5},
 {id:'wtree',file:'wtree',size:12,n:60,minD:12,s:[.8,1.2],r:.6,dens:c=>.05+.5*c.r,lod:[[0,18,1,1,'wtree'],[18,60,1,1,'wtree_l1'],[60,150,1,1,'wtree_l2']],cast:1,sl:.5},
 {id:'pine',file:'pine',size:8,n:200,minD:8,s:[.8,1.25],r:1.1,dens:c=>.05+.95*c.r,lod:[[0,18,1,1,'pine'],[18,60,1,1,'pine_l1'],[60,120,1,1,'pine_l1']],cast:1,sl:.6,tint:[.7,1.3,.6]},
 {id:'rocks',file:'rocks1',size:7.5,n:70,minD:14,s:[.7,1.4],r:2.4,dens:()=>1,lod:[[0,220,1,1]],cast:1,sl:1.6,sink:.35},
 {id:'rock9',file:'rock9',size:2.3,n:80,minD:6,s:[.6,1.5],r:.9,dens:()=>1,lod:[[0,150,1,1]],cast:1,sl:1.6,sink:.25},
 {id:'rock7',file:'rock7',size:1.7,n:80,minD:5,s:[.6,1.5],r:.7,dens:()=>1,lod:[[0,130,1,1]],cast:1,sl:1.6,sink:.2},
 {id:'stump',file:'stump',size:1.5,n:30,minD:10,s:[.8,1.4],r:.6,dens:c=>c.r,lod:[[0,110,1,1]],cast:1,sl:.5},
 {id:'trunk',file:'trunk',size:4,n:22,minD:12,s:[.8,1.3],r:0,dens:c=>c.r,lod:[[0,110,1,1]],cast:1,sl:.4},
 {id:'statue',file:'statue',size:3.4,n:0,minD:0,s:[1,1],r:.9,dens:()=>1,lod:[[0,300,1,1]],cast:1,sl:9,fixed:1},
 {id:'fern',file:'fern2',size:1.6,n:550,minD:2,s:[.6,1.3],r:0,dens:c=>.1+c.r*.9,lod:[[0,32,1,1]],cast:0,sl:.7,snd:1},
 {id:'tuft1',file:'tuft1',size:1.3,n:700,minD:1.4,s:[.6,1.3],r:0,dens:c=>.25+c.r*.5,lod:[[0,38,1,1]],cast:0,sl:.7},
 {id:'tuft2',file:'tuft2',size:1.2,n:450,minD:1.6,s:[.6,1.3],r:0,dens:c=>.15+c.r*.4,lod:[[0,38,1,1]],cast:0,sl:.7},
 {id:'shrub',file:'bush',size:2.3,n:300,minD:3,s:[.7,1.4],r:0,dens:c=>.2+c.r*.6,lod:[[0,40,1,1]],cast:0,sl:.7,snd:1}];
const DMS=new Map(), dm=m=>{ let d=DMS.get(m); if(!d){ d=new THREE.MeshDepthMaterial({depthPacking:THREE.RGBADepthPacking,map:m.map,alphaTest:m.alphaTest,side:THREE.DoubleSide}); DMS.set(m,d); } return d; };
const hash=t=>((Math.imul(t,2654435761)>>>8)&1023)/1023;
// copia reducida de una malla de hojas: conserva una fracción de las tarjetas y las agranda para mantener la cobertura (LOD barato sin impostores)
function thin(geo,keep,sc){ const ix=geo.index.array, P=geo.attributes.position.array, Nn=geo.attributes.normal.array, UV=geo.attributes.uv.array, sel=[]; for(let t=0;t<ix.length/3;t++)if(hash(t>>1)<keep)sel.push(t);
  const p=new Float32Array(sel.length*9), n=new Float32Array(sel.length*9), u=new Float32Array(sel.length*6), q=new Uint32Array(sel.length*3);
  sel.forEach((t,o)=>{ let cx=0,cy=0,cz=0; for(let v=0;v<6;v++){ const a=ix[(t&~1)*3+v]*3; cx+=P[a]/6; cy+=P[a+1]/6; cz+=P[a+2]/6; }
    for(let v=0;v<3;v++){ const a=ix[t*3+v], k=o*9+v*3; p[k]=cx+(P[a*3]-cx)*sc; p[k+1]=cy+(P[a*3+1]-cy)*sc; p[k+2]=cz+(P[a*3+2]-cz)*sc; n[k]=Nn[a*3]; n[k+1]=Nn[a*3+1]; n[k+2]=Nn[a*3+2]; u[o*6+v*2]=UV[a*2]; u[o*6+v*2+1]=UV[a*2+1]; q[o*3+v]=o*3+v; } });
  const g=new THREE.BufferGeometry(); g.setAttribute('position',new THREE.BufferAttribute(p,3)); g.setAttribute('normal',new THREE.BufferAttribute(n,3)); g.setAttribute('uv',new THREE.BufferAttribute(u,2)); g.setIndex(new THREE.BufferAttribute(q,1)); return g; }
const bbox=parts=>{ const b=new THREE.Box3(); for(const p of parts){ p.geo.computeBoundingBox(); b.union(p.geo.boundingBox); } return b; };

export async function loadForest(){ if(FC)return FC;
  const [bin,bmp,...tx]=await Promise.all([fetch(new URL('zones/forest.bin?v=51',AS)).then(r=>r.arrayBuffer()), fetch(new URL('zones/forest_ctl.png?v=51',AS)).then(r=>r.blob()).then(b=>createImageBitmap(b,{premultiplyAlpha:'none',colorSpaceConversion:'none'})),
    ...['grass','forest','mud','rock','sand','moss'].map(k=>ltex(k+'_d',true)), ...['grass','forest','rock','moss'].map(k=>ltex(k+'_n',false)), ltex('brick_d',true), ltex('brick_n',false), ltex('cobble_d',true), ltex('cobble_n',false)]);
  const ptex={brick_d:tx[10],brick_n:tx[11],cobble_d:tx[12],cobble_n:tx[13]};
  const props={}; await Promise.all(DEFS.flatMap(d=>[d.file,...d.lod.map(l=>l[4]).filter(Boolean)]).filter((f,i,a)=>a.indexOf(f)===i).map(async f=>{ props[f]=await loadProp(f); }));
  const F=new Field(bin), N=F.N, cs=F.cs, T=F.T, cols=[]; for(let i=0;i<N-1;i+=2)cols.push(i); cols.push(N-1); const n=cols.length, P=new Float32Array(n*n*3), Nn=new Float32Array(n*n*3), Ix=new Uint32Array((n-1)*(n-1)*6), hh=(i,j)=>T[Math.min(N-1,Math.max(0,j))*N+Math.min(N-1,Math.max(0,i))];
  for(let b=0;b<n;b++)for(let a=0;a<n;a++){ const i=cols[a], j=cols[b], k=(b*n+a)*3, nx=hh(i-1,j)-hh(i+1,j), nz=hh(i,j-1)-hh(i,j+1), l=Math.hypot(nx,2*cs,nz); P[k]=F.wx(i); P[k+1]=T[j*N+i]; P[k+2]=F.wz(j); Nn[k]=nx/l; Nn[k+1]=2*cs/l; Nn[k+2]=nz/l; }
  let o=0; for(let b=0;b<n-1;b++)for(let a=0;a<n-1;a++){ const i0=b*n+a, i1=i0+1, i2=i0+n, i3=i2+1; Ix.set([i0,i2,i1,i1,i2,i3],o); o+=6; }
  const geo=new THREE.BufferGeometry(); geo.setAttribute('position',new THREE.BufferAttribute(P,3)); geo.setAttribute('normal',new THREE.BufferAttribute(Nn,3)); geo.setIndex(new THREE.BufferAttribute(Ix,1));
  F.refine(P,Ix); F.ready=true;
  const cv=document.createElement('canvas'); cv.width=cv.height=N; const cx=cv.getContext('2d',{willReadFrequently:true}); cx.drawImage(bmp,0,0,N,N); const cd=cx.getImageData(0,0,N,N).data;
  const ctl=new THREE.Texture(bmp); ctl.flipY=false; ctl.colorSpace=THREE.NoColorSpace; ctl.minFilter=ctl.magFilter=THREE.LinearFilter; ctl.generateMipmaps=false; ctl.needsUpdate=true;
  const dp=new Uint8Array(N*N); for(let k=0;k<N*N;k++)dp[k]=F.F[k]===2?0:Math.max(0,Math.min(255,(WL-T[k])/3*255)); const depth=new THREE.DataTexture(dp,N,N,THREE.RedFormat,THREE.UnsignedByteType); depth.minFilter=depth.magFilter=THREE.LinearFilter; depth.needsUpdate=true;
  const an=(connect(F,FZONE.hint),analyse(F,FZONE.hint)), L=makeLayout(F,FZONE,4242,an), I={i:0,Z:FZONE,field:F,layout:L,geo,tex:null,ctlData:cd,ctlTex:ctl,depth,tx:tx.slice(0,10),ptex};
  const poi=computePOI(F,L,null); I.poi=poi; { cx.lineCap=cx.lineJoin='round'; const px=v=>(v/ZSC-F.X0)/(F.X1-F.X0)*N, pz=v=>(v/ZSC-F.Z0)/(F.Z1-F.Z0)*N; for(const [w,a] of [[7.5,.55],[4.6,1]]){ cx.lineWidth=w; cx.strokeStyle=`rgba(0,95,200,${a})`; for(const r of poi.roads){ cx.beginPath(); r.forEach((q,i)=>i?cx.lineTo(px(q.x),pz(q.z)):cx.moveTo(px(q.x),pz(q.z))); cx.stroke(); } } I.ctlData=cx.getImageData(0,0,N,N).data; const t2=new THREE.Texture(cv); t2.flipY=false; t2.colorSpace=THREE.NoColorSpace; t2.minFilter=t2.magFilter=THREE.LinearFilter; t2.generateMipmaps=false; t2.needsUpdate=true; I.ctlTex=t2; } L.caves=poi.caves; L.ruins=poi.ruins;
  FC=new Archi([I],poi.bridges); FC.forest=true; FC.props=props; FC.base=F.h(L.spawn.x,L.spawn.z); return FC; }

const spr=()=>{ const c=document.createElement('canvas'); c.width=c.height=32; const x=c.getContext('2d'), gr=x.createRadialGradient(16,16,0,16,16,16); gr.addColorStop(0,'#fff'); gr.addColorStop(.35,'rgba(255,255,255,.6)'); gr.addColorStop(1,'rgba(255,255,255,0)'); x.fillStyle=gr; x.fillRect(0,0,32,32); return new THREE.CanvasTexture(c); };
// construye la escena de la zona 2 dentro de `root`; devuelve update(t,posJugador)
export function buildForest(root,Z,scene,H,colliders,coarse){
  const I=Z.isl[0], F=I.field, L=I.layout, N=F.N, EX=F.X1*ZSC, R=rng(31337), [g,f,mu,ro,sa,mo,gn,fn,rn,mn]=I.tx;
  const terr=new THREE.Mesh(I.geo,forestTerrainMat({d:{grass:g,forest:f,mud:mu,rock:ro,sand:sa,moss:mo},n:{grass:gn,forest:fn,rock:rn,moss:mn},ctl:I.ctlTex,ext:EX})); terr.receiveShadow=true; terr.frustumCulled=false; terr.userData.keep=1; root.add(terr);
  // ---- agua (río + lago): plano con shader propio (profundidad desde el campo, espuma en la orilla, reflejo de cielo por fresnel, brillo solar)
  const wm=new THREE.ShaderMaterial({transparent:true,depthWrite:false,uniforms:{t:{value:0},dep:{value:I.depth},ext:{value:EX},fogC:{value:scene.fog.color},fogN:{value:scene.fog.near},fogF:{value:scene.fog.far},sunD:{value:new THREE.Vector3(.5,.7,.4).normalize()}},
    vertexShader:'varying vec3 vP; void main(){ vec4 w=modelMatrix*vec4(position,1.); vP=w.xyz; gl_Position=projectionMatrix*viewMatrix*w; }',
    fragmentShader:`uniform float t,ext,fogN,fogF; uniform sampler2D dep; uniform vec3 fogC,sunD; varying vec3 vP;
 float w2(vec2 p){ return sin(p.x*1.7+t*1.3)*sin(p.y*1.3-t*1.1)+sin(p.x*.9-p.y*1.9+t*.7)*.7+sin(p.x*3.1+p.y*2.3-t*1.9)*.3; }
 void main(){ float d=texture2D(dep,vP.xz/(2.*ext)+.5).r*3.; vec2 p=vP.xz*1.2; float h=w2(p); vec3 n=normalize(vec3(w2(p+vec2(.2,0.))-h,.5,w2(p+vec2(0.,.2))-h)); n=normalize(mix(vec3(0.,1.,0.),n,1.-smoothstep(30.,120.,length(cameraPosition-vP)))); vec3 V=normalize(cameraPosition-vP); float fr=pow(1.-clamp(dot(n,V),0.,1.),3.);
  vec3 col=mix(vec3(.28,.8,.7),vec3(.03,.2,.34),smoothstep(.1,2.2,d)); col=mix(col,vec3(.72,.9,.98),fr*.8); vec3 Hh=normalize(sunD+V); float dist=length(cameraPosition-vP), near=1.-smoothstep(25.,90.,dist); col+=vec3(1.,.95,.8)*smoothstep(.94,.97,dot(n,Hh))*.8*near;
  float foam=smoothstep(.32,.02,d)*(.7+.3*sin(vP.x*2.6+vP.z*2.2+t*2.)*near); col=mix(col,vec3(1.),clamp(foam,0.,1.)*.9);
  float a=clamp(.4+d*.8,0.,.93)+fr*.15; float fg=clamp((dist-fogN)/(fogF-fogN),0.,1.); gl_FragColor=vec4(mix(col,fogC,fg),a); }`});
  const water=new THREE.Mesh(new THREE.PlaneGeometry(EX*2,EX*2,1,1).rotateX(-Math.PI/2),wm); water.position.y=WL; water.renderOrder=3; water.frustumCulled=false; water.userData.keep=1; root.add(water);
  // ---- vegetación y rocas: modelos glTF reales, instanciados por celdas de 96 m con LOD por distancia
  const cd=I.ctlData, ctlAt=(x,z)=>{ const i=Math.min(N-1,Math.max(0,Math.floor((x+EX)/(2*EX)*N))), j=Math.min(N-1,Math.max(0,Math.floor((z+EX)/(2*EX)*N))), k=(j*N+i)*4; return {r:cd[k]/255,g:cd[k+1]/255,b:cd[k+2]/255}; };
  const slope=(x,z)=>Math.hypot(H(x+1.5,z)-H(x-1.5,z),H(x,z+1.5)-H(x,z-1.5))/3;
  const ex=[[L.spawn,15],[L.forge,7],[L.beacon,5],[L.arena,L.arena.r+8],[L.dungeon,8],[L.gate,6],...L.camps.map(c=>[c,8]),...L.chests.map(c=>[c,3]),...(L.ruins||[]).map(c=>[c,11]),...(L.caves||[]).map(c=>[c,9]),...L.nodes.map(c=>[c,2.4])];
  const seg=(x,z,a,b)=>{ const dx=b.x-a.x, dz=b.z-a.z, t=Math.max(0,Math.min(1,((x-a.x)*dx+(z-a.z)*dz)/(dx*dx+dz*dz))); return Math.hypot(x-a.x-dx*t,z-a.z-dz*t); };
  const rd=new Set(); for(const p of I.poi.roads)for(const q of p)rd.add(Math.round(q.x/3)+'_'+Math.round(q.z/3)); const onRoad=(x,z,pad)=>{ const a=Math.round(x/3), b=Math.round(z/3), k=pad>1.5?2:1; for(let i=-k;i<=k;i++)for(let j=-k;j<=k;j++)if(rd.has((a+i)+'_'+(b+j)))return true; return false; };
  const free=(x,z,pad)=>{ for(const [p,r] of ex)if(Math.hypot(x-p.x,z-p.z)<r+pad)return false; return !onRoad(x,z,pad); };
  const face=(p,q)=>Math.atan2(q.x-p.x,q.z-p.z), st=(x,z,to)=>[{x,z},face({x,z},to)], dg=L.dungeon, statues=[st(L.beacon.x+3.5,L.beacon.z,L.beacon),st(dg.x-4.5,dg.z-2,dg),st(dg.x+4.5,dg.z-2,dg),...[0,1,2,3].map(i=>{ const a=i*1.5708+.78; return st(L.arena.x+Math.cos(a)*(L.arena.r+3.5),L.arena.z+Math.sin(a)*(L.arena.r+3.5),L.arena); })];
  const cl=[], big=[], bigAt=(x,z,r)=>big.some(q=>Math.hypot(q[0]-x,q[1]-z)<q[2]+r), CH=96, chunks=new Map(), sc=coarse?.7:1, M4=new THREE.Matrix4(), Q=new THREE.Quaternion(), V3=new THREE.Vector3(), S3=new THREE.Vector3(), E=new THREE.Euler();
  for(const d of DEFS){ const parts=Z.props[d.file], bb=bbox(parts), nrm=d.size/Math.max(...bb.getSize(V3).toArray()), pts=[], nn=Math.round(d.n*(coarse?.6:1)); let tries=0; if(d.fixed)for(const [p,ry] of statues){ pts.push([p.x,p.z,1,ry]); big.push([p.x,p.z,d.r]); colliders.push({x:p.x,z:p.z,r:d.r}); }
    while(pts.length<nn&&tries++<nn*60){ const x=(R()*2-1)*EX*.9, z=(R()*2-1)*EX*.9; if(!F.walk(x,z))continue; const c=ctlAt(x,z); if(R()>d.dens(c)||(!d.snd&&c.b>.4))continue; if(slope(x,z)>d.sl||H(x,z)<.2||!free(x,z,d.r))continue;
      if(d.minD&&pts.some(p=>Math.hypot(p[0]-x,p[1]-z)<d.minD))continue; if(d.r&&bigAt(x,z,d.r))continue; const s=d.s[0]+R()*(d.s[1]-d.s[0]); pts.push([x,z,s,R()*6.283]); if(d.r){ big.push([x,z,d.r*s]); colliders.push({x,z,r:d.r*s}); } }
    d.P=pts; d.pts=pts.map(([x,z,s,ry])=>[x,z,s*nrm,ry,-bb.min.y*s*nrm-(d.sink||0)]);
    // geometrías de cada LOD (hojas reducidas)
    d.geos=d.lod.map(([a,b,keep,k,fl])=>(fl?Z.props[fl]:parts).map(p=>{ const lf=p.mat.alphaTest>0; if(!lf)return p; let mt=p.mat; if(d.tint){ mt=p.mat.clone(); mt.onBeforeCompile=p.mat.onBeforeCompile; mt.customProgramCacheKey=p.mat.customProgramCacheKey; mt.color.setRGB(...d.tint); } return {geo:keep>=1&&k===1?p.geo:thin(p.geo,keep,k),mat:mt}; }));
    d.lod.forEach(([a,b],li)=>{ const cs=d.lod.length>1?[24,48,96][li]:64, gr=new Map(); for(const it of d.pts){ const kx=Math.floor((it[0]+EX)/cs), kz=Math.floor((it[1]+EX)/cs), key=kx+'_'+kz; let q=gr.get(key); if(!q){ q={cx:(kx+.5)*cs-EX,cz:(kz+.5)*cs-EX,r:cs*.71,a:a*sc,b:b*sc,it:[],grp:[]}; gr.set(key,q); } q.it.push(it); }
      for(const q of gr.values()){ for(const p of d.geos[li]){ const im=new THREE.InstancedMesh(p.geo,p.mat,q.it.length); q.it.forEach(([x,z,s,ry,dy],i)=>{ E.set(0,ry,0); Q.setFromEuler(E); M4.compose(V3.set(x,H(x,z)+dy,z),Q,S3.setScalar(s)); im.setMatrixAt(i,M4); }); im.castShadow=!!d.cast&&li===0&&!coarse; if(im.castShadow&&p.mat.alphaTest>0)im.customDepthMaterial=dm(p.mat); im.visible=false; root.add(im); q.grp.push(im); } cl.push(q); } }); }
  // ---- cristales arcanos junto a las formaciones rocosas (emisivos, instanciados)
  { const cp=[]; for(const [x,z,s] of DEFS.find(d=>d.id==='rocks').P) if(R()<.7)for(let i=0,n=3+Math.floor(R()*3);i<n;i++){ const a=R()*6.283, rr=2.2+R()*2.4*s, cx=x+Math.cos(a)*rr, cz=z+Math.sin(a)*rr; if(F.walk(cx,cz)&&slope(cx,cz)<1.2)cp.push([cx,cz,.7+R()*1.5,a]); }
    const geo=new THREE.OctahedronGeometry(.5).scale(.55,1.9,.55).translate(0,.9,0), im=new THREE.InstancedMesh(geo,M.crystal(0x7dff9a),cp.length), im2=new THREE.InstancedMesh(geo,M.crystal(0x5fe8ff),Math.ceil(cp.length/3)); let j=0;
    cp.forEach(([x,z,k,a],i)=>{ E.set((R()-.5)*.5,a,(R()-.5)*.5); Q.setFromEuler(E); M4.compose(V3.set(x,H(x,z)-.1,z),Q,S3.set(k,k*(.8+R()*.6),k)); if(i%3===0&&j<im2.count)im2.setMatrixAt(j++,M4); else im.setMatrixAt(i-j,M4); }); im.count=cp.length-j; im2.count=j; root.add(im,im2); }
  // ---- cascada: cinta sobre la pared de la montaña donde nace el río + neblina
  const wfs=[]; { const p0={x:-128.1,z:-92.7}, dl=Math.hypot(p0.x,p0.z), dx=p0.x/dl, dz=p0.z/dl, pts=[]; let t=0, h0=H(p0.x,p0.z), top=h0; for(;t<70;t+=1.5){ const x=p0.x+dx*t, z=p0.z+dz*t, h=H(x,z); pts.push([x,z,h]); top=Math.max(top,h); if(h-h0>26&&t>8)break; }
    const n=pts.length, pos=[], uv=[], idx=[], wd=2.6, nx=-dz*wd, nz=dx*wd; pts.forEach(([x,z,h],i)=>{ pos.push(x-nx,h+.45,z-nz,x+nx,h+.45,z+nz); uv.push(0,i/(n-1),1,i/(n-1)); if(i<n-1){ const k=i*2; idx.push(k,k+1,k+2,k+1,k+3,k+2); } });
    const g=new THREE.BufferGeometry(); g.setAttribute('position',new THREE.Float32BufferAttribute(pos,3)); g.setAttribute('uv',new THREE.Float32BufferAttribute(uv,2)); g.setIndex(idx);
    const fm=new THREE.ShaderMaterial({transparent:true,depthWrite:false,side:THREE.DoubleSide,uniforms:{t:{value:0}},vertexShader:'varying vec2 vU; void main(){ vU=uv; gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.); }',
      fragmentShader:'uniform float t; varying vec2 vU; void main(){ float e=smoothstep(0.,.18,vU.x)*smoothstep(1.,.82,vU.x); float s=sin(vU.x*34.+sin(vU.x*9.)*2.)*.5+.5; s+=sin(vU.y*26.-t*6.+vU.x*8.)*.35; float a=clamp(s,0.,1.)*e*(.45+.5*smoothstep(1.,.2,vU.y)); gl_FragColor=vec4(mix(vec3(.55,.9,1.),vec3(1.),smoothstep(.5,1.,s)),a*.85); }'});
    const wf=new THREE.Mesh(g,fm); wf.renderOrder=4; wf.frustumCulled=false; wf.userData.keep=1; root.add(wf); wfs.push(fm);
    for(let i=0;i<5;i++){ const m=new THREE.Sprite(new THREE.SpriteMaterial({map:spr(),color:0xdff6ff,transparent:true,opacity:.3,depthWrite:false,fog:true})); m.position.set(p0.x+(R()-.5)*5,WL+1.2+R()*2,p0.z+(R()-.5)*5); m.scale.setScalar(7+R()*4); m.userData.b=[m.position.y,R()*6]; root.add(m); wfs.push(m); } }
  // ---- luciérnagas: puntos aditivos que derivan alrededor del jugador
  const NF=coarse?90:220, fp=new Float32Array(NF*3), fb=Array.from({length:NF},()=>[R()*60,R()*9,R()*60,R()*6.28,.3+R()*.7]), ff=new THREE.Points(new THREE.BufferGeometry().setAttribute('position',new THREE.BufferAttribute(fp,3)),new THREE.PointsMaterial({size:.22,map:spr(),color:0xd8ff9a,transparent:true,opacity:.95,blending:THREE.AdditiveBlending,depthWrite:false,fog:false})); ff.frustumCulled=false; root.add(ff);
  let lt=-9; const PU=buildPOI(root,Z,H,colliders,coarse);
  let canopyMat=null; { const td={P:[],size:1}; { /* copas de esfera retiradas: los árboles nuevos traen copa propia */ const N3=td.P.length*3, bg=new THREE.IcosahedronGeometry(1,2), bm=new THREE.MeshToonMaterial({gradientMap:toonRamp([.42,.68,.9,1])}), im=new THREE.InstancedMesh(bg,bm,N3), Mx=new THREE.Matrix4(), Qq=new THREE.Quaternion(), Ee=new THREE.Euler(), Vv=new THREE.Vector3(), Ss=new THREE.Vector3(), Cc=new THREE.Color(); let n=0;
      bm.onBeforeCompile=sh=>{ sh.vertexShader=sh.vertexShader.replace('void main() {','varying float vBY;\nvoid main() {').replace('#include <begin_vertex>','#include <begin_vertex>\n vBY=position.y;'); sh.fragmentShader=sh.fragmentShader.replace('void main() {','varying float vBY;\nvoid main() {').replace('#include <color_fragment>','#include <color_fragment>\n diffuseColor.rgb*=mix(.7,1.25,smoothstep(-.8,.9,vBY));'); }; bm.customProgramCacheKey=()=>'canopy';
      for(const [x,z,s,ry] of td.P){ const h=td.size*s, y0=H(x,z); for(let k=0;k<3;k++){ const a=ry+k*2.1, rr=h*.16, bx=x+Math.cos(a)*rr, bz=z+Math.sin(a)*rr, by=y0+h*(.56+.06*k), br=h*(.145+.025*((k+1)%3)); Mx.compose(Vv.set(bx,by,bz),Qq.setFromEuler(Ee.set(0,a,0)),Ss.set(br*1.15,br*.85,br*1.15)); im.setMatrixAt(n,Mx); Cc.setHSL(.3+.04*((x*7+z*3)%1+1)%1*.5,.62,.3+.05*k); im.setColorAt(n,Cc); n++; } }
      im.count=n; im.userData.keep=0; root.add(im); canopyMat=bm; } }
  { const pd=DEFS.find(d=>d.id==='pine'); if(pd&&pd.P&&pd.P.length&&canopyMat){ const T=3, im=new THREE.InstancedMesh(new THREE.ConeGeometry(1,1,9,1).translate(0,.5,0),canopyMat,pd.P.length*T), Mx=new THREE.Matrix4(), Qq=new THREE.Quaternion(), Ee=new THREE.Euler(), Vv=new THREE.Vector3(), Ss=new THREE.Vector3(), Cc=new THREE.Color(); let n=0;
      for(const [x,z,s,ry] of pd.P){ const h=pd.size*s, y0=H(x,z); for(let k=0;k<T;k++){ const rr=h*(.3-.07*k), hh=h*.3; Mx.compose(Vv.set(x,y0+h*(.2+.2*k),z),Qq.setFromEuler(Ee.set(0,ry+k,0)),Ss.set(rr,hh,rr)); im.setMatrixAt(n,Mx); Cc.setHSL(.36+.02*k,.62,.19+.05*k); im.setColorAt(n,Cc); n++; } }
      im.count=n; im.userData.keep=0; root.add(im); } }   /* pinos: 3 pisos cónicos con bandas */
  const GU=buildGrass(root,H,ctlAt,F,coarse);
  return (t,pp)=>{ GU(t,pp); PU?.(t); WIND.value=t; wm.uniforms.t.value=t; for(const w of wfs){ if(w.uniforms)w.uniforms.t.value=t; else { w.position.y=w.userData.b[0]+Math.sin(t*.8+w.userData.b[1])*.5; w.material.opacity=.22+.1*Math.sin(t*1.3+w.userData.b[1]); } } wm.uniforms.fogC.value=scene.fog.color; wm.uniforms.fogN.value=scene.fog.near; wm.uniforms.fogF.value=scene.fog.far;
    for(let i=0;i<NF;i++){ const b=fb[i], x=pp.x-30+((b[0]+t*b[4]*1.3+Math.sin(t*.5+b[3])*3)%60+60)%60, z=pp.z-30+((b[2]+t*b[4]*.9+Math.cos(t*.4+b[3])*3)%60+60)%60; fp[i*3]=x; fp[i*3+1]=H(x,z)+1+b[1]*.5+Math.sin(t*1.5+b[3])*.5; fp[i*3+2]=z; } ff.geometry.attributes.position.needsUpdate=true;
    if(t-lt<.3)return; lt=t; for(const q of cl){ const d=Math.hypot(q.cx-pp.x,q.cz-pp.z), v=d+q.r>q.a&&d-q.r<q.b; for(const m of q.grp)m.visible=v; } }; }
