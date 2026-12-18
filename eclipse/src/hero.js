import * as THREE from '../vendor/three.module.min.js';
import {readGlb} from './glbread.js?v=51';
import {animeMat} from './glbmodel.js?v=51';
import {skinOutline} from './materials/animeMaterials.js?v=51';
import {loadWeapons, buildWeapons, WP, Trail, TR} from './weapons3d.js?v=51';
// PROTAGONISTA «Eclipse» (assets/hero/FINAL_EXPORT/PROJECT_ECLIPSE_FINAL.glb, generado por tools/rig): esqueleto real de 57 huesos + 34 animaciones.
// Interfaz idéntica a buildNecro: {root,mats,rig,glb:true}; rig.pose2 elige el clip según el estado (anim) y mezcla con AnimationMixer.
let D=null; export const heroReady=()=>!!D;
const H=2.1;
export async function loadHero(){ try{ await loadWeapons(); const r=await fetch(new URL('../assets/hero/FINAL_EXPORT/PROJECT_ECLIPSE_FINAL.glb?v=51',import.meta.url)); if(!r.ok)throw new Error(r.status); await parse(await r.arrayBuffer()); await loadExtra(); }catch(e){ console.warn('GLB héroe no disponible',e); D=null; } }
function readClips(js,acc){ const clips={}; for(const an of js.animations||[]){ const tr=[];
    for(const ch of an.channels){ const s=an.samplers[ch.sampler], n=js.nodes[ch.target.node], t=acc(s.input), v=acc(s.output), p=ch.target.path;
      if(p==='rotation')tr.push(new THREE.QuaternionKeyframeTrack(n.name+'.quaternion',t,v));
      else if(p==='translation'){ if(n.name==='root'){ const r0=n.translation||[0,0,0]; for(let i=0;i<v.length;i+=3){ v[i]=r0[0]; v[i+2]=r0[2]; } } tr.push(new THREE.VectorKeyframeTrack(n.name+'.position',t,v)); } }
    clips[an.name]=new THREE.AnimationClip(an.name,-1,tr); } return clips; }
/* clips extra CC0 (Quaternius, retargeteados con tools/enemies/retarget_to_hero.py); si faltan, el héroe usa sus clips propios */
async function loadExtra(){ try{ for(const f of ['q_sword_slash','q_stab','anim_combat']){ const r=await fetch(new URL('../assets/hero/'+f+'.glb?v=64',import.meta.url)); if(r.ok){ const R=readGlb(await r.arrayBuffer()); Object.assign(D.clips,readClips(R.js,R.acc)); } } }catch(e){ console.warn('clips extra no disponibles',e); } }
async function parse(buf){ const R=readGlb(buf), {js,acc}=R, pr=js.meshes[0].primitives[0], A=pr.attributes;
  const g=new THREE.BufferGeometry(); g.setAttribute('position',new THREE.BufferAttribute(acc(A.POSITION),3)); g.setAttribute('normal',new THREE.BufferAttribute(acc(A.NORMAL),3)); if(A.TEXCOORD_0!=null)g.setAttribute('uv',new THREE.BufferAttribute(acc(A.TEXCOORD_0),2));
  g.setIndex(new THREE.BufferAttribute(Uint32Array.from(acc(pr.indices)),1)); g.setAttribute('skinIndex',new THREE.BufferAttribute(Uint16Array.from(acc(A.JOINTS_0)),4)); g.setAttribute('skinWeight',new THREE.BufferAttribute(acc(A.WEIGHTS_0),4));
  g.setAttribute('cloakW',new THREE.BufferAttribute(new Float32Array(g.attributes.position.count),1)); let mn=1e9,mx=-1e9; const P=g.attributes.position.array; for(let i=1;i<P.length;i+=3){ mn=Math.min(mn,P[i]); mx=Math.max(mx,P[i]); }
  const sk=js.skins[0], ibm=acc(sk.inverseBindMatrices); let tex=null;
  if(js.images?.length){ try{ const bmp=await R.image(); tex=new THREE.Texture(bmp); tex.flipY=false; tex.colorSpace=THREE.SRGBColorSpace; tex.anisotropy=8; tex.needsUpdate=true; }catch(e){} }
  /* las manos tocan la falda en la malla original: los triángulos que unen vértices de brazo con vértices de cuerpo por debajo del pecho se estiran al mover el brazo (varas entre la mano y la cadera) → se eliminan */
  { const nm=sk.joints.map(j=>js.nodes[j].name||''), isA=nm.map(n=>/^(hand|index|middle|ring|pinky|thumb|forearm|upperarm)/.test(n)), SI=g.attributes.skinIndex.array, SW=g.attributes.skinWeight.array, PP=g.attributes.position.array, dom=i=>{ let b=0,w=-1; for(let k=0;k<4;k++)if(SW[i*4+k]>w){ w=SW[i*4+k]; b=SI[i*4+k]; } return b; }, ix=g.index.array, keep=[];
    for(let f=0;f<ix.length;f+=3){ const a=ix[f],b=ix[f+1],c=ix[f+2], na=isA[dom(a)], nb=isA[dom(b)], nc=isA[dom(c)], mixed=!(na===nb&&nb===nc), y=(PP[a*3+1]+PP[b*3+1]+PP[c*3+1])/3; if(mixed&&y<.2)continue; keep.push(a,b,c); }
    g.setIndex(new THREE.BufferAttribute(Uint32Array.from(keep),1)); }
  // clips (se quita el desplazamiento X/Z de la raíz: el movimiento lo lleva el jugador)
  const clips=readClips(js,acc);
  paint(g,sk.joints,sk.joints.map(j=>js.nodes[j].name));
  /* el albedo original es un atlas ruidoso: se hornea a color por vértice (promedio de zona, saturado y en bandas) = look plano estilo anime con los colores originales */
  if(0&&js.images?.length&&g.attributes.uv){ try{ const bmp=await R.image(); let w=bmp.width,h=bmp.height,cv=document.createElement('canvas'); cv.width=w;cv.height=h; cv.getContext('2d').drawImage(bmp,0,0); while(w>128){ const c2=document.createElement('canvas'); w>>=1;h>>=1; c2.width=w;c2.height=h; const x2=c2.getContext('2d'); x2.imageSmoothingQuality='high'; x2.drawImage(cv,0,0,w,h); cv=c2; }
    const px=cv.getContext('2d').getImageData(0,0,w,h).data, UV=g.attributes.uv.array, C=g.attributes.color.array, cc=new THREE.Color(), PAL=[[.93,.45,.12],[.97,.94,.88],[.17,.2,.3],[.93,.72,.55]];
    const nv=UV.length/2, F=g.index.array, S=new Float32Array(nv*3); for(let i=0;i<nv;i++){ const x=Math.min(w-1,Math.max(0,UV[i*2]*w|0)), y=Math.min(h-1,Math.max(0,UV[i*2+1]*h|0)), k=(y*w+x)*4; S[i*3]=px[k]/255; S[i*3+1]=px[k+1]/255; S[i*3+2]=px[k+2]/255; }
    for(let it=0;it<28;it++){ const A=new Float32Array(nv*3), Cn=new Float32Array(nv); for(let f=0;f<F.length;f+=3) for(let e=0;e<3;e++){ const p=F[f+e], q=F[f+(e+1)%3]; for(let c=0;c<3;c++){ A[p*3+c]+=S[q*3+c]; A[q*3+c]+=S[p*3+c]; } Cn[p]++; Cn[q]++; } for(let i=0;i<nv;i++) if(Cn[i]) for(let c=0;c<3;c++) S[i*3+c]=.4*S[i*3+c]+.6*A[i*3+c]/Cn[i]; }
    const kp=g.userData.keep, JI=g.attributes.skinIndex.array, JW=g.attributes.skinWeight.array, pi=new Uint8Array(nv), db=new Uint16Array(nv), cnt=new Map();
    for(let i=0;i<nv;i++){ if(kp[i])continue; const k=i*3; let bd=9,bi=0; PAL.forEach((p,n)=>{ if(n===3&&P[i*3+1]<mn+(mx-mn)*.87)return; const d=(p[0]-S[k])**2+(p[1]-S[k+1])**2+(p[2]-S[k+2])**2; if(d<bd){bd=d;bi=n;} }); pi[i]=bi; let b=0,bw=-1; for(let q=0;q<4;q++)if(JW[i*4+q]>bw){ bw=JW[i*4+q]; b=JI[i*4+q]; } db[i]=b; let a=cnt.get(b); if(!a){ a=[0,0,0,0,0]; cnt.set(b,a); } a[bi]++; a[4]++; }
    /* bloques de color limpios: si un hueso es ≥58 % de un color, todo el hueso toma ese color */
    for(let i=0;i<nv;i++){ if(kp[i])continue; const a=cnt.get(db[i]); let bi=pi[i]; if(bi!==3)for(let n=0;n<3;n++)if(a[n]>=a[4]*.58)bi=n; const p=PAL[bi]; cc.setRGB(p[0],p[1],p[2],THREE.SRGBColorSpace); C[i*3]=cc.r; C[i*3+1]=cc.g; C[i*3+2]=cc.b; }
    g.attributes.color.needsUpdate=true; }catch(e){ console.warn('albedo no horneado',e); } }
  D={js,geo:g,ibm,joints:sk.joints,tex,sc:H/(mx-mn),y0:-mn,clips}; }
const ez=x=>x*x*(3-2*x);
// TEXTURIZADO ANIME (sin imágenes): color por vértice por regiones del cuerpo (hueso dominante + posición en reposo) + atributo glowK (líneas emisivas). Paleta: azul marino, blanco-oro, turquesa.
const PAL={hair:0xe9f1ff,hairD:0x4a5fa8,hairT:0x58f2e0,skin:0xf4cfb0,blush:0xf08a8a,lip:0xc9605f,eye:0x20e8d4,eyeD:0x10143a,suit:0x1b2347,suitL:0x2d3a6e,white:0xeef0f6,gold:0xd9b45c,dark:0x161a2c,cyan:0x3ff0d8};
function paint(g,joints,names){ const P=g.attributes.position.array, N=g.attributes.normal.array, J=g.attributes.skinIndex.array, W=g.attributes.skinWeight.array, n=P.length/3, col=new Float32Array(n*3), glow=new Float32Array(n), keep=new Uint8Array(n), c=new THREE.Color(), c2=new THREE.Color(), cg=new THREE.Color(PAL.gold);
  const set=(i,h,k=0)=>{ c.setHex(h); col[i*3]=c.r; col[i*3+1]=c.g; col[i*3+2]=c.b; glow[i]=k; }, mix=(i,h,t)=>{ c2.setHex(h); col[i*3]=col[i*3]+(c2.r-col[i*3])*t; col[i*3+1]+=(c2.g-col[i*3+1])*t; col[i*3+2]+=(c2.b-col[i*3+2])*t; };
  for(let i=0;i<n;i++){ let b=0,bw=-1; for(let k=0;k<4;k++)if(W[i*4+k]>bw){ bw=W[i*4+k]; b=J[i*4+k]; } const nm=names[b]||'', x=P[i*3], y=P[i*3+1], z=P[i*3+2], ax=Math.abs(x), L=nm.endsWith('_L');
    if(nm==='head'||(nm==='neck'&&y>.55)){ const face=(z>.07&&y<.83+.025*Math.sin(x*70)&&y>.6&&ax<.14)||(ax>=.13&&ax<.2&&y>.66&&y<.78&&z>-.04&&z<.1);
      if(!face){ const t=Math.min(1,Math.max(0,(y-.6)/.38)); set(i,PAL.hair); mix(i,PAL.hairD,(1-t)*.55+(z<0?.25:0)); if(z>-.05&&y>.86&&y<.97&&(Math.floor((x+1)*28)%3===0))mix(i,PAL.hairT,.7); }
      else { set(i,PAL.skin); if(y<.72&&ax<.07)mix(i,PAL.lip,.0); mix(i,PAL.blush,Math.max(0,1-Math.hypot((ax-.08)/.045,(y-.685)/.03))*.5); if(y>.78&&y<.8&&ax>.03&&ax<.1&&z>.1)mix(i,PAL.hairD,.8); if(Math.abs(y-.655)<.006&&ax<.02&&z>.15)mix(i,PAL.lip,.9);
        const ey=Math.hypot((ax-.06)/.036,(y-.742)/.027); if(ey<1&&z>.1)set(i,PAL.eyeD); if(ey<.68&&z>.1)set(i,PAL.eye,.8); if(ey<.28&&z>.1)set(i,PAL.white,.6); }
    } else if(nm==='neck'){ set(i,PAL.skin); if(y<.52)set(i,PAL.suit); if(y>.49&&y<.53)set(i,PAL.cyan,.9); }
    else if(/^(index|middle|ring|pinky|thumb)_|^hand_/.test(nm)){ set(i,PAL.dark); if(nm.startsWith('hand_')&&Math.abs(y+.1)<.02)mix(i,PAL.gold,.9); }
    else if(nm.startsWith('forearm_')){ set(i,PAL.white); mix(i,PAL.suitL,y>.0?.0:.0); if(y>.06&&y<.1)set(i,PAL.cyan,.9); if(y<-.04)set(i,PAL.gold); }
    else if(nm.startsWith('upperarm_')){ set(i,PAL.suit); if(y<.16)set(i,PAL.gold); }
    else if(nm.startsWith('clavicle_')||nm==='spine_03'||nm==='spine_02'||nm==='spine_01'){ set(i,PAL.suit); const front=N[i*3+2]>.3; if(nm==='spine_03'||nm.startsWith('clavicle_')){ if(front||y>.4)mix(i,PAL.white,.95); if(y>.3&&y<.33)set(i,PAL.cyan,.9); } else { mix(i,PAL.suitL,Math.max(0,(Math.sin(y*40)))*.35); }
      if(nm==='spine_01'&&front&&ax<.025)set(i,PAL.cyan,.8); }
    else if(nm==='pelvis'){ set(i,PAL.dark); if(y>-.02)set(i,PAL.gold); if(y>-.1&&y<-.05)set(i,PAL.gold); }
    else if(nm.startsWith('thigh_')){ set(i,PAL.dark); if(y<-.24&&y>-.29)set(i,PAL.gold); else if(y<-.29)set(i,PAL.suit); if(y<-.5)set(i,PAL.suitL); }
    else if(nm.startsWith('calf_')){ set(i,PAL.suit); if(y<-.62)set(i,PAL.white); if(y<-.62&&y>-.66)set(i,PAL.gold); if(y<-.78&&y>-.82)set(i,PAL.cyan,.9); if(y<-.62&&ax>0&&(N[i*3+2]>.5))mix(i,PAL.suitL,.4); }
    else if(nm.startsWith('foot_')||nm.startsWith('toes_')){ set(i,PAL.white); if(y<-.96)set(i,PAL.dark); if(nm.startsWith('toes_')&&y>-.97)set(i,PAL.suitL); }
    else set(i,PAL.suit);
    /* zonas de diseño (manos, botas, bandas doradas y líneas de brillo) que el horneado de textura respeta */
    if(/^(index|middle|ring|pinky|thumb)_|^(hand|foot|toes)_/.test(nm)||glow[i]>0||Math.abs(col[i*3]-cg.r)+Math.abs(col[i*3+1]-cg.g)+Math.abs(col[i*3+2]-cg.b)<.02)keep[i]=1;
  }
  g.userData.keep=keep; g.setAttribute('color',new THREE.BufferAttribute(col,3)); g.setAttribute('glowK',new THREE.BufferAttribute(glow,1)); }
export function buildHero({accent=0x3ff0d8,tint=0xffffff}={}){
  const {js}=D, nodes=js.nodes.map((n,i)=>{ const o=D.joints.includes(i)?new THREE.Bone():new THREE.Object3D(); o.name=n.name||('n'+i); if(n.translation)o.position.fromArray(n.translation); if(n.rotation)o.quaternion.fromArray(n.rotation); if(n.scale)o.scale.fromArray(n.scale); return o; });
  js.nodes.forEach((n,i)=>(n.children||[]).forEach(c=>nodes[i].add(nodes[c])));
  const mats=[], root=new THREE.Group(), body=new THREE.Group(), dummy=()=>new THREE.Object3D();
  const holder=new THREE.Group(); holder.scale.setScalar(D.sc*1.0); holder.position.y=D.y0*D.sc; body.add(holder);
  for(const r of js.scenes[0].nodes)holder.add(nodes[r]); root.add(body); holder.updateMatrixWorld(true);
  const mm=animeMat({cloak:1,vertexColors:!D.tex,color:tint,...(D.tex?{map:D.tex}:{})},0xc4d6ff); mm.emissive.setHex(0x0c0e10); mats.push(mm);
  { const ob=mm.onBeforeCompile; mm.onBeforeCompile=sh=>{ ob(sh); sh.vertexShader=sh.vertexShader.replace('void main() {','attribute float glowK; varying float vGK;\nvoid main() { vGK=glowK;'); sh.fragmentShader=sh.fragmentShader.replace('void main() {','varying float vGK;\nvoid main() {').replace('#include <map_fragment>','#include <map_fragment>\n #ifdef USE_MAP\n { vec3 c=diffuseColor.rgb; float l=dot(c,vec3(.299,.587,.114)); c=mix(vec3(l),c,1.7); diffuseColor.rgb=clamp(c*.95,0.,1.); }\n #endif').replace('#include <emissivemap_fragment>','#include <emissivemap_fragment>\n #ifdef USE_COLOR\n totalEmissiveRadiance+=vColor.rgb*vGK*1.4;\n#endif'); }; }
  const mi=js.nodes.findIndex(n=>n.mesh!=null), mesh=new THREE.SkinnedMesh(D.geo,mm); mesh.castShadow=true; mesh.frustumCulled=false; if(js.nodes[mi].translation)mesh.position.fromArray(js.nodes[mi].translation); holder.add(mesh); holder.updateMatrixWorld(true);
  const bones=D.joints.map(i=>nodes[i]), B={}; bones.forEach(b=>B[b.name]=b);
  mesh.bind(new THREE.Skeleton(bones,Array.from(D.ibm).reduce((a,v,i)=>{ (a[i>>4]??=new THREE.Matrix4()).elements[i&15]=v; return a; },[])),mesh.matrixWorld); skinOutline(mesh,.011/D.sc);
  // armas: el modelo procedural cuelga del socket de la mano derecha (+Y = dirección del arma)
  const mount=new THREE.Group(), mountL=new THREE.Group(); B.socket_hand_R.add(mount); B.socket_hand_L.add(mountL); const WM=buildWeapons(mats,accent); for(const id in WM){ mount.add(WM[id].r); if(WM[id].l)mountL.add(WM[id].l); }
  const mx=new THREE.AnimationMixer(holder), act={}; for(const k in D.clips){ const a=mx.clipAction(D.clips[k]); act[k]=a; }
  const rig={body:dummy(),torso:dummy(),head:dummy(),legL:dummy(),legR:dummy(),armL:dummy(),armR:dummy(),wp:mount,cape:null,core:null,dec:[],bones:B};
  const S={cur:null,land:0,air:false,n:0,atk:null,fight:0,mount,mountL,WM,root,B,trail:new Trail()}; rig.pose2=(a,dt)=>drive(a,dt||0,S,mx,act,rig);
  return {root,mats,weapon:'scythe',mW:null,glb:true,hero:true,rig,mx,act};
}
const ONCE={...Object.fromEntries(['melee','sword','spear'].flatMap(w=>[0,1,2,3,4,5].map(i=>['c_'+w+'_'+i,1]))),s_melee0:1,s_melee1:1,s_sword0:1,s_sword1:1,s_spear1:1,q_sword_slash:1,q_stab:1,jump_start:1,jump_land:1,double_jump:1,forward_roll:1,air_dodge:1,melee_attack_1:1,melee_attack_2:1,melee_attack_3:1,heavy_attack:1,hit_reaction:1,stagger:1,knockdown:1,defeat:1,landing_heavy:1,slide_to_stand:1,ranged_fire:1,get_up:1};
function play(S,act,name,{fade=.15,ts=1,t0=0,loop}={}){ const a=act[name]; if(!a)return; if(S.cur===name&&!S.force)return; S.force=false;
  const p=S.cur&&act[S.cur]; a.reset(); a.enabled=true; a.setEffectiveWeight(1); a.setEffectiveTimeScale(ts); a.time=t0;
  if(ONCE[name]&&loop!==true){ a.setLoop(THREE.LoopOnce,1); a.clampWhenFinished=true; } else { a.setLoop(THREE.LoopRepeat,Infinity); a.clampWhenFinished=false; }
  a.play(); if(p&&p!==a)p.crossFadeTo(a,fade,false); S.cur=name; }
function drive(a,dt,S,mx,act,rig){
  const k=a.atk, w=a.walk, air=!!a.air; let name='relaxed_idle', o={};
  if(k&&k!==S.atk){ S.atk=k; S.n=(S.n+1)%3; S.akind=k.kind; S.fight=4; S.aname=({slam:'heavy_attack',spin:'charged_attack',cast:'ranged_fire',shoot:'ranged_fire'})[k.kind]||(a.wpn==='sword'&&k.kind==='swing'&&k.side>0&&act.q_sword_slash?'q_sword_slash':a.wpn==='spear'&&k.kind==='stab'&&act.q_stab?'q_stab':['melee_attack_1','melee_attack_2','melee_attack_3'][S.n]); S.adur=act[S.aname]?.getClip().duration||.5; S.force=true; }
  if(!k)S.atk=null; S.fight=Math.max(0,S.fight-dt);
  if(a.dead)name='defeat';
  else if(a.dodge)name='forward_roll';
  else if(a.stun)name='stagger';
  else if(a.hurtT>0&&!k)name='hit_reaction';
  else if(a.slide)name='slide';
  else if(a.slam)name='landing_heavy',o={t0:.2};
  else if(k&&k.clip&&act[k.clip])name=k.clip,o={fade:.07};   /* clip propio del arma (tools/anim): se recorre con el progreso del golpe */
  else if(k&&!((k.kind==='shoot'||k.kind==='cast')&&w>.08)){ name=S.aname; o={ts:Math.max(.5,S.adur/Math.max(.12,k.dur)),fade:.08}; }
  else if(a.charging)name='charged_attack',o={ts:.35,loop:true};
  else if(air){ name=a.vy>1?(a.dj?'double_jump':'jump_start'):'jump_loop'; S.air=true; }
  else if(S.air){ S.air=false; S.land=.25; name='jump_land'; S.force=true; }
  else if(S.land>0){ S.land-=dt; name='jump_land'; }
  else if(a.reload>0&&w<.1)name='reload',o={loop:true,ts:Math.max(.5,act.reload.getClip().duration/Math.max(.3,a.reloadDur||1.5))};
  else if(w>.08){ name=w>.72?'sprint':'walk_forward'; o={ts:.6+w*.8,fade:.2}; }
  else if(a.aim>0)name='ranged_aim';
  else name=S.fight>0?'combat_idle':'relaxed_idle';
  if(name!==S.cur||S.force)play(S,act,name,o); else if(S.cur==='walk_forward'||S.cur==='sprint')act[S.cur].setEffectiveTimeScale(o.ts);
  if(k&&k.clip&&S.cur===k.clip){ const ac=act[k.clip]; ac.setEffectiveTimeScale(0); ac.time=Math.min(.999,k.t/k.dur)*ac.getClip().duration; }
  mx.update(dt);
  { const wp=WP[k?.skw||a.wpn]; if(k&&wp&&!wp.gun&&!(k.clip&&act[k.clip])&&STK[k.kind]&&!a.stun&&!a.dodge&&!a.dead)strike(S,k,dt); else strikeOut(S,dt); S.kick=a.kick||0; }
  // armas GLB: melé sostenida por la mano derecha; pistolas gemelas (una por mano) con apuntado propio (brazos hacia delante aunque camines)
  const wid=a.wpn, nova=k&&k.kind==='sk_nova', spell=k&&(k.kind==='cast'||k.kind==='slam'), cw=S.WM[wid]||S.WM.dual, isG=!!cw?.gun; if(!cw)return; for(const id in S.WM){ const v=S.WM[id]===cw&&!(isG&&spell); S.WM[id].r.visible=v; if(S.WM[id].l)S.WM[id].l.visible=v; }
  const P=WP[wid], aimOn=isG&&(a.aim>0||nova)&&!a.dodge&&!a.slide&&!a.slam&&!a.dead&&!a.stun&&!air; const rdy=isG&&!a.dodge&&!a.slide&&!a.slam&&!a.dead&&!a.stun&&!air; S.ga=(S.ga||0)+((aimOn?1:rdy?.55:0)-(S.ga||0))*Math.min(1,dt*14);
  if(S.ga>.01){ aimArms(S,S.ga); S.root.updateWorldMatrix(true,true); } if(nova&&isG){ novaPose(S,k); S.root.updateWorldMatrix(true,true); }
  const hq=(h)=>new THREE.Quaternion().setFromEuler(new THREE.Euler(...h.r));
  const place=(mt,sock,h,hp,aq)=>{ mt.position.set(...hp); if(S.ga>.01){ const pw=sock.getWorldQuaternion(new THREE.Quaternion()); mt.quaternion.copy(hq(h)).slerp(pw.invert().multiply(aq),Math.min(1,S.ga*1.8)); } else mt.quaternion.copy(hq(h)); };
  if(isG){ const rq=S.root.getWorldQuaternion(new THREE.Quaternion()), f=new THREE.Vector3(0,0,1).applyQuaternion(rq), u=new THREE.Vector3(0,1,0), x=new THREE.Vector3().crossVectors(f,u), aq=new THREE.Quaternion().setFromRotationMatrix(new THREE.Matrix4().makeBasis(x,f,u));
    place(S.mount,S.B.socket_hand_R,P.hold,P.hold.p,nova&&S.nd?basisY(S.nd.R):aq); place(S.mountL,S.B.socket_hand_L,P.holdL,P.holdL.p,nova&&S.nd?basisY(S.nd.L):aq); }
  else { S.mount.position.set(...P.hold.p); S.mount.quaternion.copy(hq(P.hold)); if(rig.mr)S.mount.rotation.set(...rig.mr);
    /* porte en reposo: el arma sale de la mano apuntando arriba/afuera (sin atravesar piernas ni torso); durante ataques/acciones = agarre original del clip */
    S.cr=(S.cr||0)+(((!k&&!a.slide&&!a.slam&&!a.dodge&&!a.dead&&!a.stun&&!a.reload)?1:0)-(S.cr||0))*Math.min(1,dt*9);
    if(S.cr>.01&&P.carry){ S.root.updateWorldMatrix(true,true); const rq=S.root.getWorldQuaternion(new THREE.Quaternion()), f=new THREE.Vector3(0,0,1).applyQuaternion(rq), u=new THREE.Vector3(0,1,0), xr=new THREE.Vector3().crossVectors(f,u), [cx,cy,cf]=P.carry,
      Y=new THREE.Vector3().addScaledVector(xr,cx).addScaledVector(u,cy).addScaledVector(f,cf).normalize(), Z=u.clone().addScaledVector(Y,-u.dot(Y)).normalize(), X=new THREE.Vector3().crossVectors(Y,Z), aq=new THREE.Quaternion().setFromRotationMatrix(new THREE.Matrix4().makeBasis(X,Y,Z)), pw=S.B.socket_hand_R.getWorldQuaternion(new THREE.Quaternion()).invert().multiply(aq);
      S.mount.quaternion.slerp(pw,S.cr); } }
  /* estela del arma de melé */
  const tr=TR[wid]; if(tr){ S.root.updateWorldMatrix(true,true); const on=!!k&&!spell&&k.kind!=='shoot'&&(k.t/k.dur)>.18&&(k.t/k.dur)<.9; if(!S.trail.mesh.parent){ let o=S.root; while(o.parent)o=o.parent; if(o.isScene)o.add(S.trail.mesh); }
    const m=cw.r.matrixWorld; S.trail.update(dt,on,new THREE.Vector3(0,tr[0],0).applyMatrix4(m),new THREE.Vector3(0,tr[1],0).applyMatrix4(m),tr[2]); } else S.trail.update(dt,false);
}

/* Combos de melé: superposición procedural sobre el clip (torso + brazo derecho) según el tipo de golpe: swing=barrido horizontal, stab=estocada, rise=tajo ascendente, slam=martillazo, spin=giro de 360° */
const ease=x=>{ x=Math.min(1,Math.max(0,x)); return x*x*(3-2*x); };
function wrot(b,axis,ang){ b.updateWorldMatrix(true,false); b.getWorldQuaternion(_q1); _q2.setFromAxisAngle(axis,ang).multiply(_q1); b.parent.getWorldQuaternion(_q3); b.quaternion.copy(_q3.invert().multiply(_q2)); b.updateMatrixWorld(true); }
/* tabla de golpes por arma: tw=giro del torso [preparación, golpe] (×lado), bow=inclinación, d0/d1=dirección del arma (x×lado), low=agachado */
const TB={cut_dl:{tw:[-.9,1],bow:[.05,.3],d0:[-1,.95,-.15],d1:[1,-.45,.85],low:.1},lunge:{tw:[-.6,.35],bow:[-.25,.55],d0:[-.3,.1,-1],d1:[0,.05,1],low:.34},sweep:{tw:[-1,1.15],bow:[.3,.45],d0:[-1.1,-.5,.1],d1:[1.1,-.4,.8],low:.26},
  reap:{tw:[-1.15,1.3],bow:[.2,.35],d0:[-1.2,.1,-.35],d1:[1.2,-.2,.9],low:.2},cleave:{tw:[.25,-.2],bow:[-.5,.85],d0:[0,1,-.4],d1:[0,-.6,.9],low:.3}};
const STK={swing:1,stab:1,rise:1,slam:1,spin:1,sk_spear:1,sk_umbral:1,sk_total:1,...Object.fromEntries(Object.keys(TB).map(n=>[n,1]))};
const bk=x=>{ x=Math.min(1,Math.max(0,x)); const t=x-1; return 1+2.7*t*t*t+1.7*t*t; };   /* easeOutBack: sobrepasa y asienta (golpe con peso) */
function strike(S,k,dt){ const B=S.B, p=Math.min(1,k.t/k.dur), h=k.hitAt||.4, sd=k.side||1, a=p<h?ease(p/h):1, b=p<h?0:bk((p-h)/Math.max(.05,(1-h)*.3)), wg=Math.min(1,p*9)*(1-ease((p-.76)/.24)), kd=k.kind;
  S.root.updateWorldMatrix(true,true); const rq=S.root.getWorldQuaternion(new THREE.Quaternion()), f=new THREE.Vector3(0,0,1).applyQuaternion(rq), u=new THREE.Vector3(0,1,0), r=new THREE.Vector3().crossVectors(f,u), lf=r.clone().negate(), mx=(A,Bv)=>A+(Bv-A)*b, V=(x,y,z)=>new THREE.Vector3().addScaledVector(r,x).addScaledVector(u,y).addScaledVector(f,z).normalize();
  let tw=0, bow=0, d0, d1, sp=0, low=0, sp0=0, b2=-1; /* tw: giro del torso (+ = a la izquierda), bow: inclinación adelante, d0/d1: dirección del brazo (arma) en preparación/golpe */
  if(kd==='swing'){ tw=mx(-.8*a*sd,.9*sd); bow=.12*a; d0=V(-1.1*sd,.15,-.1); d1=V(1.1*sd,.1,.9); }
  else if(kd==='stab'){ tw=mx(-.5*a*sd,.25*sd); bow=mx(-.2*a,.35); d0=V(-.45*sd,.1,-.9); d1=V(0,.05,1); }
  else if(kd==='rise'){ tw=mx(-.55*a*sd,.5*sd); bow=mx(.3*a,-.35); d0=V(-.7*sd,-.75,.2); d1=V(.35*sd,.85,.55); }
  else if(kd==='slam'){ tw=0; bow=mx(-.45*a,.7); d0=V(0,.95,-.3); d1=V(0,-.55,.85); }
  else if(kd==='sk_spear'){ tw=mx(-.55*a,.3); bow=mx(-.3*a,.55); low=.18*a; d0=V(-.25,.35,-1); d1=V(0,.05,1); }
  else if(kd==='sk_umbral'){ tw=mx(-.95*a,.85); bow=mx(.25*a,.9); low=.28*a*(1-b); d0=V(-.9,-.15,-.5); d1=V(1,.15,.85); }
  else if(kd==='sk_total'){ const s1=ease(sp0=(p-h)/.22), s2=ease((p-h-.22)/.4); tw=p<h?-1.1*a:(p<h+.22?-1.1+2.1*s1:1+ -1*0+s2*6.28*sd); bow=p<h?.15*a:(p<h+.22?.5:.5-.8*s2); low=p<h+.22?.25*Math.min(1,a):.25*(1-s2); d0=V(-.7,.85,-.5);
    d1=p<h+.22?V(0,-.25,1).applyAxisAngle(u,-1.57+3.14*s1):V(1,.55,.2).applyAxisAngle(u,s2*6.28); b2=p<h?0:1; }
  else if(TB[kd]){ const T=TB[kd]; tw=mx(T.tw[0]*a*sd,T.tw[1]*sd); bow=mx(T.bow[0]*a,T.bow[1]); low=T.low*a*(1-b*.5); d0=V(T.d0[0]*sd,T.d0[1],T.d0[2]); d1=V(T.d1[0]*sd,T.d1[1],T.d1[2]); }
  else { sp=p<h?0:(p-h)/(1-h); tw=mx(-.5*a*sd,.5*sd)+sd*Math.min(1,sp*1.4)*3.2*(1-ease((sp-.55)/.45)); bow=.1; d0=V(-1.1*sd,.2,-.2); d1=V(1.1*sd,.1,.7); }
  const q=wg*(kd==='spin'?.75:1); let dn=b2>=0?(b2?d1.clone():d0.clone()):d0.clone().lerp(d1,b).normalize(); if(kd==='spin'){ dn=d0.clone().applyAxisAngle(u,sd*(p<h?0:sp*Math.PI*2.1)).normalize(); }
  const aw=wg*(p<h?a:1)*.92, raw=kd==='spin'||kd==='sk_total', m=S.sm||(S.sm={tw:0,bow:0,low:0,q:0,aw:0,dn:dn.clone()}), kk=raw?1:1-Math.exp(-dt*(p<h?16:34));
  m.dn.lerp(dn,kk).normalize(); m.tw+=(tw-m.tw)*kk; m.bow+=(bow-m.bow)*kk; m.low+=(low-m.low)*kk; const kq=1-Math.exp(-dt*(q>m.q?24:13)); m.q+=(q-m.q)*kq; m.aw+=(aw-m.aw)*kq; applyStrike(S,m); }
/* salida suave: al terminar el golpe el peso se desvanece en vez de cortarse (enlaza con el clip o con el siguiente golpe) */
function strikeOut(S,dt){ const m=S.sm; if(!m||m.q<.005)return; const e=Math.exp(-dt*12); m.q*=e; m.aw*=e; applyStrike(S,m); }
function applyStrike(S,m){ const B=S.B; S.root.updateWorldMatrix(true,true); const rq=S.root.getWorldQuaternion(new THREE.Quaternion()), f=new THREE.Vector3(0,0,1).applyQuaternion(rq), u=new THREE.Vector3(0,1,0), r=new THREE.Vector3().crossVectors(f,u), lf=r.clone().negate();
  if(m.low&&B.pelvis)B.pelvis.position.y-=m.low*m.q; if(B.pelvis)wrot(B.pelvis,u,m.tw*.2*m.q); [['spine_01',.3],['spine_02',.35],['spine_03',.35]].forEach(([n,w])=>{ if(!B[n])return; wrot(B[n],u,m.tw*w*m.q); wrot(B[n],lf,m.bow*w*m.q); });
  const tU=m.dn.clone().multiplyScalar(.85).addScaledVector(u,-.22).addScaledVector(r,.12).normalize(); rotTo(B.upperarm_R,B.forearm_R,tU,m.aw); rotTo(B.forearm_R,B.hand_R,m.dn,m.aw); }

/* Nova Solar (pistolas): brazos cruzados -> salva en diagonal -> cruz de 180° en cuclillas -> recuperación */
function novaPose(S,k){ const B=S.B, p=Math.min(1,k.t/k.dur), h=k.hitAt||.45, wg=Math.min(1,p*9)*(1-ease((p-.8)/.2)); S.root.updateWorldMatrix(true,true);
  const rq=S.root.getWorldQuaternion(new THREE.Quaternion()), f=new THREE.Vector3(0,0,1).applyQuaternion(rq), u=new THREE.Vector3(0,1,0), r=new THREE.Vector3().crossVectors(f,u), V=(x,y,z)=>new THREE.Vector3().addScaledVector(r,x).addScaledVector(u,y).addScaledVector(f,z).normalize();
  const t1=ease(p/(h*.4)), t2=ease((p-h*.4)/(h*.6)), t3=ease((p-h)/.12);
  const R=V(-.7,.55,.5).lerp(V(.55,.85,.35),t1).lerp(V(1,.02,.1),t3).normalize(), L=V(.7,.55,.5).lerp(V(-.55,-.6,.5),t1).lerp(V(-1,.02,.1),t3).normalize();
  if(B.pelvis)B.pelvis.position.y-=(.35*t3+.1*t1)*wg; const lf=r.clone().negate(); [['spine_01',.3],['spine_02',.35],['spine_03',.35]].forEach(([n,m])=>{ if(B[n]){ wrot(B[n],lf,(.25*t1+.1*t3)*m*wg); wrot(B[n],u,.35*t1*(1-t3)*m*wg); } });
  for(const [sn,d] of [['R',R],['L',L]]){ const tU=d.clone().multiplyScalar(.9).addScaledVector(u,-.15).normalize(); rotTo(B['upperarm_'+sn],B['forearm_'+sn],tU,wg); rotTo(B['forearm_'+sn],B['hand_'+sn],d,wg); } S.nd={R,L}; }
const basisY=(d)=>{ const u=new THREE.Vector3(0,1,0), Z=u.clone().addScaledVector(d,-u.dot(d)).normalize(), X=new THREE.Vector3().crossVectors(d,Z); return new THREE.Quaternion().setFromRotationMatrix(new THREE.Matrix4().makeBasis(X,d,Z)); };

const _p1=new THREE.Vector3(), _p2=new THREE.Vector3(), _q1=new THREE.Quaternion(), _q2=new THREE.Quaternion(), _q3=new THREE.Quaternion();
function rotTo(b,child,dir,w){ b.updateWorldMatrix(true,false); child.updateWorldMatrix(true,false); b.getWorldPosition(_p1); child.getWorldPosition(_p2); _p2.sub(_p1).normalize();
  _q1.setFromUnitVectors(_p2,dir); _q2.identity().slerp(_q1,w); b.getWorldQuaternion(_q1); _q2.multiply(_q1); b.parent.getWorldQuaternion(_q3); b.quaternion.copy(_q3.invert().multiply(_q2)); b.updateMatrixWorld(true); }
/* brazos hacia delante (pistolas): orientación horizontal según el frente del modelo */
function aimArms(S,w){ S.root.updateWorldMatrix(true,true); const rq=S.root.getWorldQuaternion(new THREE.Quaternion()), f=new THREE.Vector3(0,0,1).applyQuaternion(rq), x=new THREE.Vector3(1,0,0).applyQuaternion(rq);
  for(const [sn,s] of [['R',-1],['L',1]]){ const B=S.B, tU=f.clone().multiplyScalar(.9).addScaledVector(x,.2*s).add(new THREE.Vector3(0,-.18+.3*(S.kick||0),0)).normalize(), tF=f.clone().addScaledVector(x,.07*s).add(new THREE.Vector3(0,.03+.35*(S.kick||0),0)).normalize();
    rotTo(B['upperarm_'+sn],B['forearm_'+sn],tU,w); rotTo(B['forearm_'+sn],B['hand_'+sn],tF,w); } }