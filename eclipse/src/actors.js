import * as THREE from '../vendor/three.module.min.js';
// Modelos PLACEHOLDER procedurales (cel-shading + contorno). Sustituir por glTF más adelante: mantener la interfaz {root, rig, mats}.
const gm=new THREE.DataTexture(new Uint8Array([60,150,255]),3,1,THREE.RedFormat); gm.minFilter=gm.magFilter=THREE.NearestFilter; gm.needsUpdate=true;
const outM=new THREE.MeshBasicMaterial({color:0x120c1c,side:THREE.BackSide});
const G={ torso:new THREE.CapsuleGeometry(.3,.5,4,10).translate(0,1.2,0), head:new THREE.SphereGeometry(.3,16,12).translate(0,1.95,0),
  leg:new THREE.CapsuleGeometry(.12,.55,3,8).translate(0,-.4,0), arm:new THREE.CapsuleGeometry(.1,.5,3,8).translate(0,-.32,0),
  eye:new THREE.SphereGeometry(.05,6,6), hair:new THREE.SphereGeometry(.33,12,8,0,Math.PI*2,0,Math.PI*.62).translate(0,1.98,-.02),
  horn:new THREE.ConeGeometry(.09,.5,6).translate(0,.25,0), blade:new THREE.BoxGeometry(.1,1.5,.03).translate(0,.9,0), guard:new THREE.BoxGeometry(.4,.07,.08),
  club:new THREE.CylinderGeometry(.14,.22,1.5,7).translate(0,.7,0), bow:new THREE.TorusGeometry(.5,.035,6,14,Math.PI).translate(0,.2,0),
  cape:new THREE.BoxGeometry(.6,1.0,.05).translate(0,-.5,0), core:new THREE.OctahedronGeometry(.18) };
function part(geo,mat,outline=true){ const m=new THREE.Mesh(geo,mat); m.castShadow=true; if(outline){const o=new THREE.Mesh(geo,outM); o.scale.setScalar(1.09); m.add(o);} return m; }
export function buildHumanoid({color,accent,hair=0x2a2236,skin=0xf2c9a8,weapon='sword',scale=1,horns=false,cape=true}){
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
  else if(weapon==='bow'){ const b=part(G.bow,T(0x6b4a2a),false); b.rotation.set(0,0,Math.PI/2); armL.add(b); b.position.set(0,-.6,.15); b.rotation.set(Math.PI/2,0,Math.PI/2); wp.visible=false; }
  let capeM=null; if(cape){ capeM=part(G.cape,T(accent),false); capeM.position.set(0,1.6,-.3); body.add(capeM); }
  if(horns) for(const s of[-1,1]){ const h=part(G.horn,T(0xd9d0e8),false); h.position.set(s*.2,2.2,0); h.rotation.z=-s*.5; body.add(h); }
  const core=new THREE.Mesh(G.core,mAc); core.position.set(0,1.3,.32); body.add(core); core.visible=horns||weapon==='club';
  root.scale.setScalar(scale);
  return {root,mats,rig:{body,torso,head,legL,legR,armL,armR,wp,cape:capeM,core}};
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
  if(a.flash>0){ a.flash-=dt; for(const m of a.mats){m.emissive.setHex(0xffffff);m.emissiveIntensity=a.flash*5;} } else if(a._fl){ for(const m of a.mats){m.emissiveIntensity=1;} }
  a._fl=a.flash>0;
}
const lerpN=(a,b,t)=>a+(b-a)*t;
export const newAnim=h=>({rig:h.rig,mats:h.mats,walk:0,phase:Math.random()*6,atk:null,stun:false,hurtT:0,flash:0});
