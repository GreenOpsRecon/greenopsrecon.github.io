import * as THREE from '../vendor/three.module.min.js';
import {ENEMIES, BOSS_PHASES, enemyScale, ARENA, angDiff, clamp} from './data.js?v=51';
import {buildHumanoid, pose, newAnim} from './actors.js?v=51';
import {buildAlien, aliensReady, loadAliens} from './alien.js?v=51';
import {buildClip, clipsReady} from './clipmodel.js?v=51';
import {collide, H} from './world.js?v=51';
import {stun, releaseToken} from './combat.js?v=51';
import {newStatus, tickStatus} from './status.js?v=51';

export function spawnEnemy(g,type,x,z,level,group,opts={}){
  const d=ENEMIES[type], sc=enemyScale(level), s=d.scale, DF=g.dm||{hp:1,dmg:1};
  const h=opts.model||(d.clip&&clipsReady()?buildClip(d.clip,s,d.tint):d.alien&&aliensReady()?buildAlien(d.alien,2.3*s):buildHumanoid({color:d.color,accent:d.accent,weapon:d.weapon,scale:s,horns:d.horns,cape:d.kind!=='archer',deco:d.deco,hair:d.hair,look:d.look,skin:d.skin})); g.scene.add(h.root);
  const e={type,def_:d,level,group,h:2.3*s,rad:.5*s,boss:d.kind==='boss',pos:h.root.position,root:h.root,anim:newAnim(h),hp:d.hp*sc.hp*DF.hp,maxHp:d.hp*sc.hp*DF.hp,bdmg:d.dmg*sc.dmg*DF.dmg,get dmg(){return this.bdmg*(this.status.curse>0?.75:1)},
    state:'idle',t:0,facing:Math.random()*6.28,kb:{x:0,z:0},status:newStatus(),poise:0,aggro:false,cd:1+Math.random()*1.5,home:{x,z},wander:{x,z,t:0},orbit:Math.random()<.5?1:-1,dead:false,stunT:0,hasToken:false,atk:null,recDur:1,dormant:false};
  e.pos.set(x,H(x,z),z); e.anim.walk=0; e.anim.gait=d.gait; e.anim.leanX=d.lean; g.enemies.push(e); pose(e.anim,0); return e;
}
const turn=(e,tx,tz,dt,rate)=>{ const want=Math.atan2(tx,tz); e.facing+=clamp(angDiff(e.facing,want),-rate*dt,rate*dt); };
function move(e,g,dx,dz,sp,dt){ const l=Math.hypot(dx,dz)||1; const slow=e.status.chill>0?.6:1; e.pos.x+=dx/l*sp*slow*dt; e.pos.z+=dz/l*sp*slow*dt; e.anim.walk=Math.min(1,sp*slow/6); }
function startAtk(e,g,spec){ // spec:{kind,dur,hitAt,lock,events:[{t,fn}]}
  e.state='windup'; e.t=0; e.atk=spec; spec.lockT=spec.dur*spec.hitAt*(spec.lock??.65); spec.ev=spec.events.map(x=>({...x,done:false}));
  e.anim.atk={t:0,dur:spec.dur,hitAt:spec.hitAt,kind:spec.kind,side:e.orbit}; }
const pv=g=>g.player.pos;

/* combo enemigo: step 0 = golpe inicial, 1-2 = encadenados con aviso más corto (cada golpe sigue telegrafiado y esquivable) */
function meleeAttack(e,g,step=0){ const d=e.def_, br=d.kind==='brute', W=d.windup*(step?.62:1), dur=W+.4*(step?.8:1), hit=W/dur, dm=e.dmg*(step?.8:1), f=()=>({x:Math.sin(e.facing),z:Math.cos(e.facing)});
  if(!step){ const r=Math.random(); e.chain=br?(r<.45?1:0):(r<.25?0:r<.7?1:2); e.step=0; }
  const sd=step%2?-1:1;
  if(br&&!step) startAtk(e,g,{kind:'slam',dur,hitAt:hit,lock:.5,events:[{t:0,fn:()=>{ const q=f(); g.zones.add({shape:'circle',x:e.pos.x+q.x*2.6,z:e.pos.z+q.z*2.6,r:4.3,delay:W,dmg:dm,owner:e,element:'impact'}); }}]});
  else if(br) startAtk(e,g,{kind:'punch',dur,hitAt:hit,lock:.4,events:[{t:0,fn:()=>g.zones.add({shape:'cone',x:e.pos.x,z:e.pos.z,dir:f(),range:d.range+1.3,half:1.3,delay:W,dmg:dm,owner:e,follow:e,lock:.4})}]});
  else if(step===2) startAtk(e,g,{kind:'stab',dur,hitAt:hit,lock:.45,events:[{t:0,fn:()=>g.zones.add({shape:'cone',x:e.pos.x,z:e.pos.z,dir:f(),range:d.range+2.2,half:.5,delay:W,dmg:dm*1.2,owner:e,follow:e,lock:.45})},{t:W*.6,fn:()=>{ const q=f(); e.lunge={x:q.x*8,z:q.z*8,t:.16}; }}]});
  else startAtk(e,g,{kind:'swing',dur,hitAt:hit,lock:.6,events:[{t:0,fn:()=>g.zones.add({shape:'cone',x:e.pos.x,z:e.pos.z,dir:f(),range:d.range+.7,half:step?1.1:.95,delay:W,dmg:dm,owner:e,follow:e,lock:.6})}]});
  e.anim.atk.side=sd; }
function rangedAttack(e,g){ const d=e.def_, W=d.windup, dur=W+.4;
  startAtk(e,g,{kind:'shoot',dur,hitAt:W/dur,lock:.8,events:[
    {t:0,fn:()=>g.zones.add({shape:'line',x:e.pos.x,z:e.pos.z,dir:{x:Math.sin(e.facing),z:Math.cos(e.facing)},len:20,width:.7,delay:W,dmg:0,owner:e,follow:e,lock:.8})},
    {t:W,fn:()=>{ const P=pv(g); const dx=P.x-e.pos.x,dz=P.z-e.pos.z,l=Math.hypot(dx,dz)||1; const f={x:Math.sin(e.facing),z:Math.cos(e.facing)};
      g.projectiles.add({x:e.pos.x+f.x,y:e.pos.y+1.5,z:e.pos.z+f.z,dx:f.x,dz:f.z,speed:17,dmg:e.dmg,element:d.el||'shadow',from:'enemy'}); }}]}); }

export function updateEnemy(g,e,dt){
  const d=e.def_, P=g.activity?.targetFor?.(e)||pv(g), A=e.anim;
  if(e.dead){ e.deadT+=dt; if(e.anim.rig.clip){ e.anim.dead=true; e.anim.rig.pose2(e.anim,dt); } else e.root.rotation.x=Math.max(-1.5,e.root.rotation.x-dt*4); if(e.deadT>1){e.root.position.y-=dt*.8;} if(e.deadT>2.6){ g.scene.remove(e.root); e.gone=true; } return; }
  if(e.dormant) return;
  // estados alterados
  tickStatus(g,e,dt); if(e.dead)return;
  if(e.invuln>0)e.invuln-=dt; if(A.alert>0)A.alert-=dt; e.poise=Math.max(0,e.poise-8*dt); e.t+=dt; e.cd-=dt;
  const dx=P.x-e.pos.x,dz=P.z-e.pos.z,dist=Math.hypot(dx,dz);
  if(e.boss){ bossBrain(g,e,dt,dist,dx,dz); }
  else switch(e.state){
    case 'idle': { const w=e.wander; w.t-=dt; if(w.t<=0){ w.t=2+Math.random()*3; const a=Math.random()*6.28,r=Math.random()*4; w.x=e.home.x+Math.cos(a)*r; w.z=e.home.z+Math.sin(a)*r; }
      const wx=w.x-e.pos.x,wz=w.z-e.pos.z; if(Math.hypot(wx,wz)>.6){ turn(e,wx,wz,dt,4); move(e,g,wx,wz,d.speed*.35,dt); } else A.walk=0;
      if(dist<(e.aggroR??d.aggro)||e.aggro){ e.aggro=true; e.state='chase'; A.alert=.75; g.alertGroup(e); g.activity?.onAggro?.(e); } break; }
    case 'chase': { if(g.player.buffs.stealth>0&&dist>2.5){ A.walk=0; if(e.hasToken)releaseToken(g,e); break; } turn(e,dx,dz,dt,d.turn||8); const melee=d.range!==undefined;
      if(melee){ if(dist>d.range+.3){ if(!e.hasToken&&dist<9&&g.tokens>=g.maxTokens){ // sin ficha: rodea al jugador
              const tx=-dz*e.orbit,tz=dx*e.orbit; move(e,g,tx+dx*(dist-5)*.15,tz+dz*(dist-5)*.15,d.speed*.7,dt); } else move(e,g,dx,dz,d.speed,dt); }
          else A.walk=0;
          if(e.cd<=0&&dist<d.range+.8&&(e.hasToken||g.tokens<g.maxTokens)){ if(!e.hasToken){e.hasToken=true;g.tokens++;} meleeAttack(e,g); }
          else if(!e.hasToken&&dist<d.range+4&&g.tokens<g.maxTokens&&e.cd<=0){ e.hasToken=true;g.tokens++; } }
      else { const tx=-dz*e.orbit/dist,tz=dx*e.orbit/dist;
        if(dist<d.keepMin) move(e,g,-dx,-dz,d.speed*1.1,dt); else if(dist>d.keepMax) move(e,g,dx,dz,d.speed,dt); else { move(e,g,tx,tz,d.speed*.55,dt); }
        if(e.cd<=0&&dist<d.keepMax+4&&dist>3) rangedAttack(e,g); }
      break; }
    case 'windup': { const k=e.atk; if(e.t<k.lockT) turn(e,dx,dz,dt,d.kind==='brute'?2.5:7); A.walk=0; runAtk(e,k);
      if(e.t>=k.dur){ if(e.chain>0&&dist<d.range+1.5&&!g.player.dead){ e.chain--; e.step++; A.atk=null; meleeAttack(e,g,e.step); break; } e.state='recover'; e.t=0; e.recDur=d.recover*(1+.3*(e.step||0)); A.atk=null; e.cd=d.recover*.8+Math.random()*.8; releaseToken(g,e); if(Math.random()<.5)e.orbit*=-1; } break; }
    case 'recover': A.walk=0; if(e.t>=(e.recDur||.4)){ e.state='chase'; } break;
    case 'stun': A.walk=0; A.stun=true; e.stunT-=dt; if(e.stunT<=0){ e.state='chase'; A.stun=false; e.cd=.5; } break;
  }
  // desplazamiento por retroceso + separación
  e.pos.x+=e.kb.x*dt; e.pos.z+=e.kb.z*dt; const dec=Math.exp(-7*dt); e.kb.x*=dec; e.kb.z*=dec;
  for(const o of g.enemies){ if(o===e||o.dead||o.dormant)continue; const ox=e.pos.x-o.pos.x,oz=e.pos.z-o.pos.z,od=Math.hypot(ox,oz),m=(e.rad+o.rad)*.9; if(od<m&&od>1e-3){ const k=(m-od)*.5; e.pos.x+=ox/od*k; e.pos.z+=oz/od*k; } }
  if(!e.boss||true){ const pd=Math.hypot(e.pos.x-P.x,e.pos.z-P.z),m=e.rad+g.player.rad*.8; if(pd<m&&pd>1e-3){ e.pos.x=P.x+(e.pos.x-P.x)/pd*m; e.pos.z=P.z+(e.pos.z-P.z)/pd*m; } }
  if(e.lunge&&e.lunge.t>0){ e.pos.x+=e.lunge.x*dt; e.pos.z+=e.lunge.z*dt; e.lunge.t-=dt; } collide(g.world,e.pos,e.rad); if(e.arc)e.pos.y+=e.arc; e.root.rotation.y=e.facing; A.mats; pose(A,dt);
}
function runAtk(e,k){ const a=e.anim.atk; if(a)a.t=e.t; for(const ev of k.ev) if(!ev.done&&e.t>=ev.t){ ev.done=true; ev.fn(); } }

// ============ JEFE: Guardián del Eclipse (3 fases) ============
function bossBrain(g,e,dt,dist,dx,dz){
  const d=e.def_, A=e.anim, ph=e.phase||0, spd=d.speed*(1+.18*ph);
  if(e.weak>0){ e.weak-=dt; A.tint=0xffd040; } else if(A.tint===0xffd040)A.tint=0;
  if(e.leap){ const L=e.leap; L.t+=dt; const k=Math.min(1,L.t/L.d), s=k*k*(3-2*k); e.pos.x=L.x0+(L.x1-L.x0)*s; e.pos.z=L.z0+(L.z1-L.z0)*s; e.arc=Math.sin(k*Math.PI)*8; if(k>=1){ e.leap=null; e.arc=0; g.fx.shake=1; g.fx.ring(e.pos,0xff4fa0,9,.7); g.fx.burst({x:e.pos.x,y:e.pos.y+.4,z:e.pos.z},0xffa0d0,40,10,5,.8); e.weak=2.4; } }
  if(e.state==='idle'){ A.walk=0; if(g.activity===null&&g.region>=1&&g.quest&&!g.quest.bossReady(g.region)){ e.hp=e.maxHp; if(Math.hypot(g.player.pos.x-ARENA.x,g.player.pos.z-ARENA.z)<ARENA.r+4&&g.time-(g.sealT||-9)>7){ g.sealT=g.time; g.ui.msg('🔒 SELLADO: completa las misiones principales de la zona'); } return; } if(Math.hypot(e.pos.x-ARENA.x,e.pos.z-ARENA.z)>=0&&Math.hypot(g.player.pos.x-ARENA.x,g.player.pos.z-ARENA.z)<ARENA.r-2){ e.state='intro'; e.t=0; e.phase=0; g.ui.boss(e); g.ui.msg(d.name.toUpperCase()); g.juice?.cinema(v=>v.set(e.pos.x,e.pos.y+e.h*.5,e.pos.z),{dur:2.4,dist:e.h*2.4,h:e.h*.15,ang:-1.2,a0:.4,fov:6}); g.fx.shake=.8; g.fx.ring(e.pos,0xff4fa0,10,.9); } return; }
  // transición de fase
  if(e.state!=='trans'&&e.state!=='intro'&&ph<2&&e.hp/e.maxHp<BOSS_PHASES[ph+1]){ e.state='trans'; e.t=0; e.invuln=2.4; e.phase=ph+1; e.atk=null; A.atk=null; g.zones.cancelOf(e); e.cd=0;
    g.ui.msg('FASE '+(e.phase+1)); g.juice?.cinema(v=>v.set(e.pos.x,e.pos.y+e.h*.45,e.pos.z),{dur:2.3,dist:e.h*2.2,h:e.h*.25,ang:1.3,a0:2.6,fov:9,ts:.45,tsT:.6}); g.fx.shake=1; g.fx.ring(e.pos,0xff4fa0,14,1); g.fx.burst({x:e.pos.x,y:e.pos.y+3,z:e.pos.z},0xff4fa0,70,12,8,1);
    const D=g.player.pos; const l=Math.hypot(D.x-e.pos.x,D.z-e.pos.z); if(l<12){ g.player.vel.x+=(D.x-e.pos.x)/l*18; g.player.vel.z+=(D.z-e.pos.z)/l*18; } }
  turnRate(e,dt,dx,dz);
  const scaleT=1-.12*e.phase;
  switch(e.state){
    case 'intro': A.walk=0; if(e.t>1.8){ e.state='chase'; e.t=0; e.cd=1; } break;
    case 'trans': A.walk=0; e.anim.atk={t:e.t,dur:2.4,hitAt:.5,kind:'slam',side:1}; if(e.t>2.4){ e.anim.atk=null; e.state='chase'; e.t=0; e.cd=.6; if(e.phase>=1) bossSummon(g,e); } break;
    case 'chase': if(dist>5.2) move(e,g,dx,dz,spd,dt); else A.walk=0; if(e.cd<=0) bossPick(g,e,dist,scaleT); break;
    case 'windup': { const k=e.atk; A.walk=0; if(e.t<k.lockT) turn(e,dx,dz,dt,2.8); runAtk(e,k); if(e.t>=k.dur){ e.state='recover'; e.t=0; e.recDur=(.9-.2*e.phase)+.2; e.anim.atk=null; } break; }
    case 'dash': { e.dashT-=dt; e.pos.x+=e.dashDir.x*70*dt; e.pos.z+=e.dashDir.z*70*dt; if(e.dashT<=0){ if(e.cdash>0){ e.cdash--; e.state='dwait'; e.t=0; g.zones.add({shape:'line',x:e.pos.x,z:e.pos.z,dir:{x:dx/(dist||1),z:dz/(dist||1)},len:24,width:4,delay:.6,dmg:e.dmg*1.1,owner:e}); } else { e.state='recover'; e.t=0; e.recDur=1.1; if(e.def_.kitX)e.weak=2; } } break; }
    case 'dwait': A.walk=0; if(e.t<.35)turn(e,dx,dz,dt,6); A.atk={t:e.t,dur:.9,hitAt:.65,kind:'stab',side:1}; if(e.t>=.6){ e.dashDir={x:Math.sin(e.facing),z:Math.cos(e.facing)}; e.dashT=.3; e.state='dash'; A.atk=null; } break;
    case 'recover': A.walk=0; if(e.t>=e.recDur){ e.state='chase'; e.cd=0; } break;
  }
  e.pos.x=clamp(e.pos.x,ARENA.x-ARENA.r-4,ARENA.x+ARENA.r+4); e.pos.z=clamp(e.pos.z,ARENA.z-ARENA.r-4,ARENA.z+ARENA.r+4);
}
const turnRate=(e,dt,dx,dz)=>{ if(e.state==='chase'||e.state==='recover'||e.state==='intro') turn(e,dx,dz,dt,2.2+e.phase*.4); };
function bossPick(g,e,dist,sc){
  const ph=e.phase, opts=[], d=e.def_; const P=pv(g);
  const kit=e.def_.kit, close=dist<10; let allow=[]; if(d.kitX)allow.push(...kit[ph]); else for(let i=0;i<=ph;i++)allow.push(...kit[i]);
  for(const k of allow){ const melee=k==='cleave'||k==='slam'; if(k==='summon'){ if(g.minions()<3)opts.push(k); } else if(d.kitX){ if((k==='claw3'&&dist>13)||(k==='leap'&&dist<6))continue; opts.push(k); } else if(melee===close||!melee&&true) opts.push(k); }
  if(!opts.length)opts.push(...allow);
  let pick; do{ pick=opts[Math.floor(Math.random()*opts.length)]; }while(pick===e.lastAtk&&opts.length>1&&Math.random()<.8);
  if(e.force){ pick=e.force; e.force=null; } e.lastAtk=pick; const D=e.dmg, f=()=>({x:Math.sin(e.facing),z:Math.cos(e.facing)});
  const S={
    cleave:()=>({kind:'swing',dur:1.3*sc,hitAt:.72,lock:.7,events:[{t:0,fn:()=>g.zones.add({shape:'cone',x:e.pos.x,z:e.pos.z,dir:f(),range:8.5,half:1.15,delay:1.3*sc*.72,dmg:D,owner:e,follow:e,lock:.7})}]}),
    slam:()=>({kind:'slam',dur:1.7*sc,hitAt:.75,lock:.3,events:[{t:0,fn:()=>g.zones.add({shape:'circle',x:e.pos.x,z:e.pos.z,r:9,delay:1.7*sc*.75,dmg:D*1.2,owner:e,element:'impact',follow:e,lock:.9})},{t:1.7*sc*.75,fn:()=>{g.fx.shake=1;}}]}),
    charge:()=>({kind:'slam',dur:1.5*sc,hitAt:.7,lock:.55,events:[{t:0,fn:()=>g.zones.add({shape:'line',x:e.pos.x,z:e.pos.z,dir:f(),len:26,width:4.5,delay:1.5*sc*.7,dmg:D*1.3,owner:e,follow:e,lock:.7})},
      {t:1.5*sc*.7,fn:()=>{ e.dashDir=f(); e.dashT=.34; e.state='dash'; e.anim.atk=null; }}]}),
    barrage:()=>{ const n=5+ph*2,ev=[]; ev.push({t:.35,fn:()=>{ const Q=pv(g); for(let i=0;i<n;i++){ const a=Math.random()*6.28,r=i?3+Math.random()*7:0; g.zones.add({shape:'circle',x:Q.x+Math.cos(a)*r,z:Q.z+Math.sin(a)*r,r:3,delay:1.3*sc,dmg:D*.8,owner:e,element:'shadow'}); } }}); return {kind:'cast',dur:1.3*sc,hitAt:.3,events:ev}; },
    ring:()=>({kind:'slam',dur:1.5*sc,hitAt:.5,events:[{t:.75*sc,fn:()=>{ const n=16,off=Math.random()*6; for(let i=0;i<n;i++){ const a=off+i/n*6.283; g.projectiles.add({x:e.pos.x,y:e.pos.y+1.4,z:e.pos.z,dx:Math.cos(a),dz:Math.sin(a),speed:11,dmg:D*.5,element:d.el||'shadow',from:'enemy',life:4,size:1.4}); } g.fx.ring(e.pos,0x7a4ac0,5,.5); }}]}),
    /* ---- repertorio del jefe final (kitX): fase 1 depredador, fase 2 tejedor, fase 3 primigenia ---- */
    claw3:()=>{ const W=.55*sc,sw=(a,dl,side,dm,rg=9.5,hf=1.05)=>({t:a,fn:()=>{ e.anim.atk&&(e.anim.atk.side=side,e.anim.atk.kind='swing'); g.zones.add({shape:'cone',x:e.pos.x,z:e.pos.z,dir:f(),range:rg,half:hf,delay:dl,dmg:dm,owner:e,follow:e,lock:.6}); }});
      return {kind:'swing',dur:3*sc,hitAt:.2,lock:.3,events:[sw(0,W,1,D),sw(.9*sc,W*.8,-1,D),{t:1.7*sc,fn:()=>{ e.anim.atk&&(e.anim.atk.kind='stab',e.anim.atk.side=1); const q=f(); e.lunge={x:q.x*16,z:q.z*16,t:.3}; g.zones.add({shape:'cone',x:e.pos.x,z:e.pos.z,dir:q,range:14,half:.42,delay:W*.9,dmg:D*1.35,owner:e,follow:e,lock:.5}); }}]}; },
    leap:()=>({kind:'slam',dur:2.6*sc,hitAt:.7,lock:0,events:[{t:0,fn:()=>{ const Q=pv(g); g.zones.add({shape:'circle',x:Q.x,z:Q.z,r:6,delay:1.5*sc,dmg:D*1.5,owner:e,element:'impact'}); e.leapTo={x:Q.x,z:Q.z}; }},{t:.5*sc,fn:()=>{ g.fx.burst({x:e.pos.x,y:e.pos.y+1,z:e.pos.z},0xff4fa0,30,9,6,.6); e.leap={x0:e.pos.x,z0:e.pos.z,x1:e.leapTo.x,z1:e.leapTo.z,t:0,d:.95*sc}; }}]}),
    spores:()=>{ const ev=[],sp=[]; ev.push({t:0,fn:()=>{ const Q=pv(g); for(let i=0;i<4;i++){ const a=i*1.571+Math.random(),r=i?4+Math.random()*4:0; sp.push([Q.x+Math.cos(a)*r,Q.z+Math.sin(a)*r]); } }});
      for(let w=0;w<3;w++)ev.push({t:.15+w*1.1,fn:()=>{ for(const [x,z] of sp){ g.zones.add({shape:'circle',x,z,r:3.4,delay:w?.9:1.3,dmg:D*.5,owner:e,element:'arcane'}); g.fx.ring({x,z},0x9bff7a,3,.5); } }}); return {kind:'cast',dur:3.6*sc,hitAt:.25,events:ev}; },
    webline:()=>{ const ln=(a,dl)=>g.zones.add({shape:'line',x:e.pos.x,z:e.pos.z,dir:{x:Math.sin(e.facing+a),z:Math.cos(e.facing+a)},len:28,width:2.6,delay:dl,dmg:D*.95,owner:e}); return {kind:'cast',dur:3*sc,hitAt:.3,events:[{t:0,fn:()=>{ for(const a of[-.5,0,.5])ln(a,1.2); }},{t:1.3*sc,fn:()=>{ for(const a of[-.25,.25,-.75,.75])ln(a,1); }}]}; },
    spiral:()=>{ const ev=[],off=Math.random()*6; for(let i=0;i<44;i++)ev.push({t:.4+i*.075,fn:()=>{ for(let arm=0;arm<2;arm++){ const a=off+i*.5+arm*Math.PI; g.projectiles.add({x:e.pos.x,y:e.pos.y+1.6,z:e.pos.z,dx:Math.cos(a),dz:Math.sin(a),speed:9.5,dmg:D*.45,element:d.el||'shadow',from:'enemy',life:5,size:1.2}); } if(i%6===0)g.fx.ring(e.pos,0x7a4ac0,3,.3); }}); return {kind:'cast',dur:4.2,hitAt:.1,events:ev}; },
    blink:()=>({kind:'cast',dur:3*sc,hitAt:.2,events:[{t:0,fn:()=>{ g.fx.ring(e.pos,0xc07bff,5,.5); const Q=pv(g); const b=g.player.facing||0; e.blinkTo={x:Q.x-Math.sin(b)*5.5,z:Q.z-Math.cos(b)*5.5}; g.zones.add({shape:'circle',x:e.blinkTo.x,z:e.blinkTo.z,r:1.5,delay:.7,dmg:0,owner:e}); }},
      {t:.7*sc,fn:()=>{ g.fx.burst({x:e.pos.x,y:e.pos.y+2,z:e.pos.z},0xc07bff,40,9,6,.6); e.pos.x=e.blinkTo.x; e.pos.z=e.blinkTo.z; e.facing=Math.atan2(g.player.pos.x-e.pos.x,g.player.pos.z-e.pos.z); g.fx.ring(e.pos,0xc07bff,5,.4); }},
      ...[0,1,2].map(i=>({t:(1.0+i*.55)*sc,fn:()=>{ e.anim.atk&&(e.anim.atk.side=i%2?-1:1); g.zones.add({shape:'cone',x:e.pos.x,z:e.pos.z,dir:{x:Math.sin(e.facing),z:Math.cos(e.facing)},range:9,half:1.1,delay:.4*sc,dmg:D*.9,owner:e,follow:e,lock:.5}); }}))]}),
    spokes:()=>{ const ring=(off,dl)=>{ for(let i=0;i<6;i++){ const a=off+i*1.0472; g.zones.add({shape:'line',x:e.pos.x,z:e.pos.z,dir:{x:Math.sin(a),z:Math.cos(a)},len:34,width:3.4,delay:dl,dmg:D*1.1,owner:e}); } g.fx.ring(e.pos,0xff4fa0,8,.5); }; const o=Math.random()*6; return {kind:'slam',dur:3.4*sc,hitAt:.45,events:[{t:0,fn:()=>ring(o,1.5)},{t:1.6*sc,fn:()=>ring(o+.5236,1.2)}]}; },
    dashchain:()=>({kind:'stab',dur:1.4*sc,hitAt:.9,lock:.8,events:[{t:0,fn:()=>{ g.zones.add({shape:'line',x:e.pos.x,z:e.pos.z,dir:f(),len:24,width:4,delay:.9*sc,dmg:D*1.1,owner:e,follow:e,lock:.7}); }},{t:.9*sc,fn:()=>{ e.cdash=2; e.dashDir=f(); e.dashT=.3; e.state='dash'; e.anim.atk=null; }}]}),
    summon:()=>({kind:'slam',dur:2,hitAt:.5,events:[{t:.9,fn:()=>bossSummon(g,e)}]}),
    meteors:()=>{ const ev=[]; for(let i=0;i<9;i++) ev.push({t:.4+i*.32,fn:()=>{ const Q=pv(g),V=g.player.vel; g.zones.add({shape:'circle',x:Q.x+V.x*.7+(Math.random()-.5)*3,z:Q.z+V.z*.7+(Math.random()-.5)*3,r:2.8,delay:1.05,dmg:D*.9,owner:e,element:d.el||'fire'}); }}); return {kind:'cast',dur:3.6,hitAt:.2,events:ev}; },
  }[pick]();
  startAtk(e,g,S);
}
function bossSummon(g,e){ const n=Math.min(2,4-g.minions()); for(let i=0;i<n;i++){ const a=Math.random()*6.28, x=e.pos.x+Math.cos(a)*6,z=e.pos.z+Math.sin(a)*6; const m=spawnEnemy(g,e.def_.minion||'grunt',x,z,Math.max(1,e.level-1),'boss'); m.aggro=true; m.state='chase'; m.minion=true; g.fx.ring({x,z},0xc07bff,2,.5); } }
