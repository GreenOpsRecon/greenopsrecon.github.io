// Fábrica de materiales anime (cel-shading de 4 tonos, rim light y especular escalonado) con caché: un material por tipo, compartido por todas las mallas.
import * as THREE from '../../vendor/three.module.min.js';
import {toonRamp, orokinTile, plankTex, pathTex, barkTex, groundTex} from '../textures/proceduralTextures.js?v=52';

const C={};
const rimU={rimC:{value:new THREE.Color(0xffe0b0)},rimK:{value:.5}};
// inyecta rim light (borde luminoso por fresnel, por pasos) y, opcional, brillo especular nítido (dorados / metal)
/* paintFrag: retoque «ilustrado» común (saturación, luz cálida, base elevada, bandas de color) */
const paintFrag='\n { float pl=dot(diffuseColor.rgb,vec3(.299,.587,.114)); diffuseColor.rgb=mix(vec3(pl),diffuseColor.rgb,1.18)*vec3(1.07,1.03,.93)+.035; diffuseColor.rgb=mix(diffuseColor.rgb,floor(diffuseColor.rgb*6.+.5)/6.,.28); }';
export function paint(m){ const prev=m.onBeforeCompile; m.onBeforeCompile=sh=>{ prev?.(sh); sh.fragmentShader=sh.fragmentShader.replace('#include <map_fragment>','#include <map_fragment>'+paintFrag); tintShadows(sh); }; m.customProgramCacheKey=()=>'paint'+(prev?'+':''); return m; }
function patch(m,{rim=.5,spec=0,paint:pt=true}={}){ const prev=m.onBeforeCompile; m.onBeforeCompile=sh=>{ prev?.(sh); sh.uniforms.rimC=rimU.rimC; sh.uniforms.rimK={value:rim}; sh.uniforms.specK={value:spec}; if(pt)sh.fragmentShader=sh.fragmentShader.replace('#include <map_fragment>','#include <map_fragment>'+paintFrag);
    sh.fragmentShader=sh.fragmentShader.replace('void main() {','uniform vec3 rimC; uniform float rimK; uniform float specK;\nvoid main() {').replace('#include <opaque_fragment>',`
 { vec3 V=normalize(vViewPosition); float fr=1.-clamp(dot(normal,V),0.,1.); outgoingLight+=rimC*step(.62,fr)*rimK*(.4+.6*smoothstep(.0,1.,dot(normal,vec3(0.,1.,0.))*.5+.5));
 #if NUM_DIR_LIGHTS>0
  if(specK>0.){ vec3 H=normalize(directionalLights[0].direction+V); outgoingLight+=vec3(1.,.93,.7)*step(.955,dot(normal,H))*specK; }
 #endif
 }
 #include <opaque_fragment>`); if(pt)tintShadows(sh); }; m.customProgramCacheKey=()=>'anime'+rim+'_'+spec+(pt?'p':''); return m; }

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
  path:()=>C.path||(C.path=sh(new THREE.MeshBasicMaterial({map:pathTex(),transparent:true,depthWrite:false,polygonOffset:true,polygonOffsetFactor:-2,polygonOffsetUnits:-2,side:THREE.DoubleSide}))),   // sendero luminoso
  dark:(c=0x3a3454)=>toon('dark'+c,{rim:.35,mat:{color:c}}),
  glow:(c,o={})=>C['glow'+c+(o.t?'t':'')]||(C['glow'+c+(o.t?'t':'')]=sh(new THREE.MeshBasicMaterial({color:c,...(o.t?{transparent:true,opacity:o.t,side:THREE.DoubleSide,depthWrite:false}:{})}))),
};

// degradado vertical por vértice (copas y cristales con transición limpia)
export function gradientGeo(geo,cA,cB){ geo.computeBoundingBox(); const bb=geo.boundingBox, p=geo.attributes.position, col=new Float32Array(p.count*3), a=new THREE.Color(cA), b=new THREE.Color(cB), t=new THREE.Color();
  for(let i=0;i<p.count;i++){ t.copy(a).lerp(b,(p.getY(i)-bb.min.y)/Math.max(1e-3,bb.max.y-bb.min.y)); col.set([t.r,t.g,t.b],i*3); } geo.setAttribute('color',new THREE.BufferAttribute(col,3)); return geo; }

// contorno por casco invertido (sutil): copia con cara trasera y vértices empujados por la normal (k m). Para InstancedMesh comparte instanceMatrix; geo opcional (cajas: usar una caja mayor, sus normales están partidas)
const hullM={};
const hull=(c,k)=>{ const id=c+'_'+k; if(hullM[id])return hullM[id]; const m=new THREE.MeshBasicMaterial({color:c,side:THREE.BackSide}); m.onBeforeCompile=sh=>{ sh.vertexShader=sh.vertexShader.replace('#include <begin_vertex>','vec3 transformed=position+normalize(normal)*'+k.toFixed(3)+';'); }; m.customProgramCacheKey=()=>'hull'+k; m.userData.shared=1; return hullM[id]=m; };
export function outline(mesh,k=.06,color=0x140c28,geo){ const g=geo||mesh.geometry, m=hull(color,geo?0:k), o=mesh.isInstancedMesh?new THREE.InstancedMesh(g,m,mesh.count):new THREE.Mesh(g,hull(color,0));
  if(mesh.isInstancedMesh){ o.instanceMatrix=mesh.instanceMatrix; o.frustumCulled=false; mesh.parent?.add(o); } else { o.scale.setScalar(1+k*1.3); o.castShadow=false; mesh.add(o); } return o; }

// terreno pintado de los mapas glTF: toon por pasos + nitidez (unsharp) + posterizado suave de la albedo (zonas planas tipo cel) + sombras frías
export function terrainMat(tex){ const m=new THREE.MeshToonMaterial({map:tex,gradientMap:toonRamp([.3,.58,.82,1])}), tz=1/(tex.image.width||2048);
  patch(m,{rim:.25}); const prev=m.onBeforeCompile;
  m.onBeforeCompile=sh=>{ prev(sh); sh.uniforms.tsz={value:tz};
    sh.fragmentShader=sh.fragmentShader.replace('void main() {','uniform float tsz;\nvoid main() {').replace('#include <map_fragment>',`
 vec4 sc=texture2D(map,vMapUv); vec2 e=vec2(tsz*1.5); vec3 bl=.25*(texture2D(map,vMapUv+vec2(e.x,0.)).rgb+texture2D(map,vMapUv-vec2(e.x,0.)).rgb+texture2D(map,vMapUv+vec2(0.,e.y)).rgb+texture2D(map,vMapUv-vec2(0.,e.y)).rgb);
 vec3 al=clamp(sc.rgb+(sc.rgb-bl)*1.4,0.,1.); vec3 pq=floor(al*12.+.5)/12.; al=mix(al,pq,.35); float lu=dot(al,vec3(.299,.587,.114)); al=mix(vec3(lu),al,1.1); al.b*=.97; al.g*=1.02; diffuseColor.rgb*=al;`); };
  m.customProgramCacheKey=()=>'terrain'; return m; }

// cinta luminosa que sigue el terreno de a a b (omite tramos no transitables); W = semiancho
export function pathRibbon(H,walk,a,b,W=1.1,step=2){ const n=Math.max(2,Math.ceil(Math.hypot(b.x-a.x,b.z-a.z)/step)), dx=b.x-a.x, dz=b.z-a.z, L=Math.hypot(dx,dz), nx=-dz/L*W, nz=dx/L*W, pos=[], uv=[], idx=[], ok=[];
  for(let i=0;i<=n;i++){ const t=i/n, x=a.x+dx*t, z=a.z+dz*t, w=Math.sin(t*Math.PI*3)*1.2*0, y=H(x,z)+.22; ok.push(!walk||walk(x,z)); pos.push(x-nx,H(x-nx,z-nz)+.22,z-nz,x+nx,H(x+nx,z+nz)+.22,z+nz); uv.push(0,t*L/4,1,t*L/4); }
  for(let i=0;i<n;i++) if(ok[i]&&ok[i+1]){ const k=i*2; idx.push(k,k+1,k+2,k+1,k+3,k+2); }
  const g=new THREE.BufferGeometry(); g.setAttribute('position',new THREE.Float32BufferAttribute(pos,3)); g.setAttribute('uv',new THREE.Float32BufferAttribute(uv,2)); g.setIndex(idx); const m=new THREE.Mesh(g,M.path()); m.renderOrder=2; m.frustumCulled=false; return m; }

// Terreno del Bosque de los Ancestros: mezcla de 6 capas PBR reales (Poly Haven CC0: hierba, suelo de bosque, barro, arena, musgo, roca) guiada por el mapa de control (R bosque, G barro, B arena) y la pendiente; roca triplanar; normal maps mezclados; sin repetición visible (2 escalas por capa).
export function forestTerrainMat(T){ const m=new THREE.MeshToonMaterial({gradientMap:toonRamp([.3,.58,.82,1])}); patch(m,{rim:.2,paint:false}); const prev=m.onBeforeCompile;
  m.onBeforeCompile=sh=>{ prev(sh); const u=sh.uniforms, d=T.d, n=T.n; Object.assign(u,{tG:{value:d.grass},tF:{value:d.forest},tM:{value:d.mud},tR:{value:d.rock},tS:{value:d.sand},tO:{value:d.moss},nG:{value:n.grass},nF:{value:n.forest},nR:{value:n.rock},nO:{value:n.moss},tCtl:{value:T.ctl},tExt:{value:T.ext}});
    sh.vertexShader=sh.vertexShader.replace('void main() {','varying vec3 vWP; varying vec3 vWN;\nvoid main() {').replace('#include <project_vertex>','#include <project_vertex>\n vWP=(modelMatrix*vec4(transformed,1.)).xyz; vWN=normalize(mat3(modelMatrix)*objectNormal);');
    sh.fragmentShader=sh.fragmentShader.replace('void main() {',`uniform sampler2D tG,tF,tM,tR,tS,tO,nG,nF,nR,nO,tCtl; uniform float tExt; varying vec3 vWP; varying vec3 vWN;
float h2v(vec2 p){ return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453); }
float vn2(vec2 p){ vec2 i=floor(p),f=fract(p); f=f*f*(3.-2.*f); return mix(mix(h2v(i),h2v(i+vec2(1,0)),f.x),mix(h2v(i+vec2(0,1)),h2v(i+vec2(1,1)),f.x),f.y); }
void main() {`).replace('#include <map_fragment>',`
 vec2 wq=vWP.xz; vec3 Nw=normalize(vWN); vec3 cc=texture2D(tCtl,wq/(2.*tExt)+.5).rgb; float sl=1.-Nw.y;
 vec3 tw=pow(abs(Nw),vec3(6.)); tw/=dot(tw,vec3(1.));
 vec3 cG=mix(texture2D(tG,wq*.21).rgb,texture2D(tG,wq*.047+.3).rgb,.45)*vec3(.82,1.12,.55);
 vec3 cF=mix(texture2D(tF,wq*.26).rgb,texture2D(tF,wq*.058+.6).rgb,.45)*vec3(.9,1.1,.52);
 vec3 cM=texture2D(tM,wq*.2).rgb, cS=texture2D(tS,wq*.15).rgb*1.12;
 float mn=texture2D(tG,wq*.017+.5).g, mossW=smoothstep(.5,.8,mn)*(1.-smoothstep(.28,.45,sl))*(.3+.7*cc.r);
 vec3 cO=texture2D(tO,wq*.3).rgb*vec3(.9,1.05,.8);
 vec3 cR=(texture2D(tR,vWP.zy*.11).rgb*tw.x+texture2D(tR,vWP.xz*.11).rgb*tw.y+texture2D(tR,vWP.xy*.11).rgb*tw.z)*1.2; cR=mix(vec3(dot(cR,vec3(.33))),cR,.45)*vec3(.9,.97,.98); float rockW=smoothstep(.2,.38,sl);
 vec3 col=mix(cG,cF,smoothstep(.15,.75,cc.r)); col=mix(col,cM,cc.g); col=mix(col,cS,smoothstep(.3,.7,cc.b)); col=mix(col,cO,mossW); col=mix(col,cR,rockW);
 float ph=dot(col,vec3(.299,.587,.114));   /* la foto solo aporta micro-variación; el color es pintado a mano */
 float nA=vn2(wq*.35), nB=vn2(wq*1.7), nS=vn2(wq*vec2(7.,1.6)+vn2(wq*.5)*3.);
 vec3 gA=mix(vec3(.2,.58,.12),vec3(.5,.82,.18),smoothstep(.25,.75,nA)); gA=mix(gA,vec3(.74,.9,.26),smoothstep(.62,.9,nB)*.35); gA*=.9+.2*nS;
 vec3 gF=mix(vec3(.1,.4,.14),vec3(.2,.55,.16),nA); vec3 sg=mix(gA,gF,smoothstep(.2,.8,cc.r));
 vec3 sm=mix(vec3(.74,.58,.34),vec3(.86,.72,.45),nA), ss=mix(vec3(.84,.76,.55),vec3(.92,.86,.68),nA);
 vec3 sr=mix(vec3(.4,.48,.62),vec3(.76,.8,.84),smoothstep(.3,.7,vn2(vWP.xz*.12+vWP.y*.25)+nB*.2));
 vec3 st=mix(sg,sm,cc.g); st=mix(st,ss,smoothstep(.3,.7,cc.b)); st=mix(st,mix(sg,vec3(.16,.5,.2),.5),mossW*.5); st=mix(st,sr,rockW);
 st*=.92+.16*ph; st=mix(st,floor(st*6.+.5)/6.,.3); diffuseColor.rgb*=st*.86;`).replace('#include <normal_fragment_maps>',`
 { vec2 dG=mix(texture2D(nG,wq*.21).xy,texture2D(nF,wq*.26).xy,smoothstep(.15,.75,cc.r))*2.-1.; dG=mix(dG,texture2D(nO,wq*.3).xy*2.-1.,mossW); vec3 gn=Nw+vec3(dG.x,0.,dG.y)*.3;
   vec2 tx=texture2D(nR,vWP.zy*.11).xy*2.-1., ty=texture2D(nR,vWP.xz*.11).xy*2.-1., tz=texture2D(nR,vWP.xy*.11).xy*2.-1.; vec3 rn=Nw+tw.x*vec3(0.,tx.y,tx.x)+tw.y*vec3(ty.x,0.,ty.y)+tw.z*vec3(tz.x,tz.y,0.);
   vec3 nW=normalize(mix(gn,rn,rockW)); normal=normalize((viewMatrix*vec4(nW,0.)).xyz); }`); };
  m.customProgramCacheKey=()=>'forestTerrain'; return m; }

/* Contorno de tinta para mallas con esqueleto: casco invertido que comparte el esqueleto, engrosado por la normal; el grosor crece un poco con la distancia (no se pierde de lejos ni empasta de cerca). w = grosor en unidades locales. */
const inkCache={};
export function skinOutline(o,w,color=0x1b1230){ const k=w.toFixed(5)+color; let m=inkCache[k];
  if(!m){ m=inkCache[k]=new THREE.MeshBasicMaterial({color,side:THREE.BackSide,fog:true}); m.userData.shared=true; m.customProgramCacheKey=()=>'ink'+k;
    m.onBeforeCompile=sh=>{ sh.uniforms.uW={value:w}; sh.vertexShader=sh.vertexShader.replace('void main() {','uniform float uW;\nvoid main() {').replace('#include <skinning_vertex>','#include <skinning_vertex>\n { float dd=length((modelViewMatrix*vec4(transformed,1.)).xyz); transformed+=normalize(objectNormal)*uW*clamp(dd*.07,.7,2.4); }'); }; }
  const l=o.isSkinnedMesh?new THREE.SkinnedMesh(o.geometry,m):new THREE.Mesh(o.geometry,m); l.position.copy(o.position); l.quaternion.copy(o.quaternion); l.scale.copy(o.scale); l.frustumCulled=false; l.userData.ink=1; if(o.isSkinnedMesh)l.bind(o.skeleton,o.bindMatrix); o.parent.add(l); return l; }

/* Sombras teñidas (violeta frío) en materiales toon: las zonas poco iluminadas respecto al albedo se enfrían en vez de ir a gris/negro. Se llama dentro de onBeforeCompile con el shader. */
export function tintShadows(sh){ sh.fragmentShader=sh.fragmentShader.replace('#include <opaque_fragment>','{ float sr=dot(outgoingLight,vec3(.333))/max(dot(diffuseColor.rgb,vec3(.333)),.03); float sk=1.-smoothstep(.35,.85,sr); outgoingLight=mix(outgoingLight,outgoingLight*vec3(.82,.76,1.18)+vec3(.012,.0,.04),sk*.75); }\n#include <opaque_fragment>'); }
