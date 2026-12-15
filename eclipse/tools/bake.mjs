import {NodeIO} from '@gltf-transform/core'; import {KHRONOS_EXTENSIONS,EXTTextureWebP} from '@gltf-transform/extensions'; import draco3d from 'draco3dgltf'; import sharp from 'sharp'; import fs from 'fs';
const [inp,name,G=512]=process.argv.slice(2); const N=+G;
const io=new NodeIO().registerExtensions([...KHRONOS_EXTENSIONS,EXTTextureWebP]).registerDependencies({'draco3d.decoder':await draco3d.createDecoderModule()});
const doc=await io.read(inp), root=doc.getRoot(), mesh=root.listMeshes()[0], prim=mesh.listPrimitives()[0], node=root.listNodes()[0];
const P=prim.getAttribute('POSITION').getArray(), UV=prim.getAttribute('TEXCOORD_0').getArray(), I=prim.getIndices().getArray();
const mat=prim.getMaterial(), tex=mat.getBaseColorTexture(); const img=await sharp(Buffer.from(tex.getImage())).removeAlpha().raw().toBuffer({resolveWithObject:true}); const {width:TW,height:TH}=img.info, TD=img.data;
console.log(name,'verts',P.length/3,'tris',I.length/3,'tex',TW,TH,'node',node.getTranslation(),node.getScale());
let mn=[1e9,1e9,1e9],mx=[-1e9,-1e9,-1e9]; for(let i=0;i<P.length;i+=3)for(let k=0;k<3;k++){ mn[k]=Math.min(mn[k],P[i+k]); mx[k]=Math.max(mx[k],P[i+k]); } console.log('bounds',mn.map(v=>v.toFixed(3)),mx.map(v=>v.toFixed(3)));
const X0=mn[0],X1=mx[0],Z0=mn[2],Z1=mx[2], sx=(X1-X0)/N, sz=(Z1-Z0)/N, Hh=new Float32Array(N*N).fill(-1e9), C=new Uint8Array(N*N*3);
const samp=(u,v,o)=>{ const x=Math.min(TW-1,Math.max(0,Math.floor((u%1+1)%1*TW))), y=Math.min(TH-1,Math.max(0,Math.floor((1-((v%1+1)%1))*TH))); }; // (no se usa)
function px(u,v){ // glTF: v hacia abajo desde arriba (flipY=false) → y=v*TH
  const x=Math.min(TW-1,Math.max(0,Math.floor(u*TW))), y=Math.min(TH-1,Math.max(0,Math.floor(v*TH))); const o=(y*TW+x)*3; return [TD[o],TD[o+1],TD[o+2]]; }
for(let t=0;t<I.length;t+=3){ const a=I[t]*3,b=I[t+1]*3,c=I[t+2]*3; const ax=P[a],az=P[a+2],bx=P[b],bz=P[b+2],cx=P[c],cz=P[c+2];
  const i0=Math.max(0,Math.floor((Math.min(ax,bx,cx)-X0)/sx)), i1=Math.min(N-1,Math.floor((Math.max(ax,bx,cx)-X0)/sx)), j0=Math.max(0,Math.floor((Math.min(az,bz,cz)-Z0)/sz)), j1=Math.min(N-1,Math.floor((Math.max(az,bz,cz)-Z0)/sz));
  const den=(bz-cz)*(ax-cx)+(cx-bx)*(az-cz); if(Math.abs(den)<1e-14)continue;
  for(let j=j0;j<=j1;j++)for(let i=i0;i<=i1;i++){ const x=X0+(i+.5)*sx, z=Z0+(j+.5)*sz; const l1=((bz-cz)*(x-cx)+(cx-bx)*(z-cz))/den, l2=((cz-az)*(x-cx)+(ax-cx)*(z-cz))/den, l3=1-l1-l2; if(l1<-1e-6||l2<-1e-6||l3<-1e-6)continue;
    const y=l1*P[a+1]+l2*P[b+1]+l3*P[c+1]; const k=j*N+i; if(y>Hh[k]){ Hh[k]=y; const u=l1*UV[I[t]*2]+l2*UV[I[t+1]*2]+l3*UV[I[t+2]*2], v=l1*UV[I[t]*2+1]+l2*UV[I[t+1]*2+1]+l3*UV[I[t+2]*2+1]; const q=px(u,v); C[k*3]=q[0];C[k*3+1]=q[1];C[k*3+2]=q[2]; } } }
let has=0; for(const h of Hh)if(h>-1e8)has++; console.log('cobertura',(has/N/N*100).toFixed(1)+'%');
fs.writeFileSync(`maps/${name}.h32`,Buffer.from(Hh.buffer)); fs.writeFileSync(`maps/${name}.meta.json`,JSON.stringify({N,X0,X1,Z0,Z1,y0:mn[1],y1:mx[1]}));
await sharp(Buffer.from(C),{raw:{width:N,height:N,channels:3}}).png().toFile(`maps/${name}_top.png`);
// relieve sombreado para ver alturas
const hs=new Uint8Array(N*N); for(let k=0;k<N*N;k++)hs[k]=Hh[k]>-1e8?Math.max(0,Math.min(255,((Hh[k]-mn[1])/(mx[1]-mn[1]))*255)):0; await sharp(Buffer.from(hs),{raw:{width:N,height:N,channels:1}}).png().toFile(`maps/${name}_h.png`);
