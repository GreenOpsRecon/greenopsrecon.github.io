// Lector mínimo de GLB (sin Draco; admite KHR_mesh_quantization e interleaved): usado por el personaje (glbmodel.js) y los mapas (zones.js).
const RD={5120:['getInt8',1,127],5121:['getUint8',1,255],5122:['getInt16',2,32767],5123:['getUint16',2,65535],5125:['getUint32',4,0],5126:['getFloat32',4,0]}, NC={SCALAR:1,VEC2:2,VEC3:3,VEC4:4};
export function readGlb(buf){ const dv=new DataView(buf), jl=dv.getUint32(12,true), js=JSON.parse(new TextDecoder().decode(new Uint8Array(buf,20,jl))), bin=20+jl+8;
  const acc=i=>{ const a=js.accessors[i], bv=js.bufferViews[a.bufferView], [fn,es,nm]=RD[a.componentType], n=NC[a.type], o=bin+(bv.byteOffset||0)+(a.byteOffset||0), st=bv.byteStride||n*es, out=new Float32Array(a.count*n), k=a.normalized?1/nm:1;
    for(let v=0;v<a.count;v++)for(let c=0;c<n;c++){ let x=dv[fn](o+v*st+c*es,true)*k; if(a.normalized&&x<-1)x=-1; out[v*n+c]=x; } return out; };
  const pr=js.meshes?.[0].primitives[0], nd=js.nodes[0];
  return {js,bin,acc,pr,T:nd.translation||[0,0,0],S:nd.scale||[1,1,1],image:()=>{ const im=js.images[0], bv=js.bufferViews[im.bufferView]; return createImageBitmap(new Blob([new Uint8Array(buf,bin+(bv.byteOffset||0),bv.byteLength)],{type:im.mimeType})); }}; }
