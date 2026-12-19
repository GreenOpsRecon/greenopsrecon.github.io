// Cargador de props glTF CC0 (Poly Haven, optimizados con tools: varias primitivas, textura de color + normal, alfa por máscara). Devuelve [{geo,mat}] en metros.
import * as THREE from '../vendor/three.module.min.js';
import {toonRamp} from './textures/proceduralTextures.js?v=52';
const RD={5120:['getInt8',1,127],5121:['getUint8',1,255],5122:['getInt16',2,32767],5123:['getUint16',2,65535],5125:['getUint32',4,0],5126:['getFloat32',4,0]}, NC={SCALAR:1,VEC2:2,VEC3:3,VEC4:4};
const BASE=new URL('../assets/forest/',import.meta.url), cache=new Map();
/* plantas estilo anime (árboles, arbustos, hierba y helechos de los modelos del usuario): toon + color realzado + viento (uniform WIND.value = tiempo, fase por instancia; amplitud ∝ altura²) */
export const WIND={value:0};
const PLANT=/^(atree|gtree|wtree|bush|tuft\d|fern2)/;
function plantMat(map,name){ const tr=/tree/.test(name), amp=tr?.02:/bush/.test(name)?.03:.09, mat=new THREE.MeshToonMaterial({gradientMap:toonRamp([.5,.74,.9,1]),map,side:THREE.DoubleSide});
const wv=sh=>{ sh.uniforms.uW=WIND; sh.vertexShader=sh.vertexShader.replace('void main() {','uniform float uW;\nvoid main() {').replace('#include <begin_vertex>',`#include <begin_vertex>
 { float hh=clamp(position.y,0.,1.5); float ph=0.;
 #ifdef USE_INSTANCING
  ph=instanceMatrix[3].x*.37+instanceMatrix[3].z*.29;
 #endif
  float w=sin(uW*1.3+ph)+.45*sin(uW*2.7+ph*1.7+position.x*7.); transformed.x+=w*${amp.toFixed(3)}*hh*hh; transformed.z+=cos(uW*1.1+ph)*${(amp*.6).toFixed(3)}*hh*hh;
  transformed.y+=sin(uW*3.3+position.x*38.+position.z*31.+ph)*${(amp*.12).toFixed(4)}*hh; }`); };
  mat.onBeforeCompile=sh=>{ wv(sh);
    sh.fragmentShader=sh.fragmentShader.replace('#include <map_fragment>',`#include <map_fragment>
 { vec3 c=diffuseColor.rgb; float l=dot(c,vec3(.299,.587,.114)); c=mix(vec3(l),c,1.22); c=mix(c,floor(c*5.+.5)/5.,.3); diffuseColor.rgb=c*vec3(1.05,1.03,.95); }`); };
  mat.customProgramCacheKey=()=>'plant'+(tr?'T':'S')+amp;
  /* la sombra proyectada usa la misma deformación de viento */
  const dp=new THREE.MeshDepthMaterial({depthPacking:THREE.RGBADepthPacking}); dp.onBeforeCompile=wv; dp.customProgramCacheKey=()=>'plantD'+amp; mat.userData.depth=dp; return mat; }
export function loadProp(name,o={}){ if(cache.has(name))return cache.get(name); const p=(async()=>{ const buf=await (await fetch(new URL('props/'+name+'.glb?v=52',BASE))).arrayBuffer(), dv=new DataView(buf), jl=dv.getUint32(12,true), js=JSON.parse(new TextDecoder().decode(new Uint8Array(buf,20,jl))), bin=20+jl+8;
  const acc=i=>{ const a=js.accessors[i], bv=js.bufferViews[a.bufferView], [fn,es,nm]=RD[a.componentType], n=NC[a.type], off=bin+(bv.byteOffset||0)+(a.byteOffset||0), st=bv.byteStride||n*es, out=new Float32Array(a.count*n), k=a.normalized?1/nm:1;
    for(let v=0;v<a.count;v++)for(let c=0;c<n;c++){ let x=dv[fn](off+v*st+c*es,true)*k; if(a.normalized&&x<-1)x=-1; out[v*n+c]=x; } return out; };
  const tex=new Map(), img=async(i,srgb)=>{ const key=i+(srgb?'s':'l'); if(!tex.has(key)){ const im=js.images[js.textures[i].source], bv=js.bufferViews[im.bufferView], t=new THREE.Texture(await createImageBitmap(new Blob([new Uint8Array(buf,bin+(bv.byteOffset||0),bv.byteLength)],{type:im.mimeType}))); t.flipY=false; t.wrapS=t.wrapT=THREE.RepeatWrapping; t.anisotropy=4; t.colorSpace=srgb?THREE.SRGBColorSpace:THREE.NoColorSpace; t.needsUpdate=true; tex.set(key,t); } return tex.get(key); };
  const out=[], mats=new Map(), M4=new THREE.Matrix4();
  for(const nd of js.nodes){ if(nd.mesh===undefined)continue; M4.compose(new THREE.Vector3(...(nd.translation||[0,0,0])),new THREE.Quaternion(...(nd.rotation||[0,0,0,1])),new THREE.Vector3(...(nd.scale||[1,1,1])));
    for(const pr of js.meshes[nd.mesh].primitives){ const P=acc(pr.attributes.POSITION), Nn=acc(pr.attributes.NORMAL), UV=acc(pr.attributes.TEXCOORD_0), Ix=acc(pr.indices), v=new THREE.Vector3(), nm=new THREE.Matrix3().getNormalMatrix(M4);
      for(let k=0;k<P.length;k+=3){ v.set(P[k],P[k+1],P[k+2]).applyMatrix4(M4); P[k]=v.x; P[k+1]=v.y; P[k+2]=v.z; v.set(Nn[k],Nn[k+1],Nn[k+2]).applyMatrix3(nm).normalize(); Nn[k]=v.x; Nn[k+1]=v.y; Nn[k+2]=v.z; }
      const geo=new THREE.BufferGeometry(); geo.setAttribute('position',new THREE.BufferAttribute(P,3)); geo.setAttribute('normal',new THREE.BufferAttribute(Nn,3)); geo.setAttribute('uv',new THREE.BufferAttribute(UV,2)); geo.setIndex(new THREE.BufferAttribute(Uint32Array.from(Ix),1));
      let mat=mats.get(pr.material); if(!mat){ const jm=js.materials[pr.material], pb=jm.pbrMetallicRoughness||{}, mask=jm.alphaMode==='MASK';
        if(PLANT.test(name)){ mat=plantMat(pb.baseColorTexture?await img(pb.baseColorTexture.index,true):null,name); mats.set(pr.material,mat); out.push({geo,mat}); continue; }
        mat=new THREE.MeshToonMaterial({gradientMap:toonRamp([.34,.62,.86,1]),map:pb.baseColorTexture?await img(pb.baseColorTexture.index,true):null,normalMap:jm.normalTexture&&!mask?await img(jm.normalTexture.index,false):null,alphaTest:mask?(jm.alphaCutoff??.5):0,side:mask?THREE.DoubleSide:THREE.FrontSide});
        if(mask){ mat.onBeforeCompile=sh=>{ /* follaje anime: rampa de 3 colores por luminancia de la textura (verde profundo → verde vivo → amarillo luz), más claro hacia la copa y con variación por árbol; bandas duras */
          sh.vertexShader=sh.vertexShader.replace('void main() {','varying float vLY; varying float vLH;\nvoid main() {').replace('#include <begin_vertex>','#include <begin_vertex>\n vLY=position.y;\n#ifdef USE_INSTANCING\n vLH=fract(sin(dot(instanceMatrix[3].xz,vec2(12.9898,78.233)))*43758.5453);\n#else\n vLH=.5;\n#endif');
          sh.fragmentShader=sh.fragmentShader.replace('void main() {','varying float vLY; varying float vLH;\nvoid main() {').replace('#include <map_fragment>',`#include <map_fragment>
 if(dot(diffuseColor.rgb,vec3(.3333))<.07) discard;
 { float lm=clamp(dot(diffuseColor.rgb,vec3(.299,.587,.114))*2.1,0.,1.); float top=smoothstep(.0,.55,vLY*.07+lm*.35); float q=floor((lm*.55+top*.3)*3.+.5)/3.;
   vec3 c0=mix(vec3(.05,.2,.16),vec3(.08,.24,.1),vLH), c1=mix(vec3(.12,.42,.17),vec3(.22,.5,.14),vLH), c2=mix(vec3(.46,.74,.26),vec3(.7,.82,.3),vLH);
   vec3 lc=q<.5?mix(c0,c1,q*2.):mix(c1,c2,(q-.5)*2.); diffuseColor.rgb=lc; }`); }; mat.customProgramCacheKey=()=>'leafanime'; }
        if(!mask&&/^rock/.test(name)){ mat.onBeforeCompile=sh=>{ sh.fragmentShader=sh.fragmentShader.replace('#include <normal_fragment_begin>','#include <normal_fragment_begin>\n normal=normalize(cross(dFdx(vViewPosition),dFdy(vViewPosition)));').replace('#include <map_fragment>','#include <map_fragment>\n { float l=dot(diffuseColor.rgb,vec3(.3333)); vec3 r=mix(vec3(.4,.47,.62),vec3(.8,.84,.9),smoothstep(.1,.55,l)); diffuseColor.rgb=floor(r*4.+.5)/4.; }'); }; mat.customProgramCacheKey=()=>'rockanime'; }   /* rocas facetadas azul-grisáceas pálidas (flatShading) */
        else if(!mask){ mat.onBeforeCompile=sh=>{ sh.fragmentShader=sh.fragmentShader.replace('#include <map_fragment>','#include <map_fragment>\n diffuseColor.rgb=mix(diffuseColor.rgb,floor(diffuseColor.rgb*6.+.5)/6.,.5)*vec3(1.08,.97,.88);'); }; mat.customProgramCacheKey=()=>'barkanime'; }   /* corteza/roca: bandas de color y tono cálido */
        if(o.tint)mat.color.set(o.tint); mats.set(pr.material,mat); } out.push({geo,mat}); } }
  return out; })(); cache.set(name,p); return p; }
