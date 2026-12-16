// Fábrica de materiales anime (cel-shading de 4 tonos, rim light y especular escalonado) con caché: un material por tipo, compartido por todas las mallas.
import * as THREE from '../../vendor/three.module.min.js';
import {toonRamp, orokinTile, plankTex, barkTex, groundTex} from '../textures/proceduralTextures.js?v=21';

const C={};
const rimU={rimC:{value:new THREE.Color(0x8fc4ff)},rimK:{value:.5}};
// inyecta rim light (borde luminoso por fresnel, por pasos) y, opcional, brillo especular nítido (dorados / metal)
function patch(m,{rim=.5,spec=0}={}){ const prev=m.onBeforeCompile; m.onBeforeCompile=sh=>{ prev?.(sh); sh.uniforms.rimC=rimU.rimC; sh.uniforms.rimK={value:rim}; sh.uniforms.specK={value:spec};
    sh.fragmentShader=sh.fragmentShader.replace('void main() {','uniform vec3 rimC; uniform float rimK; uniform float specK;\nvoid main() {').replace('#include <opaque_fragment>',`
 { vec3 V=normalize(vViewPosition); float fr=1.-clamp(dot(normal,V),0.,1.); outgoingLight+=rimC*step(.62,fr)*rimK*(.4+.6*smoothstep(.0,1.,dot(normal,vec3(0.,1.,0.))*.5+.5));
 #if NUM_DIR_LIGHTS>0
  if(specK>0.){ vec3 H=normalize(directionalLights[0].direction+V); outgoingLight+=vec3(1.,.93,.7)*step(.955,dot(normal,H))*specK; }
 #endif
 }
 #include <opaque_fragment>`); }; m.customProgramCacheKey=()=>'anime'+rim+'_'+spec; return m; }

// material toon genérico (cacheado por clave)
const sh=m=>(m.userData.shared=1,m);
export function toon(key,o={}){ return C[key]||(C[key]=sh(patch(new THREE.MeshToonMaterial({gradientMap:toonRamp(),...o.mat}),o))); }
export const M={
  stone:()=>toon('stone',{rim:.35,mat:{map:orokinTile(),color:0xffffff}}),                                           // arquitectura Orokin: losa nacarada
  gold:()=>toon('gold',{rim:.5,spec:.9,mat:{color:0xe0b040,emissive:0x3a2606}}),                                      // acentos dorados con especular nítido
  wood:()=>toon('wood',{rim:.2,mat:{map:plankTex()}}),
  rock:()=>toon('rock',{rim:.45,mat:{color:0x4a4466,map:groundTex()}}),                              // roca facetada oscura
  bark:()=>toon('bark',{rim:.5,mat:{map:barkTex(),color:0xffffff}}),
  leaf:()=>toon('leaf',{rim:.7,mat:{vertexColors:true,color:0xffffff,emissive:0x0a3040}}),                            // copas: degradado por vértice, brillo mínimo
  crystal:(c=0x5fe8ff)=>toon('crystal'+c,{rim:.9,mat:{color:c,emissive:c,emissiveIntensity:.85}}),                    // cristales / runas: emisión controlada
  dark:(c=0x3a3454)=>toon('dark'+c,{rim:.35,mat:{color:c}}),
  glow:(c,o={})=>C['glow'+c+(o.t?'t':'')]||(C['glow'+c+(o.t?'t':'')]=sh(new THREE.MeshBasicMaterial({color:c,...(o.t?{transparent:true,opacity:o.t,side:THREE.DoubleSide,depthWrite:false}:{})}))),
};

// degradado vertical por vértice (copas y cristales con transición limpia)
export function gradientGeo(geo,cA,cB){ geo.computeBoundingBox(); const bb=geo.boundingBox, p=geo.attributes.position, col=new Float32Array(p.count*3), a=new THREE.Color(cA), b=new THREE.Color(cB), t=new THREE.Color();
  for(let i=0;i<p.count;i++){ t.copy(a).lerp(b,(p.getY(i)-bb.min.y)/Math.max(1e-3,bb.max.y-bb.min.y)); col.set([t.r,t.g,t.b],i*3); } geo.setAttribute('color',new THREE.BufferAttribute(col,3)); return geo; }

// contorno por casco invertido (sutil): copia con cara trasera y vértices empujados por la normal (k m). Para InstancedMesh comparte instanceMatrix; geo opcional (cajas: usar una caja mayor, sus normales están partidas)
const hullM={};
const hull=(c,k)=>{ const id=c+'_'+k; if(hullM[id])return hullM[id]; const m=new THREE.MeshBasicMaterial({color:c,side:THREE.BackSide}); m.onBeforeCompile=sh=>{ sh.vertexShader=sh.vertexShader.replace('#include <begin_vertex>','vec3 transformed=position+normalize(normal)*'+k.toFixed(3)+';'); }; m.customProgramCacheKey=()=>'hull'+k; m.userData.shared=1; return hullM[id]=m; };
export function outline(mesh,k=.06,color=0x140c28,geo){ const g=geo||mesh.geometry, m=hull(color,geo?0:k), o=mesh.isInstancedMesh?new THREE.InstancedMesh(g,m,mesh.count):new THREE.Mesh(g,m);
  if(mesh.isInstancedMesh){ o.instanceMatrix=mesh.instanceMatrix; o.frustumCulled=false; mesh.parent?.add(o); } else { mesh.add(o); } return o; }

// terreno pintado de los mapas glTF: toon por pasos + nitidez (unsharp) + posterizado suave de la albedo (zonas planas tipo cel) + sombras frías
export function terrainMat(tex){ const m=new THREE.MeshToonMaterial({map:tex,gradientMap:toonRamp([.3,.58,.82,1])}), tz=1/(tex.image.width||2048);
  patch(m,{rim:.25}); const prev=m.onBeforeCompile;
  m.onBeforeCompile=sh=>{ prev(sh); sh.uniforms.tsz={value:tz};
    sh.fragmentShader=sh.fragmentShader.replace('void main() {','uniform float tsz;\nvoid main() {').replace('#include <map_fragment>',`
 vec4 sc=texture2D(map,vMapUv); vec2 e=vec2(tsz*1.5); vec3 bl=.25*(texture2D(map,vMapUv+vec2(e.x,0.)).rgb+texture2D(map,vMapUv-vec2(e.x,0.)).rgb+texture2D(map,vMapUv+vec2(0.,e.y)).rgb+texture2D(map,vMapUv-vec2(0.,e.y)).rgb);
 vec3 al=clamp(sc.rgb+(sc.rgb-bl)*1.4,0.,1.); vec3 pq=floor(al*12.+.5)/12.; al=mix(al,pq,.35); float lu=dot(al,vec3(.299,.587,.114)); al=mix(vec3(lu),al,1.1); diffuseColor.rgb*=al;`); };
  m.customProgramCacheKey=()=>'terrain'; return m; }
