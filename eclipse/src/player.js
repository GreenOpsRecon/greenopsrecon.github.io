import * as THREE from '../vendor/three.module.min.js';
import {playerStats, xpFor, MAX_LVL, ELEMENTS, angDiff, clamp} from './data.js';
import {buildHumanoid, pose, newAnim} from './actors.js';
import {collide, H} from './world.js';
import {dealToEnemy, enemiesIn, inCone, nearestEnemy, stun} from './combat.js';

const COMBO=[{dur:.36,hit:.4,mult:1,range:3.6,kb:5,side:1},{dur:.36,hit:.4,mult:1.15,range:3.6,kb:5,side:-1},{dur:.55,hit:.48,mult:1.9,range:4.2,kb:11,side:1}];
const RUN=8.2, DODGE_CD=.65;
// Habilidades (Guerrero provisional; en Fase 2 pasan a ser datos por clase)
export const SKILLS=[
  {key:'1',name:'Tajo Ígneo',icon:'🔥',cost:20,cd:3,el:'fire',fn(g,P){ const d=P.aim(); P.cast('cast',.35); g.projectiles.add({x:P.pos.x+d.x,y:P.pos.y+1.3,z:P.pos.z+d.z,dx:d.x,dz:d.z,speed:22,mult:2.3,element:'fire',from:'player',pierce:true,r:1.3,life:.6,size:2.2}); g.fx.slash(P.pos,d,0xff6a2a,3.6,.25); }},
  {key:'2',name:'Embate Sísmico',icon:'💥',cost:25,cd:8,el:'impact',fn(g,P){ P.cast('slam',.6); g.later(.25,()=>{ if(P.dead)return; g.fx.ring(P.pos,0xffb35a,6,.5); g.fx.shake=.6; g.fx.burst(P.pos,0xffb35a,30,8,4,.6);
      enemiesIn(g,e=>{ if(Math.hypot(e.pos.x-P.pos.x,e.pos.z-P.pos.z)<6+e.rad){ const dx=e.pos.x-P.pos.x,dz=e.pos.z-P.pos.z,l=Math.hypot(dx,dz)||1; dealToEnemy(g,e,{mult:2,element:'impact',stun:1.6,kb:{x:dx/l,z:dz/l,f:10}}); } }); }); }},
  {key:'3',name:'Cadena de Rayo',icon:'⚡',cost:25,cd:5,el:'lightning',fn(g,P){ const d=P.aim(); P.cast('cast',.3); let cur=nearestEnemy(g,P.pos,16,d,1.2)||nearestEnemy(g,P.pos,10); if(!cur){ g.fx.bolt({x:P.pos.x,y:P.pos.y+1.5,z:P.pos.z},{x:P.pos.x+d.x*10,y:P.pos.y+1.5,z:P.pos.z+d.z*10},0xffe45a); return; }
      const hit=new Set(); let from={x:P.pos.x,y:P.pos.y+1.5,z:P.pos.z};
      for(let i=0;i<5&&cur;i++){ hit.add(cur); const to={x:cur.pos.x,y:cur.pos.y+cur.h*.6,z:cur.pos.z}; g.fx.bolt(from,to,0xffe45a); dealToEnemy(g,cur,{mult:1.7,element:'lightning'}); from=to;
        let nx=null,bd=8; enemiesIn(g,e=>{ if(hit.has(e))return; const dd=Math.hypot(e.pos.x-cur.pos.x,e.pos.z-cur.pos.z); if(dd<bd){bd=dd;nx=e;} }); cur=nx; } }},
  {key:'4',name:'Égida Arcana',icon:'🛡',cost:30,cd:14,el:'arcane',fn(g,P){ P.cast('cast',.3); P.barrier=5; P.heal(P.stats.maxHp*.15); g.fx.ring(P.pos,0xc07bff,3.5,.5); g.fx.burst({x:P.pos.x,y:P.pos.y+1,z:P.pos.z},0xc07bff,24,3,3,.7); }},
];
export class Player {
  constructor(g){
    this.g=g; this.h=buildHumanoid({color:0x2f5fa8,accent:0xffd36a,hair:0xe6e4ff,weapon:'sword',cape:true}); g.scene.add(this.h.root); // PLACEHOLDER
    this.anim=newAnim(this.h); this.pos=this.h.root.position; this.rad=.5; this.hh=2;
    const bm=new THREE.Mesh(new THREE.SphereGeometry(1.4,20,14),new THREE.MeshBasicMaterial({color:0xc07bff,transparent:true,opacity:.25,depthWrite:false,blending:THREE.AdditiveBlending})); bm.position.y=1.1; bm.visible=false; this.h.root.add(bm); this.bubble=bm;
    this.level=1; this.xp=0; this.reset(true);
  }
  reset(first){ this.stats=playerStats(this.level); this.hp=this.stats.maxHp; this.en=this.stats.maxEn; this.ult=first?0:this.ult*0; this.pos.set(0,0,3); this.pos.y=H(0,3);
    this.vel={x:0,z:0}; this.facing=Math.PI; this.state='free'; this.dead=false; this.cds=[0,0,0,0]; this.barrier=0; this.iframes=0; this.dodgeCd=0; this.combo=-1; this.comboT=0; this.atkT=0; this.hitDone=false; this.buf=false; this.holdT=0; this.chargeT=0; this.stag=0; this.stateT=0; this.lock=0; this.h.root.rotation.set(0,0,0); this.h.root.visible=true; }
  aim(){ const g=this.g, f=g.input.fwd; const t=nearestEnemy(g,this.pos,14,f,1.0); let d=f; if(t){ const dx=t.pos.x-this.pos.x,dz=t.pos.z-this.pos.z,l=Math.hypot(dx,dz)||1; d={x:dx/l,z:dz/l}; } this.facing=Math.atan2(d.x,d.z); return d; }
  dir(){ return {x:Math.sin(this.facing),z:Math.cos(this.facing)}; }
  cast(kind,t){ this.state='cast'; this.stateT=0; this.stateDur=t; this.anim.atk={t:0,dur:t,hitAt:.3,kind,side:1}; }
  heal(n){ this.hp=Math.min(this.stats.maxHp,this.hp+n); this.g.ui.float(this.pos,'+'+Math.round(n),'heal',2); }
  gainXp(n){ if(this.level>=MAX_LVL)return; this.xp+=n; while(this.xp>=xpFor(this.level)&&this.level<MAX_LVL){ this.xp-=xpFor(this.level); this.level++; const old=this.stats; this.stats=playerStats(this.level); this.hp=this.stats.maxHp; this.en=this.stats.maxEn;
      this.g.ui.msg('¡NIVEL '+this.level+'!'); this.g.fx.ring(this.pos,0xffd36a,6,.8); this.g.fx.burst({x:this.pos.x,y:this.pos.y+1,z:this.pos.z},0xffd36a,40,6,6,1); } }
  hurt(dmg,src,el='physical'){
    if(this.dead)return false;
    if(this.iframes>0){ if(this.g.time-(this._dt||0)>.4){this._dt=this.g.time;this.en=Math.min(this.stats.maxEn,this.en+6);this.g.ui.float(this.pos,'ESQUIVA','react',2);} return false; }
    let d=dmg*100/(100+this.stats.armor)*(this.barrier>0?.5:1); d=Math.max(1,d);
    this.hp-=d; this.ult=Math.min(100,this.ult+d*.12); this.anim.flash=.15; this.anim.hurtT=.2; this.g.ui.float(this.pos,Math.round(d),'pdmg',2); this.g.ui.hurt();
    this.g.fx.shake=Math.max(this.g.fx.shake,Math.min(.8,d/40)); this.g.fx.burst({x:this.pos.x,y:this.pos.y+1.2,z:this.pos.z},0xff5060,10,4,3,.4); this.g.fx.hitstop=Math.max(this.g.fx.hitstop,.04);
    if(src&&src.x!==undefined){ const dx=this.pos.x-src.x,dz=this.pos.z-src.z,l=Math.hypot(dx,dz)||1; this.vel.x+=dx/l*4; this.vel.z+=dz/l*4; }
    if(d>this.stats.maxHp*.08&&this.state!=='dodge'){ this.state='free'; this.anim.atk=null; this.stag=.22; this.combo=-1; this.chargeT=0; }
    if(this.hp<=0) this.die(); return true;
  }
  die(){ this.dead=true; this.state='dead'; this.hp=0; this.anim.atk=null; this.g.onPlayerDeath(); }
  update(dt){
    const g=this.g, I=g.input, P=this; P.anim.stun=false; if(P.dead){ P.h.root.rotation.x=Math.min(1.5,P.h.root.rotation.x+dt*3); return; }
    P.en=Math.min(P.stats.maxEn,P.en+6*dt); P.hp=Math.min(P.stats.maxHp,P.hp+.4*dt);
    for(let i=0;i<4;i++)P.cds[i]=Math.max(0,P.cds[i]-dt); P.dodgeCd-=dt; P.iframes-=dt; P.stag-=dt; P.comboT-=dt; P.barrier=Math.max(0,P.barrier-dt); P.bubble.visible=P.barrier>0; if(P.bubble.visible)P.bubble.material.opacity=.15+.1*Math.sin(g.time*8);
    P.stateT+=dt; const mv=I.moveVec(); let speedMul=1;
    // ---- entrada ----
    const canAct=P.state==='free'||(P.state==='attack'&&P.anim.atk&&P.anim.atk.t>P.anim.atk.dur*P.anim.atk.hitAt)||P.state==='charge';
    if(P.stag<=0){
      if(I.hit('Space')&&P.dodgeCd<=0&&P.state!=='dodge'&&P.state!=='cast'){ P.startDodge(mv); }
      else if(canAct||P.state==='cast'&&P.stateT>P.stateDur*.7){
        if(I.hit('KeyQ')&&P.ult>=100){ P.ultimate(); }
        else for(let i=0;i<4;i++) if(I.hit('Digit'+(i+1))&&P.cds[i]<=0&&P.en>=SKILLS[i].cost){ P.en-=SKILLS[i].cost; P.cds[i]=SKILLS[i].cd; SKILLS[i].fn(g,P); P.g.ui.pulse(i); break; }
      }
      if(I.attackPressed&&(P.state==='free'||P.state==='attack'||P.state==='charge')){ if(P.state==='free'||P.state==='charge') P.startAttack(); else P.buf=true; P.holdT=0; }
      if(I.attackDown) P.holdT+=dt; else P.holdT=0;
    }
    // ---- estados ----
    if(P.state==='free'){
      if(P.holdT>.3&&I.attackDown){ P.state='charge'; P.chargeT=0; }
    }
    if(P.state==='charge'){ P.chargeT=Math.min(1,P.chargeT+dt/.8); speedMul=.4; if(P.chargeT>.5&&Math.random()<.5)g.fx.burst({x:P.pos.x,y:P.pos.y+1.5,z:P.pos.z},0xffe9a0,1,2,2,.4);
      if(!I.attackDown){ if(P.chargeT>=.55) P.startSpin(); else P.state='free'; P.chargeT=0; } }
    if(P.state==='attack'){ const k=P.anim.atk; k.t+=dt; speedMul=.25; const c=COMBO[P.combo];
      if(!P.hitDone&&k.t>=k.dur*k.hitAt){ P.hitDone=true; P.meleeHit(c); }
      if(k.t>=k.dur){ P.anim.atk=null; if(P.buf){P.buf=false;P.startAttack();} else {P.state='free'; P.comboT=.45;} } }
    if(P.state==='spin'){ const k=P.anim.atk; k.t+=dt; speedMul=.3; if(!P.hitDone&&k.t>=k.dur*k.hitAt){ P.hitDone=true; P.spinHit(); } if(k.t>=k.dur){P.anim.atk=null;P.state='free';} }
    if(P.state==='cast'){ const k=P.anim.atk; if(k)k.t+=dt; speedMul=.35; if(P.stateT>=P.stateDur){P.state='free';P.anim.atk=null;} }
    if(P.state==='dodge'){ if(P.stateT>=.22){P.state='free';} }
    // ---- movimiento ----
    let tx=0,tz=0;
    if(P.state==='dodge'){ tx=P.dodgeDir.x*26; tz=P.dodgeDir.z*26; P.vel.x=tx; P.vel.z=tz; if(Math.random()<.7)g.fx.burst({x:P.pos.x,y:P.pos.y+1,z:P.pos.z},0x8fd8ff,2,1,.5,.35); }
    else { if(mv&&P.stag<=0&&P.state!=='dead'){ tx=mv.x*RUN*speedMul; tz=mv.z*RUN*speedMul; }
      const a=Math.min(1,dt*(mv?14:10)); P.vel.x+=(tx-P.vel.x)*a; P.vel.z+=(tz-P.vel.z)*a; }
    P.pos.x+=P.vel.x*dt; P.pos.z+=P.vel.z*dt; collide(g.world,P.pos,P.rad);
    // orientación
    const sp=Math.hypot(P.vel.x,P.vel.z);
    if(P.state==='free'&&mv&&P.stag<=0){ P.facing=Math.atan2(P.vel.x,P.vel.z); }
    const cur=P.h.root.rotation.y, tgt=P.facing; P.h.root.rotation.y=cur+angDiff(cur,tgt)*Math.min(1,dt*16);
    P.anim.walk=Math.min(1,sp/RUN)*(P.state==='dodge'?0:1); pose(P.anim,dt);
    if(P.state==='charge'){ P.h.rig.armR.rotation.x=-2.4; P.h.rig.body.rotation.x=.15; }
    if(P.state==='dodge'){ P.h.rig.body.rotation.x=.7; }
  }
  startAttack(){ const P=this; P.combo=P.comboT>0&&P.combo>=0?(P.combo+1)%3:0; const c=COMBO[P.combo];
    P.state='attack'; P.buf=false; P.hitDone=false; P.anim.atk={t:0,dur:c.dur,hitAt:c.hit,kind:'swing',side:c.side}; const d=P.aim(); P.vel.x+=d.x*9; P.vel.z+=d.z*9; }
  meleeHit(c){ const g=this.g,P=this,d=P.dir(); const org={x:P.pos.x,z:P.pos.z}; let hit=0;
    g.fx.slash({x:P.pos.x,y:P.pos.y,z:P.pos.z},d,P.combo===2?0xffd36a:0xcfe4ff,c.range*.85,.22,1.1); if(P.combo===2)g.fx.shake=Math.max(g.fx.shake,.3);
    enemiesIn(g,e=>{ if(inCone(org,d,c.range+e.rad,1.15,e.pos,0)){ hit++; dealToEnemy(g,e,{mult:c.mult,element:'physical',kb:{x:d.x,z:d.z,f:c.kb},poise:P.combo===2?e.def_.poiseMax*.5:undefined,energy:2.5}); } });
    if(hit) g.fx.hitstop=Math.max(g.fx.hitstop,.05); }
  startSpin(){ const P=this; P.state='spin'; P.hitDone=false; P.anim.atk={t:0,dur:.6,hitAt:.45,kind:'spin',side:1}; P.vel.x*=.2;P.vel.z*=.2; }
  spinHit(){ const g=this.g,P=this; g.fx.ring(P.pos,0xffe9a0,5,.45); g.fx.slash(P.pos,{x:1,z:0},0xffe9a0,4.8,.3,1); g.fx.slash(P.pos,{x:-1,z:0},0xffe9a0,4.8,.3,1); g.fx.shake=.5; g.fx.burst({x:P.pos.x,y:P.pos.y+.5,z:P.pos.z},0xffe9a0,26,7,3,.5);
    enemiesIn(g,e=>{ const dx=e.pos.x-P.pos.x,dz=e.pos.z-P.pos.z,l=Math.hypot(dx,dz)||1; if(l<4.8+e.rad) dealToEnemy(g,e,{mult:2.9,element:'impact',kb:{x:dx/l,z:dz/l,f:12},poise:e.def_.poiseMax*.8,energy:5}); }); }
  startDodge(mv){ const P=this; P.state='dodge'; P.stateT=0; P.iframes=.3; P.dodgeCd=DODGE_CD; P.anim.atk=null; P.combo=-1; P.chargeT=0; P.buf=false;
    const d=mv||{x:-Math.sin(P.facing),z:-Math.cos(P.facing)}; P.dodgeDir=d; if(mv)P.facing=Math.atan2(d.x,d.z); P.g.ui.pulse(5); P.g.fx.ring(P.pos,0x8fd8ff,1.5,.25); }
  ultimate(){ const g=this.g,P=this; P.ult=0; P.cast('slam',.8); P.iframes=Math.max(P.iframes,.9);
    g.later(.45,()=>{ if(P.dead)return; g.fx.ring(P.pos,0xc07bff,12,.9); g.fx.ring(P.pos,0xffffff,8,.6); g.fx.shake=1; g.fx.burst({x:P.pos.x,y:P.pos.y+1,z:P.pos.z},0xc07bff,90,14,8,1.1); g.ui.flash();
      enemiesIn(g,e=>{ const dx=e.pos.x-P.pos.x,dz=e.pos.z-P.pos.z,l=Math.hypot(dx,dz)||1; if(l<12+e.rad) dealToEnemy(g,e,{mult:7,element:'arcane',noUlt:true,stun:2.2,kb:{x:dx/l,z:dz/l,f:14}}); }); }); }
}
