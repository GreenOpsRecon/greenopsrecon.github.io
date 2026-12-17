import * as THREE from '../vendor/three.module.min.js';
import {readGlb} from './glbread.js?v=49';
import {autoSkin} from './autorig.js?v=49';
// Nigromante glTF (assets/necromancer.glb): malla única con textura y SIN huesos → auto-rig (autorig.js) + SkinnedMesh.
// Interfaz idéntica a buildHumanoid: {root,mats,weapon,mW,rig}. Si la carga falla el juego usa el modelo procedural.
let DATA=null; export const glbReady=()=>!!DATA;
const H_MODEL=2.1; // altura del personaje en el juego (m)
// ---- plantilla de esqueleto (espacio del modelo escalado a 2.1 m, pies en y=0, mira a +z) ----
const B0=[['root','body',0,1,-.02],['spine','root',0,1.12,-.02],['chest','spine',0,1.32,-.02],['neck','chest',0,1.55,-.01],['head','neck',0,1.66,0],
 ['cB1','chest',0,1.42,-.17],['cB2','cB1',0,1.05,-.27],['cB3','cB2',0,.68,-.3],
 ['h1','head',0,1.85,-.14],['h2','h1',0,1.6,-.24],['h3','h2',0,1.42,-.31],['h4','h3',0,1.28,-.34],['hL','head',-.15,1.68,.05],['hR','head',.15,1.68,.05]];
const SIDE=s=>{ const L=s<0?'L':'R'; return [['arm'+L,'chest',s*.21,1.5,-.02],['fore'+L,'arm'+L,s*.31,1.19,-.02],['hand'+L,'fore'+L,s*.3,.96,-.01],
 ['leg'+L,'root',s*.1,.98,-.02],['shin'+L,'leg'+L,s*.12,.55,-.01],['foot'+L,'shin'+L,s*.13,.1,-.04],
 ['c'+L+'1','chest',s*.27,1.42,-.02],['c'+L+'2','c'+L+'1',s*.36,1.05,-.02],['c'+L+'3','c'+L+'2',s*.46,.68,-.02]]; };
const BONES=[...B0,...SIDE(-1),...SIDE(1),['wp','handR',.3,.9,.03]];
const CAPS=[['root',[0,1,-.02],[0,1.12,-.02],.17],['root',[0,.98,.07],[0,.6,.1],.1,'skirt'],['spine',[0,1.12,-.02],[0,1.32,-.02],.18],['chest',[0,1.32,-.02],[0,1.52,-.02],.19],
 ['neck',[0,1.52,-.01],[0,1.64,0],.075],['head',[0,1.64,0],[0,1.88,.01],.125],
 ...[-1,1].flatMap(s=>{ const L=s<0?'L':'R'; return [['arm'+L,[s*.21,1.5,-.02],[s*.31,1.19,-.02],.1],['fore'+L,[s*.31,1.19,-.02],[s*.3,.96,-.01],.09],['hand'+L,[s*.3,.96,-.01],[s*.29,.79,0],.075],
  ['leg'+L,[s*.1,.98,-.02],[s*.12,.55,-.01],.115],['shin'+L,[s*.12,.55,-.01],[s*.13,.12,-.04],.095],['foot'+L,[s*.13,.1,-.04],[s*.13,.05,.24],.11]]; })];
const SPEC={root:'root',caps:CAPS,cloak:{top:'chest',levels:[1.55,1.2,.85,.5],back:['cB1','cB2','cB3'],L:['cL1','cL2','cL3'],R:['cR1','cR2','cR3'],gap0:.04,gap1:.1,arm:/^(arm|fore|hand)/,yTop:1.62},
 skirt:{L:'legL',R:'legR'},hair:{head:'head',levels:[1.85,1.7,1.5,1.35,1.2],tail:['h1','h2','h3','h4'],L:'hL',R:'hR'}};
// ---- carga/parseo del GLB (sin Draco; admite KHR_mesh_quantization) ----
async function parse(buf){ const {acc,pr,T,S,image}=readGlb(buf);
  const P=acc(pr.attributes.POSITION), N=acc(pr.attributes.NORMAL), UV=acc(pr.attributes.TEXCOORD_0), I=acc(pr.indices), nv=P.length/3;
  let mn=1e9,mxy=-1e9; for(let v=0;v<nv;v++){ for(let c=0;c<3;c++)P[v*3+c]=P[v*3+c]*S[c]+T[c]; mn=Math.min(mn,P[v*3+1]); mxy=Math.max(mxy,P[v*3+1]); }
  const sc=H_MODEL/(mxy-mn); for(let v=0;v<nv;v++){ P[v*3]*=sc; P[v*3+1]=(P[v*3+1]-mn)*sc; P[v*3+2]*=sc; }
  const bmp=await image();
  // color por vértice (para detectar pelo): textura reducida a 512²
  const cv=document.createElement('canvas'); cv.width=cv.height=512; const cx=cv.getContext('2d',{willReadFrequently:true}); cx.drawImage(bmp,0,0,512,512); const px=cx.getImageData(0,0,512,512).data, rgb=new Float32Array(nv*3);
  for(let v=0;v<nv;v++){ const u=Math.min(511,Math.max(0,Math.floor(UV[v*2]*512))), w=Math.min(511,Math.max(0,Math.floor(UV[v*2+1]*512))), q=(w*512+u)*4; rgb[v*3]=px[q]/255; rgb[v*3+1]=px[q+1]/255; rgb[v*3+2]=px[q+2]/255; }
  const names=BONES.map(b=>b[0]), sk=autoSkin({pos:P,rgb,names,spec:SPEC});
  const g=new THREE.BufferGeometry(); g.setAttribute('position',new THREE.BufferAttribute(P,3)); g.setAttribute('normal',new THREE.BufferAttribute(N,3)); g.setAttribute('uv',new THREE.BufferAttribute(UV,2));
  g.setIndex(new THREE.BufferAttribute(Uint32Array.from(I),1)); g.setAttribute('skinIndex',new THREE.BufferAttribute(sk.ji,4)); g.setAttribute('skinWeight',new THREE.BufferAttribute(sk.w,4));
  const tex=new THREE.Texture(bmp); tex.flipY=false; tex.colorSpace=THREE.SRGBColorSpace; tex.anisotropy=8; tex.needsUpdate=true;
  DATA={geo:g,tex}; }
export async function loadNecro(){ try{ const r=await fetch(new URL('../assets/necromancer.glb?v=49',import.meta.url)); if(!r.ok)throw new Error(r.status); await parse(await r.arrayBuffer()); }catch(e){ console.warn('GLB nigromante no disponible; modelo procedural',e); DATA=null; } }
// ---- materiales «anime»: toon de 4 bandas suaves + luz de contorno (rim) ----
const gm4=new THREE.DataTexture(new Uint8Array([105,165,222,255]),4,1,THREE.RedFormat); gm4.minFilter=gm4.magFilter=THREE.NearestFilter; gm4.needsUpdate=true;
export function animeMat({cloak,...p},rim){ const m=new THREE.MeshToonMaterial({gradientMap:gm4,...p});
  m.onBeforeCompile=sh=>{ sh.uniforms.rimC={value:new THREE.Color(rim)};
    if(cloak){ sh.vertexShader=sh.vertexShader.replace('void main() {','attribute float cloakW; varying float vCW;\nvoid main() { vCW=cloakW;'); } sh.fragmentShader=(cloak?'varying float vCW;\n':'')+sh.fragmentShader; sh.fragmentShader=sh.fragmentShader.replace('void main() {','uniform vec3 rimC;\nvoid main() {').replace('#include <map_fragment>','#include <map_fragment>\n float tl=dot(diffuseColor.rgb,vec3(.299,.587,.114)); float hm=smoothstep(.42,.55,tl)*(1.-smoothstep(.1,.22,max(diffuseColor.r,max(diffuseColor.g,diffuseColor.b))-min(diffuseColor.r,min(diffuseColor.g,diffuseColor.b)))); diffuseColor.rgb=mix(diffuseColor.rgb,vec3(.8,.78,.9)*(.72+.38*tl),hm*.85); diffuseColor.rgb*=mix(.78,1.,smoothstep(.06,.25,tl)); float gr=smoothstep(.04,.14,diffuseColor.g-max(diffuseColor.r,diffuseColor.b*.8)); diffuseColor.rgb=mix(diffuseColor.rgb,diffuseColor.rgb*.3+vec3(.01,.02,.025),gr*smoothstep(.3,.8,vCW)); rimK=1.-hm*.6-(1.-smoothstep(.08,.3,tl))*.9;').replace('uniform vec3 rimC;','uniform vec3 rimC; float rimK=1.;').replace('#include <emissivemap_fragment>','#include <emissivemap_fragment>\n float rimF=pow(1.0-saturate(dot(normalize(vNormal),normalize(vViewPosition))),3.0); totalEmissiveRadiance+=rimC*smoothstep(.55,.95,rimF)*.1*rimK;'); };
  return m; }
// ---- guadaña procedural (el GLB no trae arma): mango oscuro con anillos dorados y hoja creciente verde ----
export function scythe(mats,accent){ const gr=new THREE.Group(), T=(c,e=0,ei=0)=>{ const m=new THREE.MeshToonMaterial({color:c,gradientMap:gm4,emissive:e,emissiveIntensity:ei}); mats.push(m); return m; };
  const dark=T(0x1a1d26), gold=T(0xb08d4a), glow=T(0xcffff0,accent,.9), edge=T(0xd6fff0,accent,.35);
  const add=(g,m,x=0,y=0,z=0)=>{ const o=new THREE.Mesh(g,m); o.position.set(x,y,z); o.castShadow=true; gr.add(o); return o; };
  add(new THREE.CylinderGeometry(.021,.024,2.1,8),dark,0,.5,0);
  for(const y of[-.35,.05,.45,1.45])add(new THREE.TorusGeometry(.03,.009,5,10).rotateX(Math.PI/2),gold,0,y,0);
  add(new THREE.ConeGeometry(.028,.12,6).rotateX(Math.PI),gold,0,-.6,0);
  add(new THREE.OctahedronGeometry(.055).scale(1,1.5,1),glow,0,1.5,0);
  const s=new THREE.Shape(); s.moveTo(0,1.46); s.bezierCurveTo(.5,1.62,.98,1.38,1.08,.82); s.bezierCurveTo(.78,1.2,.42,1.3,0,1.3); s.closePath();
  const bg=new THREE.ExtrudeGeometry(s,{depth:.035,bevelEnabled:true,bevelSize:.008,bevelThickness:.008,bevelSegments:1}); bg.rotateY(-Math.PI/2); bg.translate(-.0175,0,0); add(bg,edge);
  const e=new THREE.Shape(); e.moveTo(.02,1.33); e.bezierCurveTo(.45,1.34,.8,1.24,1.02,.86); e.bezierCurveTo(.76,1.16,.42,1.25,.02,1.28); e.closePath();
  const eg=new THREE.ExtrudeGeometry(e,{depth:.05,bevelEnabled:false}); eg.rotateY(-Math.PI/2); eg.translate(-.025,0,0); add(eg,glow);
  add(new THREE.BoxGeometry(.13,.1,.12),T(0x14161c),0,-.02,0); for(const z of[.045,.015,-.015,-.045])add(new THREE.CapsuleGeometry(.014,.1,2,5).rotateZ(Math.PI/2),T(0x1d2029),.04,-.02,z); add(new THREE.CylinderGeometry(.045,.04,.12,8),gold,0,.2,0);
  gr.scale.setScalar(.72); return {gr,glow}; }
// ---- armas del arsenal: modelos procedurales (eje +Y = dirección del arma; la mano está en el origen) ----
export const WSPEC={rifle:{k:'g',l:.55,t:.045,c:0x8a96a8,m:.12},shotgun:{k:'g',l:.5,t:.07,c:0x6a5a4a,m:.06},sniper:{k:'g',l:.85,t:.03,c:0x3a4252,m:.1,sc:1},lmg:{k:'g',l:.6,t:.06,c:0x4a5262,m:.18,drum:1},arc:{k:'g',l:.5,t:.05,c:0xb8c0d0,m:.1,coil:1},cryo:{k:'g',l:.55,t:.045,c:0x9ac8e0,m:.12},
 pistol:{k:'g',l:.22,t:.03,c:0x8a96a8,m:.06,h:1},smg:{k:'g',l:.3,t:.04,c:0x5a4a4a,m:.1,h:1},revolver:{k:'g',l:.3,t:.04,c:0x6a5a4a,m:.04,h:1},dual:{k:'g',l:.22,t:.03,c:0x5a4a6a,m:.06,h:1,two:1},sgp:{k:'g',l:.25,t:.055,c:0x7a4a3a,m:.04,h:1},
 sword:{k:'b',l:1.0,w:.06},spear:{k:'s',l:2.0},hammer:{k:'h',l:1.2},claws:{k:'c'}};
export function weaponModel(id,mats,accent){ const S=WSPEC[id]; if(!S)return null; const gr=new THREE.Group(), T=(c,e=0,ei=0)=>{ const m=new THREE.MeshToonMaterial({color:c,gradientMap:gm4,emissive:e,emissiveIntensity:ei}); mats.push(m); return m; };
  const dark=T(0x1a1d26), body=T(S.c), glow=T(0xcffff0,accent,.9), add=(g,m,x=0,y=0,z=0)=>{ const o=new THREE.Mesh(g,m); o.position.set(x,y,z); o.castShadow=true; gr.add(o); return o; };
  if(S.k==='g'){ const one=(x)=>{ add(new THREE.BoxGeometry(.07,.3*(S.h?.8:1),.1),body,x,.1,0); add(new THREE.CylinderGeometry(S.t*.6,S.t*.7,S.l,8),dark,x,.12+S.l/2,0); add(new THREE.CylinderGeometry(S.t*.35,S.t*.35,.02,8),glow,x,.13+S.l,0);
      add(new THREE.BoxGeometry(.05,S.m+.12,.07),dark,x,-.05-S.m/2,.03); if(!S.h)add(new THREE.BoxGeometry(.06,.26,.08),body,x,-.2,-.03);
      if(S.drum)add(new THREE.CylinderGeometry(.09,.09,.06,12).rotateZ(Math.PI/2),dark,x,.02,-.08); if(S.sc)add(new THREE.CylinderGeometry(.03,.03,.22,8),glow,x,.25,.06); if(S.coil)for(const y of[.3,.4,.5])add(new THREE.TorusGeometry(S.t*1.1,.012,5,10).rotateX(Math.PI/2),glow,x,y,0); };
    if(S.two){ one(-.07); one(.07); } else one(0); }
  else if(S.k==='b'){ add(new THREE.BoxGeometry(.05,.34,.05),dark,0,-.05,0); add(new THREE.BoxGeometry(.2,.04,.07),body,0,.13,0); add(new THREE.BoxGeometry(.045,S.l,.012),glow,0,.15+S.l/2,0); add(new THREE.ConeGeometry(.023,.12,4),glow,0,.2+S.l,0); }
  else if(S.k==='s'){ add(new THREE.CylinderGeometry(.02,.022,S.l,8),dark,0,.5,0); add(new THREE.ConeGeometry(.045,.4,4),glow,0,1.7,0); add(new THREE.TorusGeometry(.04,.01,5,10).rotateX(Math.PI/2),body,0,1.45,0); add(new THREE.ConeGeometry(.03,.1,6).rotateX(Math.PI),body,0,-.5,0); }
  else if(S.k==='h'){ add(new THREE.CylinderGeometry(.025,.03,S.l,8),dark,0,.3,0); add(new THREE.BoxGeometry(.5,.26,.26),body,0,.95,0); add(new THREE.BoxGeometry(.52,.05,.28),glow,0,.95,0); add(new THREE.BoxGeometry(.5,.04,.04),T(0xb08d4a),0,.8,.14); }
  else if(S.k==='c'){ add(new THREE.BoxGeometry(.12,.08,.1),dark,0,0,0); for(const x of[-.04,0,.04]){ const c=add(new THREE.ConeGeometry(.014,.42,4),glow,x,.26,0); c.rotation.x=.12; } }
  gr.visible=false; return gr; }
export function buildNecro({accent=0x3ff0d8}={}){
  const mats=[], root=new THREE.Group(), body=new THREE.Group(); root.add(body); root.scale.setScalar(1.05);
  const bones={}, W={}; for(const [n,p,x,y,z] of BONES){ const b=new THREE.Bone(); b.name=n; b.position.set(x,y,z); if(p==='body'){body.add(b);} else { const q=W[p]; b.position.set(x-q[0],y-q[1],z-q[2]); bones[p].add(b); } W[n]=[x,y,z]; bones[n]=b; }
  const mm=animeMat({map:DATA.tex,cloak:1},0xc4d6ff); mm.emissive.setHex(0x0c0e10); mats.push(mm);
  const mesh=new THREE.SkinnedMesh(DATA.geo,mm); mesh.castShadow=true; mesh.frustumCulled=false; body.add(mesh); root.updateMatrixWorld(true);
  mesh.bind(new THREE.Skeleton(BONES.map(b=>bones[b[0]]))); mesh.name='necro';
  const sc=scythe(mats,accent); bones.wp.add(sc.gr); const WM={}; for(const id in WSPEC){ WM[id]=weaponModel(id,mats,accent); bones.wp.add(WM[id]); } const q0=new THREE.Quaternion();
  const B=bones, rig={body,torso:B.spine,head:B.head,legL:B.legL,legR:B.legR,armL:B.armL,armR:B.armR,wp:B.wp,cape:null,core:null,dec:[],bones:B};
  rig.pose2=(a,dt)=>poseNecro(a,rig,B,q0,sc.glow,dt||0,sc.gr,WM);
  return {root,mats,weapon:'scythe',mW:null,glb:true,rig};
}
const ez=x=>x*x*(3-2*x), EU=new THREE.Euler(), QU=new THREE.Quaternion();
// Animaciones del Nigromante (capa sobre pose() genérico: piernas/brazos/torso): rodillas, codos, capa, pelo, guadaña y brillo.
function poseNecro(a,r,B,q0,gl,dt,scy,WM){
  a._it=(a._it||0)+dt;                                                          // reloj propio: la fase de pose() se congela en reposo
  const ph=a.phase, w=a.walk, run=Math.max(0,(w-.55)/.45), k=a.atk, sw=Math.sin(ph)*w*.9, cs=Math.cos(ph), idle=w<.08&&!k&&!a.stun;
  const kn=c=>(.1+Math.max(0,c)*(.6+.35*run))*w;
  let kL=kn(-cs), kR=kn(cs), eL=-(.22+.5*w+.3*run), eR=eL, wx=.12, wy=0, wz=0, glow=.9+Math.sin(ph*.4)*.08, env=0, st=0;
  r.head.rotation.x=0; r.armL.rotation.z=0; r.body.position.x=0;               // pose() no reinicia estos ejes: se fijan cada fotograma (si no, se acumulan)
  B.spine.rotation.y+=Math.sin(ph)*.12*w; B.head.rotation.y-=Math.sin(ph)*.1*w; r.body.rotation.x+=run*.08;
  eR-=.25; wz=-.1;
  if(k){ const p=Math.min(1,k.t/k.dur), h=k.hitAt, rec=p<h?0:ez(Math.max(0,(p-h-(1-h)*.45)/((1-h)*.55)));
    env=p<h?ez(p/h):1-rec; st=p<h?0:ez(Math.min(1,(p-h)/Math.max(.05,(1-h)*.45)))*(1-rec);
    if(k.kind==='cast'){            // conjurar: mano libre al frente, la guadaña apunta al objetivo
      r.armL.rotation.x=-1.65*env; r.armL.rotation.z=.18*env; eL=-.5*env; r.armR.rotation.x=-.55*env; wx=.12+.55*env; wy=.15*env; r.head.rotation.x=.08*env; r.body.position.y-=.05*env; glow=.9+1.6*env; }
    else if(k.kind==='slam'){       // siega: guadaña sobre la cabeza (preparación) y tajo descendente (golpe + recuperación)
      const u=p<h?ez(p/h):1, s=p<h?0:ez(Math.min(1,(p-h)/Math.max(.05,(1-h)*.45))), q=p<h?1:1-rec;
      r.armR.rotation.x=(p<h?-2.9*u:-2.9+3.3*s)*q; eR=-.7*(1-s)*u*q; r.armL.rotation.x=(-1.1*u+1.6*s)*q;
      B.spine.rotation.y=(-.55*u+1.25*s)*q; wx=(-.9*u+2.3*s)*q+.12*(1-q); kL=.2*u*q+.45*st; kR=.15*u*q;
      r.legL.rotation.x=-.55*st; r.legR.rotation.x=.45*st; r.body.position.y-=.1*st; glow=.9+2.2*(p<h?u*.6:q); }
    else { wx=.12+Math.max(0,-r.armR.rotation.x)*.25; }
  }
  if(a.charging){ r.armR.rotation.x=-2.4; eR=-.3; wx=-.5; glow=1.7+Math.sin(ph*6)*.5; }
  if(a.dodge){ r.legL.rotation.x=-1.1; r.legR.rotation.x=-.8; kL=1.7; kR=1.5; r.armL.rotation.x=-1.2; r.armR.rotation.x=-1.0; eL=-1.2; eR=-1.2; wx=.3; }
  if(a.hurtT>0){ r.head.rotation.x=-.4*Math.min(1,a.hurtT*3); r.armL.rotation.z=.5*a.hurtT; }
  B.shinL.rotation.x=kL; B.shinR.rotation.x=kR; B.foreL.rotation.x=eL; B.foreR.rotation.x=eR;
  B.footL.rotation.x=-(r.legL.rotation.x+kL)*.5; B.footR.rotation.x=-(r.legR.rotation.x+kR)*.5;
  if(idle){ r.body.position.x=Math.sin(ph*.3)*.008; r.head.rotation.x=Math.sin(a._it*1.1)*.03; r.head.rotation.y+=Math.sin(a._it*.6)*.08; }
  // tela y pelo (cadenas de huesos: el movimiento se acumula hacia el borde/punta)
  const f=w+(a.dodge?1:0)+(k?.3:0)+(idle?.35:0), T=ph*1.1+a._it*1.2;
  const flare=(a.dodge?.35:0)+w*.05+run*.02, back=['cB1','cB2','cB3'], bk=[.03,.05,.07];
  const lb=Math.max(0,r.legL.rotation.x,r.legR.rotation.x), lf=Math.max(0,-r.legL.rotation.x,-r.legR.rotation.x), lk=[.1,.18,.22];   // la capa se aparta de las piernas (pierna atrás → la espalda se abre; pierna adelante → los laterales se abren)
  back.forEach((n,i)=>{ B[n].rotation.x=bk[i]+flare*(1+i*.5)+lb*lk[i]+Math.sin(T*1.3+i*.9)*.025*(.4+f); B[n].rotation.z=Math.sin(T*.8+i)*.03*(.3+f); });
  for(const [s,L] of [[-1,'L'],[1,'R']]){ const swL=(L==='L'?sw:-sw); for(let i=1;i<=3;i++){ const b=B['c'+L+i]; b.rotation.z=s*(.015*i+.025*f*i+lf*.09*i+lb*.04*i)+Math.sin(T*1.2+i+(s>0?2:0))*.02*(.3+f); b.rotation.x=swL*.05*i+lf*.1*i+Math.sin(T*1.6+i*.8)*.02*(.3+f); } }
  const hb=['h1','h2','h3','h4'], hk=[.05,.09,.12,.14];
  hb.forEach((n,i)=>{ B[n].rotation.x=hk[i]+w*(.06+.05*i)+(k?.12:0)+(a.dodge?.25:0)+Math.sin(T*1.4+i*.7)*.03*(.4+f); B[n].rotation.z=Math.sin(T*.9+i*.6)*.025*(.3+f); });
  B.hL.rotation.set(Math.sin(T*1.3)*.05*(.4+f)+w*.06,0,-(.03+.07*f)); B.hR.rotation.set(Math.sin(T*1.3+1.7)*.05*(.4+f)+w*.06,0,.03+.07*f);
  const wid=a.wpn, spell=k&&(k.kind==='cast'||k.kind==='slam'), M=!spell&&WM&&WM[wid], gun=M&&WSPEC[wid].k==='g'&&!a.dodge&&!a.charging;
  scy.visible=!M; for(const id in WM)WM[id].visible=M===WM[id];
  if(gun){ const rc=k&&k.kind==='shoot'?Math.sin(Math.min(1,k.t/.12)*Math.PI)*.12:0; r.armR.rotation.x=-1.35-rc; eR=-.15; r.armL.rotation.x=-1.1; eL=-.7; wx=1.5; wy=0; wz=0; if(WSPEC[wid].two){ r.armL.rotation.x=-1.35; eL=-.15; } }
  EU.set(wx-r.armR.rotation.x-eR,wy,wz); QU.setFromEuler(EU); B.wp.quaternion.copy(QU).multiply(q0);   // wx = inclinación deseada de la guadaña respecto al mundo
  if(!(a.flash>0)&&!a.tint)gl.emissiveIntensity=glow;
}
