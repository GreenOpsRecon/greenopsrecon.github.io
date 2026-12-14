import * as THREE from '../vendor/three.module.min.js';
import {RARITY} from './items.js?v=5';
// Modelos PLACEHOLDER procedurales (cel-shading + contorno). Sustituir por glTF más adelante: mantener la interfaz {root, rig, mats}.
const gm=new THREE.DataTexture(new Uint8Array([60,150,255]),3,1,THREE.RedFormat); gm.minFilter=gm.magFilter=THREE.NearestFilter; gm.needsUpdate=true;
const outM=new THREE.MeshBasicMaterial({color:0x120c1c,side:THREE.BackSide});
const G={ torso:new THREE.CapsuleGeometry(.3,.5,4,10).translate(0,1.2,0), head:new THREE.SphereGeometry(.3,16,12).translate(0,1.95,0),
  leg:new THREE.CapsuleGeometry(.12,.55,3,8).translate(0,-.4,0), arm:new THREE.CapsuleGeometry(.1,.5,3,8).translate(0,-.32,0),
  eye:new THREE.SphereGeometry(.05,6,6), hair:new THREE.SphereGeometry(.33,12,8,0,Math.PI*2,0,Math.PI*.62).translate(0,1.98,-.02),
  horn:new THREE.ConeGeometry(.09,.5,6).translate(0,.25,0), blade:new THREE.BoxGeometry(.1,1.5,.03).translate(0,.9,0), guard:new THREE.BoxGeometry(.4,.07,.08),
  club:new THREE.CylinderGeometry(.14,.22,1.5,7).translate(0,.7,0), bow:new THREE.TorusGeometry(.5,.035,6,14,Math.PI).translate(0,.2,0),
  cape:new THREE.BoxGeometry(.6,1.0,.05).translate(0,-.5,0), dag:new THREE.BoxGeometry(.07,.6,.03).translate(0,.35,0), staff:new THREE.CylinderGeometry(.04,.04,2,6).translate(0,.2,0), orb:new THREE.SphereGeometry(.15,10,8), shield:new THREE.CylinderGeometry(.42,.42,.07,12).rotateX(Math.PI/2), glove:new THREE.SphereGeometry(.15,8,6), hat:new THREE.ConeGeometry(.36,.8,10).translate(0,.4,0), brim:new THREE.CylinderGeometry(.55,.55,.04,14), hood:new THREE.SphereGeometry(.36,12,10,0,Math.PI*2,0,Math.PI*.7).translate(0,1.95,-.03), helm:new THREE.SphereGeometry(.35,12,10,0,Math.PI*2,0,Math.PI*.55).translate(0,1.97,0), halo:new THREE.TorusGeometry(.32,.03,6,16).rotateX(Math.PI/2), scy:new THREE.TorusGeometry(.45,.05,6,12,Math.PI*.8), core:new THREE.OctahedronGeometry(.18) };
function part(geo,mat,outline=true){ const m=new THREE.Mesh(geo,mat); m.castShadow=true; if(outline){const o=new THREE.Mesh(geo,outM); o.scale.setScalar(1.09); m.add(o);} return m; }
export function buildHumanoid({color,accent,hair=0x2a2236,skin=0xf2c9a8,weapon='sword',scale=1,horns=false,cape=true,head:hd='none'}){
  const mats=[], T=(c,e=0x000000)=>{const m=new THREE.MeshToonMaterial({color:c,gradientMap:gm,emissive:e}); mats.push(m); return m;};
  const root=new THREE.Group(), body=new THREE.Group(); root.add(body);
  const mA=T(color), mS=T(skin), mH=T(hair), mAc=T(accent,accent), mW=T(0xdfe6f2);
  mAc.emissiveIntensity=.55;
  const torso=part(G.torso,mA), head=part(G.head,mS), hr=part(G.hair,mH,false); body.add(torso,head,hr);
  for(const s of[-1,1]){ const e=new THREE.Mesh(G.eye,mAc); e.position.set(s*.11,1.97,.27); body.add(e); }
  const legL=part(G.leg,mA),legR=part(G.leg,mA); legL.position.set(-.16,.95,0); legR.position.set(.16,.95,0); body.add(legL,legR);
  const armL=part(G.arm,mA),armR=part(G.arm,mA); armL.position.set(-.45,1.55,0); armR.position.set(.45,1.55,0); body.add(armL,armR);
  let wp=new THREE.Group(); wp.position.set(0,-.62,.05); wp.rotation.x=Math.PI/2; armR.add(wp);
  if(weapon==='sword'||weapon==='greatsword'){ wp.add(part(G.blade,mW)); wp.add(part(G.guard,mAc)); if(weapon==='greatsword') wp.scale.set(1.5,1.35,1.5); }
  else if(weapon==='club'){ wp.add(part(G.club,T(0x5a3a28))); }
  else if(weapon==='dagger'){ wp.add(part(G.dag,mW)); const w2=new THREE.Group(); w2.position.set(0,-.62,.05); w2.rotation.x=Math.PI/2; w2.add(part(G.dag,mW)); armL.add(w2); }
  else if(weapon==='staff'||weapon==='scythe'){ wp.rotation.x=.25; wp.add(part(G.staff,T(0x6b4a2a))); const o=part(G.orb,mAc,false); o.position.y=1.25; wp.add(o); if(weapon==='scythe'){ const b=part(G.scy,mW,false); b.position.set(0,1.2,.35); b.rotation.set(0,Math.PI/2,Math.PI/2); wp.add(b); o.visible=false; } }
  else if(weapon==='swordshield'){ wp.add(part(G.blade,mW)); wp.add(part(G.guard,mAc)); const sh=part(G.shield,mAc,true); sh.position.set(-.12,-.45,.15); armL.add(sh); }
  else if(weapon==='fists'){ for(const a of[armL,armR]){ const gl=part(G.glove,mAc,false); gl.position.set(0,-.65,0); a.add(gl); } wp.visible=false; }
  else if(weapon==='tome'){ wp.visible=false; const o=part(G.orb,mAc,false); o.scale.setScalar(1.6); o.position.set(0,-.72,.15); armR.add(o); const bk=part(new THREE.BoxGeometry(.3,.38,.07),T(0x3a0a14),false); bk.position.set(0,-.65,.2); armL.add(bk); }
  else if(weapon==='bow'){ const b=part(G.bow,T(0x6b4a2a),false); b.rotation.set(0,0,Math.PI/2); armL.add(b); b.position.set(0,-.6,.15); b.rotation.set(Math.PI/2,0,Math.PI/2); wp.visible=false; }
  let capeM=null; if(cape){ capeM=part(G.cape,T(accent),false); capeM.position.set(0,1.6,-.3); body.add(capeM); }
  if(horns) for(const s of[-1,1]){ const h=part(G.horn,T(0xd9d0e8),false); h.position.set(s*.2,2.2,0); h.rotation.z=-s*.5; body.add(h); }
  if(hd==='hat'){ const h=part(G.hat,mA,false); h.position.y=2.15; const br=part(G.brim,mA,false); br.position.y=2.15; body.add(h,br); hr.visible=true; }
  else if(hd==='hood'||hd==='cowl'){ body.add(part(G.hood,mA,false)); }
  else if(hd==='helm'){ body.add(part(G.helm,mW,false)); const ha=part(G.halo,mAc,false); ha.position.y=2.45; body.add(ha); }
  const core=new THREE.Mesh(G.core,mAc); core.position.set(0,1.3,.32); body.add(core); core.visible=horns||weapon==='club';
  root.scale.setScalar(scale);
  return {root,mats,weapon,mW,rig:{body,torso,head,legL,legR,armL,armR,wp,cape:capeM,core}};
}
// pose procedural: a={walk,phase,atk:{t,dur,hitAt,kind,side}|null,stun,dead}
const ease=x=>x*x*(3-2*x);
export function pose(a,dt){
  const r=a.rig; a.phase+=dt*(4+a.walk*6)*Math.min(1,a.walk*2+.0); const sw=Math.sin(a.phase)*a.walk*.9;
  r.legL.rotation.x=sw; r.legR.rotation.x=-sw; let aL=-sw*.8,aR=sw*.8,tw=0,lean=a.walk*.12,bob=Math.abs(Math.sin(a.phase))*.05*a.walk,aRz=0;
  if(a.atk){ const k=a.atk, p=Math.min(1,k.t/k.dur), h=k.hitAt, s=k.side||1;
    const w=p<h?ease(p/h):1-ease((p-h)/(1-h))*.0, st=p<h?0:ease(Math.min(1,(p-h)/Math.max(.05,(1-h)*.45)));
    const rec=p<h?0:ease(Math.max(0,(p-h-(1-h)*.45)/((1-h)*.55)));
    if(k.kind==='swing'){ aR=p<h?-2.7*w:lerpN(-2.7+3.7*st,0,rec); tw=(p<h?.7*w:-.8*(1-rec))*s; aRz=(p<h?-.5*w:.3*(1-rec))*s; lean=.1+.25*st*(1-rec); }
    else if(k.kind==='stab'||k.kind==='punch'){ const R=s>0, ar=p<h?-.4*w:lerpN(-1.7*st,0,rec); if(R){aR=ar;aL=-.4;}else{aL=ar;aR=-.4;} tw=(R?-.5:.5)*st*(1-rec)*(k.kind==='punch'?1.4:1); lean=.2*st*(1-rec); }
    else if(k.kind==='slam'){ aR=aL=p<h?-3.1*w:lerpN(.2,0,rec); lean=p<h?-.2*w:.5*(1-rec); }
    else if(k.kind==='cast'){ aR=-1.5*w*(1-rec*.8); aL=-.6*w; lean=.05; }
    else if(k.kind==='spin'){ tw=p*Math.PI*2*s; aR=-1.4; aL=1.4; lean=.15; }
    else if(k.kind==='shoot'){ aL=-1.45*w*(1-rec); aR=-.6*w; tw=.5*w*(1-rec); }
  }
  r.armL.rotation.x=aL; r.armR.rotation.x=aR; r.armR.rotation.z=aRz; r.torso.rotation.y=tw; r.head.rotation.y=tw*.4;
  r.body.rotation.x=lean; r.body.position.y=bob;
  if(r.cape) r.cape.rotation.x=.25+a.walk*.5+Math.sin(a.phase*.7)*.05;
  if(a.stun){ r.head.rotation.z=Math.sin(a.phase*3)*.25; r.body.rotation.x=-.2; } else r.head.rotation.z=0;
  if(a.hurtT>0){ a.hurtT-=dt; r.body.rotation.x-=a.hurtT*1.2; }
  if(a.flash>0)a.flash-=dt; const key=a.flash>0?'f':(a.tint||0);
  if(a.flash>0){ for(const m of a.mats){m.emissive.setHex(0xffffff);m.emissiveIntensity=a.flash*5;} a._k=key; }
  else if(key!==a._k){ a._k=key; for(const m of a.mats){ if(key){m.emissive.setHex(key);m.emissiveIntensity=.45;} else {m.emissive.setHex(m.userData.em);m.emissiveIntensity=m.userData.ei;} } }
}
const lerpN=(a,b,t)=>a+(b-a)*t;
export const newAnim=h=>{ for(const m of h.mats){ if(m.userData.em===undefined){m.userData.em=m.emissive.getHex();m.userData.ei=m.emissiveIntensity;} } return ({rig:h.rig,mats:h.mats,walk:0,phase:Math.random()*6,atk:null,stun:false,hurtT:0,flash:0,tint:0,_k:0}); };

// Equipo visible: cada pieza equipada añade una malla del color de su rareza (PLACEHOLDER hasta tener modelos reales).
const PG={pauld:new THREE.SphereGeometry(.2,10,8),plate:new THREE.BoxGeometry(.64,.36,.44),crest:new THREE.ConeGeometry(.12,.45,6).translate(0,.22,0),glove:new THREE.SphereGeometry(.14,8,6),boot:new THREE.BoxGeometry(.24,.17,.36)};
export function applyGear(model,eq,cos){ if(!model)return; const r=model.rig, mats=model.mats;
  for(const o of model.gear||[]){ o.parent&&o.parent.remove(o); const i=mats.indexOf(o.material); if(i>=0)mats.splice(i,1); o.material.dispose(); } model.gear=[];
  const by={}; for(const it of eq)by[it.slot]=it; const hx=s=>by[s]?RARITY[by[s].rarity].hex:null;
  const mk=(geo,hex,parent,x,y,z)=>{ const m=new THREE.MeshToonMaterial({color:hex,gradientMap:gm,emissive:hex,emissiveIntensity:.18}); m.userData.em=hex; m.userData.ei=.18; mats.push(m);
    const o=new THREE.Mesh(geo,m); o.position.set(x,y,z); o.castShadow=true; parent.add(o); model.gear.push(o); return o; };
  let c=hx('chest'); if(c){ mk(PG.pauld,c,r.body,-.5,1.62,0); mk(PG.pauld,c,r.body,.5,1.62,0); mk(PG.plate,c,r.torso,0,1.3,.02); }
  c=hx('helm'); if(c){ mk(PG.crest,c,r.head,0,2.2,0); }
  c=hx('gloves'); if(c){ mk(PG.glove,c,r.armL,0,-.62,0); mk(PG.glove,c,r.armR,0,-.62,0); }
  c=hx('boots'); if(c){ mk(PG.boot,c,r.legL,0,-.84,.05); mk(PG.boot,c,r.legR,0,-.84,.05); }
  c=hx('shield'); if(c&&model.weapon!=='swordshield'){ const s=mk(G.shield,c,r.armL,-.12,-.45,.15); }
  c=hx('accessory'); if(c){ const o=mk(G.halo,c,r.body,0,1.72,0); o.scale.setScalar(1.1); }
  if(r.cape){ const m=r.cape.material; if(m.userData.c0===undefined)m.userData.c0=m.color.getHex(); c=hx('cape'); const cc=cos&&cos.cape&&cos.owned[cos.cape]; m.color.setHex(cc??c??m.userData.c0); }
  if(cos&&cos.aura){ const o=mk(G.halo,0xffd36a,r.body,0,2.55,0); o.scale.setScalar(1.35); }
  const w=by.weapon, mW=model.mW; if(mW){ const rc=w&&w.rarity>=2?RARITY[w.rarity].hex:0; mW.emissive.setHex(rc); mW.emissiveIntensity=rc?.35+.1*w.rarity:1; mW.userData.em=rc; mW.userData.ei=mW.emissiveIntensity; } }
