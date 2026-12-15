// Convierte maps/<n>.h32 + _top.png en maps/<n>.bin: T (uint16 altura superior) | O (uint16 suelo estimado por apertura) | F (uint8: 1=agua, 2=vacío) | minimapa se genera aparte
import fs from 'fs'; import sharp from 'sharp';
const n=process.argv[2], R=+(process.argv[3]||34); const m=JSON.parse(fs.readFileSync(`maps/${n}.meta.json`)), N=m.N; const Hh=new Float32Array(fs.readFileSync(`maps/${n}.h32`).buffer.slice(0));
const {data:C}=await sharp(`maps/${n}_top.png`).raw().toBuffer({resolveWithObject:true});
const y0=m.y0,y1=m.y1,vo=(h)=>h<-1e8; const T=new Float32Array(N*N); for(let k=0;k<N*N;k++)T[k]=vo(Hh[k])?y0:Hh[k];
function pass(src,r,op){ const tmp=new Float32Array(N*N),out=new Float32Array(N*N); // separable min/max
  for(let j=0;j<N;j++)for(let i=0;i<N;i++){ let v=op>0?-1e9:1e9; for(let d=-r;d<=r;d++){ const x=Math.min(N-1,Math.max(0,i+d)),w=src[j*N+x]; v=op>0?Math.max(v,w):Math.min(v,w); } tmp[j*N+i]=v; }
  for(let j=0;j<N;j++)for(let i=0;i<N;i++){ let v=op>0?-1e9:1e9; for(let d=-r;d<=r;d++){ const y=Math.min(N-1,Math.max(0,j+d)),w=tmp[y*N+i]; v=op>0?Math.max(v,w):Math.min(v,w); } out[j*N+i]=v; } return out; }
const O=pass(pass(T,R,-1),R,1); // apertura: elimina copas de árboles / estructuras más estrechas que 2R
const buf=Buffer.alloc(N*N*5), q=v=>Math.max(0,Math.min(65535,Math.round((v-y0)/(y1-y0)*65535)));
const F=new Uint8Array(N*N); let wc=0,vc=0;
for(let k=0;k<N*N;k++){ buf.writeUInt16LE(q(T[k]),k*2); buf.writeUInt16LE(q(O[k]),N*N*2+k*2);
  const r=C[k*3],g=C[k*3+1],b=C[k*3+2]; let f=0; if(vo(Hh[k]))f=2; else if(b>r+38&&g>r+22&&b>105&&g>95)f=1; F[k]=f; if(f===1)wc++; if(f===2)vc++; }
Buffer.from(F).copy(buf,N*N*4); fs.writeFileSync(`maps/${n}.bin`,buf);
// depuración: azul=agua, negro=vacío, rojo=obstáculo (T-O>.035), verde=andable
const dbg=Buffer.alloc(N*N*3); for(let k=0;k<N*N;k++){ let c=[40,160,60]; if(F[k]===1)c=[40,90,255]; else if(F[k]===2)c=[0,0,0]; else if(T[k]-O[k]>.035)c=[230,50,50]; dbg.set(c,k*3); }
await sharp(dbg,{raw:{width:N,height:N,channels:3}}).png().toFile(`maps/${n}_dbg.png`); console.log(n,'agua',(wc/N/N*100).toFixed(1)+'%','vacío',(vc/N/N*100).toFixed(1)+'%');
