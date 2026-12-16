// Hornea la colisión de la plataforma de mando: rejilla 2D con altura del suelo por celda (varios escalones) y máscara transitable.
// Uso: node bakehub.mjs in.glb out.bin [escala=5] [debug.png] [rotY_grados=0] [modo=hub|room] [capH=.95] [base=hist|min]  → hub.bin = Float32[10] (k,base,ox,oz,cell,N,spawnX,spawnZ,centroX,centroZ) + Float32[N*N] (altura) + Uint8[N*N] (1=transitable). Opcional: tercer archivo PNG de depuración.
import fs from 'fs'; import {readGlb} from '../src/glbread.js'; import sharp from 'sharp';
const [inp,out,ks='5',dbg,rs='0',mode='hub',ch='.95',bs='hist']=process.argv.slice(2), k=+ks, ROT=+rs*Math.PI/180, ROOM=mode==='room',  CELL=.2, RAD=.38, CAPH=+ch, SPR=3.8, D4=[[1,0],[-1,0],[0,1],[0,-1]];
const buf=fs.readFileSync(inp), {acc,pr,T,S}=readGlb(buf.buffer.slice(buf.byteOffset,buf.byteOffset+buf.byteLength)), P=acc(pr.attributes.POSITION), I=acc(pr.indices), nv=P.length/3;
for(let v=0;v<nv;v++)for(let c=0;c<3;c++)P[v*3+c]=(P[v*3+c]*S[c]+T[c])*k;
if(ROT){ const c=Math.cos(ROT),s=Math.sin(ROT); for(let v=0;v<nv;v++){ const x=P[v*3],z=P[v*3+2]; P[v*3]=x*c+z*s; P[v*3+2]=-x*s+z*c; } }
let mn=[1e9,1e9,1e9],mx=[-1e9,-1e9,-1e9]; for(let v=0;v<nv;v++)for(let c=0;c<3;c++){ mn[c]=Math.min(mn[c],P[v*3+c]); mx[c]=Math.max(mx[c],P[v*3+c]); }
console.log('tamaño m',mx.map((x,i)=>(x-mn[i]).toFixed(2)).join(' x '),'min',mn.map(x=>x.toFixed(2)).join(','));
const BH=.05, nb=Math.ceil((mx[1]-mn[1])/BH)+1, hist=new Float64Array(nb), tris=I.length/3, A=new Float32Array(tris*9);
for(let t=0;t<tris;t++){ for(let j=0;j<3;j++){ const v=I[t*3+j]; A.set([P[v*3],P[v*3+1],P[v*3+2]],t*9+j*3); } }
const nrm=t=>{ const p=A.subarray(t*9,t*9+9), ux=p[3]-p[0],uy=p[4]-p[1],uz=p[5]-p[2],wx=p[6]-p[0],wy=p[7]-p[1],wz=p[8]-p[2], nx=uy*wz-uz*wy,ny=uz*wx-ux*wz,nz=ux*wy-uy*wx, l=Math.hypot(nx,ny,nz)||1; return [ny/l,l/2]; };
for(let t=0;t<tris;t++){ const [ny,ar]=nrm(t); if(ny>.9) hist[Math.floor((A[t*9+1]-mn[1])/BH)]+=ar; }
const hm=Math.max(...hist); let fb=0; for(let i=0;i<nb;i++) if(hist[i]>hm*.25){ fb=i; break; } const base=bs==='min'?mn[1]+.01:mn[1]+(fb+.5)*BH, CAP=base+CAPH; console.log('base y',base.toFixed(2),'tope andable',CAP.toFixed(2));
const ox=mn[0], oz=mn[2], N=Math.ceil(Math.max(mx[0]-mn[0],mx[2]-mn[2])/CELL)+2, hg=new Float32Array(N*N).fill(NaN), blk=new Uint8Array(N*N);
const samp=(t,fn)=>{ const p=A.subarray(t*9,t*9+9), e=Math.max(Math.hypot(p[0]-p[3],p[2]-p[5]),Math.hypot(p[0]-p[6],p[2]-p[8]),Math.hypot(p[3]-p[6],p[5]-p[8])), n=Math.max(1,Math.ceil(e/(CELL*.5)));
  for(let i=0;i<=n;i++)for(let j=0;j<=n-i;j++){ const u=i/n,v=j/n,w=1-u-v; fn(p[0]*w+p[3]*u+p[6]*v,p[1]*w+p[4]*u+p[7]*v,p[2]*w+p[5]*u+p[8]*v); } };
// 1) suelo = superficie con normal hacia arriba más alta por debajo del tope
for(let t=0;t<tris;t++){ if(nrm(t)[0]<.6)continue; samp(t,(x,y,z)=>{ if(y>CAP)return; const c=Math.floor((z-oz)/CELL)*N+Math.floor((x-ox)/CELL); if(!(hg[c]>=y))hg[c]=y; }); }
// 2) obstáculos: cualquier superficie entre 0,5 y 1,45 m sobre el suelo local
for(let t=0;t<tris;t++){ samp(t,(x,y,z)=>{ const c=Math.floor((z-oz)/CELL)*N+Math.floor((x-ox)/CELL), h=hg[c]; if(h!==h){ if(ROOM&&y>base+.3&&y<base+1.45)blk[c]=1; return; } if(y>h+(ROOM&&CAPH<.3?.3:.5)&&y<h+1.45)blk[c]=1; }); }
if(ROOM)for(let i=0;i<N*N;i++) if(hg[i]!==hg[i])hg[i]=base;
const R=Math.ceil(RAD/CELL), dist=new Int16Array(N*N).fill(999), q=[]; for(let i=0;i<N*N;i++) if(blk[i]||(!ROOM&&hg[i]!==hg[i])){ dist[i]=0; q.push(i); } for(let h=0;h<q.length;h++){ const i=q[h],x=i%N,z=(i/N)|0; for(const [dx,dz] of D4){ const a=x+dx,b=z+dz; if(a<0||b<0||a>=N||b>=N)continue; const j=b*N+a; if(dist[j]>dist[i]+1){ dist[j]=dist[i]+1; q.push(j); } } }
// 3) región alcanzable desde el punto de aparición (borde sur de la plataforma, mirando al centro); saltos de altura > .55 m cortan el paso
const cx=(mn[0]+mx[0])/2, cz=(mn[2]+mx[2])/2; let sp=-1,sd=1e9; for(let i=0;i<N*N;i++){ if(dist[i]<R)continue; const x=ox+(i%N+.5)*CELL,z=oz+(((i/N)|0)+.5)*CELL, d=Math.hypot(x-cx,z-(cz+SPR)); if(d<sd){ sd=d; sp=i; } }
const ok=new Uint8Array(N*N), st=[sp]; ok[sp]=1; while(st.length){ const i=st.pop(),x=i%N,z=(i/N)|0; for(const [dx,dz] of D4){ const a=x+dx,b=z+dz; if(a<0||b<0||a>=N||b>=N)continue; const j=b*N+a; if(!ok[j]&&dist[j]>=R&&Math.abs(hg[j]-hg[i])<=.55){ ok[j]=1; st.push(j); } } }
let cnt=0; for(const v of ok)cnt+=v; const spx=ox+(sp%N+.5)*CELL, spz=oz+(((sp/N)|0)+.5)*CELL; console.log('celdas',cnt,'área m²',(cnt*CELL*CELL).toFixed(1),'spawn',spx.toFixed(2),spz.toFixed(2),'centro',cx.toFixed(2),cz.toFixed(2));
// relleno de alturas para celdas sin suelo (cámara/entidades fuera de la plataforma): se usa la base
for(let i=0;i<N*N;i++) if(hg[i]!==hg[i])hg[i]=base;
const meta=new Float32Array([k,base,ox,oz,CELL,N,spx,spz,cx,cz]); fs.writeFileSync(out,Buffer.concat([Buffer.from(meta.buffer),Buffer.from(hg.buffer),Buffer.from(ok)]));
if(dbg){ const px=Buffer.alloc(N*N*3); for(let i=0;i<N*N;i++){ const t=Math.min(255,Math.max(0,Math.round((hg[i]-base)/1.2*200))); px.set(ok[i]?[40,t+55,90]:blk[i]?[200,60,60]:[30,30,40],i*3); } px.set([255,255,0],sp*3); await sharp(px,{raw:{width:N,height:N,channels:3}}).resize(N*3,N*3,{kernel:'nearest'}).png().toFile(dbg); }
