import * as THREE from '../vendor/three.module.min.js';
import {readGlb} from './glbread.js?v=46';
import {animeMat, scythe, weaponModel, WSPEC} from './glbmodel.js?v=46';
// PROTAGONISTA «Eclipse» (assets/hero/FINAL_EXPORT/PROJECT_ECLIPSE_FINAL.glb, generado por tools/rig): esqueleto real de 57 huesos + 34 animaciones.
// Interfaz idéntica a buildNecro: {root,mats,rig,glb:true}; rig.pose2 elige el clip según el estado (anim) y mezcla con AnimationMixer.
let D=null; export const heroReady=()=>!!D;
const H=2.1;
export async function loadHero(){ try{ const r=await fetch(new URL('../assets/hero/FINAL_EXPORT/PROJECT_ECLIPSE_FINAL.glb?v=46',import.meta.url)); if(!r.ok)throw new Error(r.status); await parse(await r.arrayBuffer()); }catch(e){ console.warn('GLB héroe no disponible',e); D=null; } }
async function parse(buf){ const R=readGlb(buf), {js,acc}=R, pr=js.meshes[0].primitives[0], A=pr.attributes;
  const g=new THREE.BufferGeometry(); g.setAttribute('position',new THREE.BufferAttribute(acc(A.POSITION),3)); g.setAttribute('normal',new THREE.BufferAttribute(acc(A.NORMAL),3)); if(A.TEXCOORD_0!=null)g.setAttribute('uv',new THREE.BufferAttribute(acc(A.TEXCOORD_0),2));
  g.setIndex(new THREE.BufferAttribute(Uint32Array.from(acc(pr.indices)),1)); g.setAttribute('skinIndex',new THREE.BufferAttribute(Uint16Array.from(acc(A.JOINTS_0)),4)); g.setAttribute('skinWeight',new THREE.BufferAttribute(acc(A.WEIGHTS_0),4));
  g.setAttribute('cloakW',new THREE.BufferAttribute(new Float32Array(g.attributes.position.count),1)); let mn=1e9,mx=-1e9; const P=g.attributes.position.array; for(let i=1;i<P.length;i+=3){ mn=Math.min(mn,P[i]); mx=Math.max(mx,P[i]); }
  const sk=js.skins[0], ibm=acc(sk.inverseBindMatrices); let tex=null;
  if(js.images?.length){ try{ const bmp=await R.image(); tex=new THREE.Texture(bmp); tex.flipY=false; tex.colorSpace=THREE.SRGBColorSpace; tex.anisotropy=8; tex.needsUpdate=true; }catch(e){} }
  // clips (se quita el desplazamiento X/Z de la raíz: el movimiento lo lleva el jugador)
  const clips={}; for(const an of js.animations||[]){ const tr=[];
    for(const ch of an.channels){ const s=an.samplers[ch.sampler], n=js.nodes[ch.target.node], t=acc(s.input), v=acc(s.output), p=ch.target.path;
      if(p==='rotation')tr.push(new THREE.QuaternionKeyframeTrack(n.name+'.quaternion',t,v));
      else if(p==='translation'){ if(n.name==='root'){ const r0=n.translation||[0,0,0]; for(let i=0;i<v.length;i+=3){ v[i]=r0[0]; v[i+2]=r0[2]; } } tr.push(new THREE.VectorKeyframeTrack(n.name+'.position',t,v)); } }
    clips[an.name]=new THREE.AnimationClip(an.name,-1,tr); }
  D={js,geo:g,ibm,joints:sk.joints,tex,sc:H/(mx-mn),y0:-mn,clips}; }
const ez=x=>x*x*(3-2*x);
export function buildHero({accent=0x3ff0d8,tint=0xdfe6f2}={}){
  const {js}=D, nodes=js.nodes.map((n,i)=>{ const o=D.joints.includes(i)?new THREE.Bone():new THREE.Object3D(); o.name=n.name||('n'+i); if(n.translation)o.position.fromArray(n.translation); if(n.rotation)o.quaternion.fromArray(n.rotation); if(n.scale)o.scale.fromArray(n.scale); return o; });
  js.nodes.forEach((n,i)=>(n.children||[]).forEach(c=>nodes[i].add(nodes[c])));
  const mats=[], root=new THREE.Group(), body=new THREE.Group(), dummy=()=>new THREE.Object3D();
  const holder=new THREE.Group(); holder.scale.setScalar(D.sc*1.0); holder.position.y=D.y0*D.sc; body.add(holder);
  for(const r of js.scenes[0].nodes)holder.add(nodes[r]); root.add(body); holder.updateMatrixWorld(true);
  const mm=animeMat({cloak:1,color:tint,...(D.tex?{map:D.tex,color:0xffffff}:{})},0xc4d6ff); mm.emissive.setHex(0x0c0e10); mats.push(mm);
  const mi=js.nodes.findIndex(n=>n.mesh!=null), mesh=new THREE.SkinnedMesh(D.geo,mm); mesh.castShadow=true; mesh.frustumCulled=false; if(js.nodes[mi].translation)mesh.position.fromArray(js.nodes[mi].translation); holder.add(mesh); holder.updateMatrixWorld(true);
  const bones=D.joints.map(i=>nodes[i]), B={}; bones.forEach(b=>B[b.name]=b);
  mesh.bind(new THREE.Skeleton(bones,Array.from(D.ibm).reduce((a,v,i)=>{ (a[i>>4]??=new THREE.Matrix4()).elements[i&15]=v; return a; },[])),mesh.matrixWorld);
  // armas: el modelo procedural cuelga del socket de la mano derecha (+Y = dirección del arma)
  const mount=new THREE.Group(); B.socket_hand_R.add(mount); const sc=scythe(mats,accent), WM={}; mount.add(sc.gr); for(const id in WSPEC){ WM[id]=weaponModel(id,mats,accent); mount.add(WM[id]); }
  const mx=new THREE.AnimationMixer(holder), act={}; for(const k in D.clips){ const a=mx.clipAction(D.clips[k]); act[k]=a; }
  const rig={body:dummy(),torso:dummy(),head:dummy(),legL:dummy(),legR:dummy(),armL:dummy(),armR:dummy(),wp:mount,cape:null,core:null,dec:[],bones:B};
  const S={cur:null,land:0,air:false,n:0,atk:null,fight:0,mount,sc,WM}; rig.pose2=(a,dt)=>drive(a,dt||0,S,mx,act,rig);
  return {root,mats,weapon:'scythe',mW:null,glb:true,hero:true,rig,mx,act};
}
const ONCE={jump_start:1,jump_land:1,double_jump:1,forward_roll:1,air_dodge:1,melee_attack_1:1,melee_attack_2:1,melee_attack_3:1,heavy_attack:1,hit_reaction:1,stagger:1,knockdown:1,defeat:1,landing_heavy:1,slide_to_stand:1,ranged_fire:1,get_up:1};
function play(S,act,name,{fade=.15,ts=1,t0=0,loop}={}){ const a=act[name]; if(!a)return; if(S.cur===name&&!S.force)return; S.force=false;
  const p=S.cur&&act[S.cur]; a.reset(); a.enabled=true; a.setEffectiveWeight(1); a.setEffectiveTimeScale(ts); a.time=t0;
  if(ONCE[name]&&loop!==true){ a.setLoop(THREE.LoopOnce,1); a.clampWhenFinished=true; } else { a.setLoop(THREE.LoopRepeat,Infinity); a.clampWhenFinished=false; }
  a.play(); if(p&&p!==a)p.crossFadeTo(a,fade,false); S.cur=name; }
function drive(a,dt,S,mx,act,rig){
  const k=a.atk, w=a.walk, air=!!a.air; let name='relaxed_idle', o={};
  if(k&&k!==S.atk){ S.atk=k; S.n=(S.n+1)%3; S.akind=k.kind; S.fight=4; S.aname=({slam:'heavy_attack',spin:'charged_attack',cast:'ranged_fire',shoot:'ranged_fire'})[k.kind]||['melee_attack_1','melee_attack_2','melee_attack_3'][S.n]; S.adur=act[S.aname]?.getClip().duration||.5; S.force=true; }
  if(!k)S.atk=null; S.fight=Math.max(0,S.fight-dt);
  if(a.dead)name='defeat';
  else if(a.dodge)name='forward_roll';
  else if(a.stun)name='stagger';
  else if(a.hurtT>0&&!k)name='hit_reaction';
  else if(a.slide)name='slide';
  else if(a.slam)name='landing_heavy',o={t0:.2};
  else if(k){ name=S.aname; o={ts:Math.max(.5,S.adur/Math.max(.12,k.dur)),fade:.08}; }
  else if(a.charging)name='charged_attack',o={ts:.35,loop:true};
  else if(air){ name=a.vy>1?(a.dj?'double_jump':'jump_start'):'jump_loop'; S.air=true; }
  else if(S.air){ S.air=false; S.land=.25; name='jump_land'; S.force=true; }
  else if(S.land>0){ S.land-=dt; name='jump_land'; }
  else if(a.reload>0&&w<.1)name='reload',o={loop:true,ts:Math.max(.5,act.reload.getClip().duration/Math.max(.3,a.reloadDur||1.5))};
  else if(w>.08){ name=w>.72?'sprint':'walk_forward'; o={ts:.6+w*.8,fade:.2}; }
  else if(a.aim>0)name='ranged_aim';
  else name=S.fight>0?'combat_idle':'relaxed_idle';
  if(name!==S.cur||S.force)play(S,act,name,o); else if(S.cur==='walk_forward'||S.cur==='sprint')act[S.cur].setEffectiveTimeScale(o.ts);
  mx.update(dt);
  // arma: pistola/rifle apuntando hacia delante desde la mano; melé con la hoja sobre el puño
  const wid=a.wpn, spell=k&&(k.kind==='cast'||k.kind==='slam'), M=!spell&&S.WM[wid], isG=M&&WSPEC[wid].k==='g'; S.sc.gr.visible=!M; for(const id in S.WM)S.WM[id].visible=M===S.WM[id];
  const up=isG?(['ranged_aim','ranged_fire','reload'].includes(S.cur)?1:0):1; S.gt=(S.gt||0)+(up-(S.gt||0))*Math.min(1,dt*12); S.mount.rotation.set(isG?-S.gt*Math.PI/2:Math.PI/2,0,0); if(rig.mr)S.mount.rotation.set(...rig.mr); S.mount.position.set(0,0,0);
  if(!(a.flash>0)&&!a.tint)S.sc.glow.emissiveIntensity=1.1;
}
