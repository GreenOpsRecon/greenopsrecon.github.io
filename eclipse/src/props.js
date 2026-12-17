// Cargador de props glTF CC0 (Poly Haven, optimizados con tools: varias primitivas, textura de color + normal, alfa por máscara). Devuelve [{geo,mat}] en metros.
import * as THREE from '../vendor/three.module.min.js';
import {toonRamp} from './textures/proceduralTextures.js?v=51';
const RD={5120:['getInt8',1,127],5121:['getUint8',1,255],5122:['getInt16',2,32767],5123:['getUint16',2,65535],5125:['getUint32',4,0],5126:['getFloat32',4,0]}, NC={SCALAR:1,VEC2:2,VEC3:3,VEC4:4};
const BASE=new URL('../assets/forest/',import.meta.url), cache=new Map();
export function loadProp(name,o={}){ if(cache.has(name))return cache.get(name); const p=(async()=>{ const buf=await (await fetch(new URL('props/'+name+'.glb?v=51',BASE))).arrayBuffer(), dv=new DataView(buf), jl=dv.getUint32(12,true), js=JSON.parse(new TextDecoder().decode(new Uint8Array(buf,20,jl))), bin=20+jl+8;
  const acc=i=>{ const a=js.accessors[i], bv=js.bufferViews[a.bufferView], [fn,es,nm]=RD[a.componentType], n=NC[a.type], off=bin+(bv.byteOffset||0)+(a.byteOffset||0), st=bv.byteStride||n*es, out=new Float32Array(a.count*n), k=a.normalized?1/nm:1;
    for(let v=0;v<a.count;v++)for(let c=0;c<n;c++){ let x=dv[fn](off+v*st+c*es,true)*k; if(a.normalized&&x<-1)x=-1; out[v*n+c]=x; } return out; };
  const tex=new Map(), img=async(i,srgb)=>{ const key=i+(srgb?'s':'l'); if(!tex.has(key)){ const im=js.images[js.textures[i].source], bv=js.bufferViews[im.bufferView], t=new THREE.Texture(await createImageBitmap(new Blob([new Uint8Array(buf,bin+(bv.byteOffset||0),bv.byteLength)],{type:im.mimeType}))); t.flipY=false; t.wrapS=t.wrapT=THREE.RepeatWrapping; t.anisotropy=4; t.colorSpace=srgb?THREE.SRGBColorSpace:THREE.NoColorSpace; t.needsUpdate=true; tex.set(key,t); } return tex.get(key); };
  const out=[], mats=new Map(), M4=new THREE.Matrix4();
  for(const nd of js.nodes){ if(nd.mesh===undefined)continue; M4.compose(new THREE.Vector3(...(nd.translation||[0,0,0])),new THREE.Quaternion(...(nd.rotation||[0,0,0,1])),new THREE.Vector3(...(nd.scale||[1,1,1])));
    for(const pr of js.meshes[nd.mesh].primitives){ const P=acc(pr.attributes.POSITION), Nn=acc(pr.attributes.NORMAL), UV=acc(pr.attributes.TEXCOORD_0), Ix=acc(pr.indices), v=new THREE.Vector3(), nm=new THREE.Matrix3().getNormalMatrix(M4);
      for(let k=0;k<P.length;k+=3){ v.set(P[k],P[k+1],P[k+2]).applyMatrix4(M4); P[k]=v.x; P[k+1]=v.y; P[k+2]=v.z; v.set(Nn[k],Nn[k+1],Nn[k+2]).applyMatrix3(nm).normalize(); Nn[k]=v.x; Nn[k+1]=v.y; Nn[k+2]=v.z; }
      const geo=new THREE.BufferGeometry(); geo.setAttribute('position',new THREE.BufferAttribute(P,3)); geo.setAttribute('normal',new THREE.BufferAttribute(Nn,3)); geo.setAttribute('uv',new THREE.BufferAttribute(UV,2)); geo.setIndex(new THREE.BufferAttribute(Uint32Array.from(Ix),1));
      let mat=mats.get(pr.material); if(!mat){ const jm=js.materials[pr.material], pb=jm.pbrMetallicRoughness||{}, mask=jm.alphaMode==='MASK';
        mat=new THREE.MeshToonMaterial({gradientMap:toonRamp([.34,.62,.86,1]),map:pb.baseColorTexture?await img(pb.baseColorTexture.index,true):null,normalMap:jm.normalTexture&&!mask?await img(jm.normalTexture.index,false):null,alphaTest:mask?(jm.alphaCutoff??.5):0,side:mask?THREE.DoubleSide:THREE.FrontSide});
        if(mask){ mat.onBeforeCompile=sh=>{ sh.fragmentShader=sh.fragmentShader.replace('#include <map_fragment>','#include <map_fragment>\n if(dot(diffuseColor.rgb,vec3(.3333))<.07) discard;'); }; mat.customProgramCacheKey=()=>'leafblk'; }
        if(o.tint)mat.color.set(o.tint); mats.set(pr.material,mat); } out.push({geo,mat}); } }
  return out; })(); cache.set(name,p); return p; }
