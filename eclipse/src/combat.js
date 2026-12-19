import * as THREE from '../vendor/three.module.min.js';
import {ELEMENTS, enemyScale, clamp, angDiff} from './data.js?v=51';
import {H} from './world.js?v=51';
// Sistema de daño, zonas de peligro telegrafiadas y proyectiles.
const hex=c=>'#'+c.toString(16).padStart(6,'0');

// Daño del jugador (o sus aliados: spec.ally) a un enemigo. spec:{mult,element,poise,kb,stun,crit,noCrit,noReact,noUlt,bleed,ally,energy}
export function dealToEnemy(g,e,spec){
  if(e.dead||e.invuln>0) return 0; const P=g.player, st=P.stats, m=P.mods, el=spec.element||'physical', S=e.status, B=P.buffs, ally=spec.ally;
  let amount=st.atk*(1+(B.dmg?B.dmg.m:0))*(spec.mult||1)*(.92+Math.random()*.16)*(e.weak>0?1.4:1);
  const crit=!!spec.crit||(!spec.noCrit&&Math.random()<st.crit); if(crit) amount*=st.critMult;
  const note=(t,c)=>{ g.ui.float(e.pos,t,'react',e.h+.5); if(c)g.fx.ring(e.pos,c,3,.4); };
  if(!ally&&B.stealth>0){ amount*=2; B.stealth=0; note('EMBOSCADA',0x7affc8); }
  if(!ally&&P.cls.backstab){ const dx=P.pos.x-e.pos.x,dz=P.pos.z-e.pos.z,l=Math.hypot(dx,dz)||1; if((dx*Math.sin(e.facing)+dz*Math.cos(e.facing))/l<-.3){ amount*=1+P.cls.backstab+m.backstab; if(!e._bs||g.time-e._bs>.6){e._bs=g.time;note('ESPALDA');} } }
  amount*=1+m['el_'+el]; if(!ally&&!spec.noLegend&&P.legends.includes('glacial')&&S.chill>0)amount*=1.25;
  const res=e.def_.resist[el]??1; amount*=res; const tag=res>1.1?'weak':res<.9?'resist':'';
  if(S.vuln>0) amount*=1.2;
  // reacciones elementales
  const canStun=!e.def_.superArmor&&!e.boss, stunE=t=>{ if(canStun){ stun(e,t*(1+m.stun)); interrupt(g,e); } };
  if(el==='fire'&&S.chill>0){ amount*=1.4; S.chill=0; note('DERRETIR',0xff9a40); }
  else if(el==='impact'&&S.chill>0){ amount*=1.5; S.chill=0; note('QUEBRAR',0x9fe8ff); }
  else if(el==='lightning'&&S.burn>0&&!spec.noReact){ S.burn=0; note('SOBRECARGA',0xffc040); g.fx.burst({x:e.pos.x,y:e.pos.y+1,z:e.pos.z},0xffc040,30,8,4,.5);
    enemiesIn(g,o=>{ if(o!==e&&Math.hypot(o.pos.x-e.pos.x,o.pos.z-e.pos.z)<4.5) dealToEnemy(g,o,{mult:.9,element:'fire',noReact:true,noUlt:true,ally:true,energy:0}); }); }
  else if(el==='lightning'&&S.chill>0){ S.chill=0; note('ELECTROCUTAR',0xfff27a); stunE(1.2); }
  else if(el==='arcane'&&S.curse>0){ amount*=1.5; S.curse=0; note('VACÍO',0xd8a0ff); stunE(.8); }
  amount*=100/(100+e.def_.def*(1+.1*(e.level-1)));
  applyHit(g,e,amount,el,crit,tag);
  // estados
  if(el==='fire'){ S.burn=3; S.burnDps=st.atk*.18*(1+m.burn); } else if(el==='ice'){ S.chill=3.5*(1+m.chill); }
  else if(el==='lightning'){ S.shock=3; if(Math.random()<.3) stunE(.5); } else if(el==='arcane'){ S.vuln=4; }
  else if(el==='shadow'){ S.curse=5*(1+m.curse); } else if(el==='physical'&&(crit||spec.bleed)){ S.bleed=4; S.bleedDps=st.atk*.14*(1+m.bleed); }
  // poise / reacción al golpe
  const pz=(spec.poise??amount*.6)*(el==='impact'?1.8:1); e.poise+=pz; const sd=spec.stun?spec.stun*(1+m.stun):0;
  if(sd||e.poise>=e.def_.poiseMax){ if(!e.boss){ stun(e,sd||1.2); interrupt(g,e); } e.poise=0; if(!e.boss)g.fx.ring(e.pos,0xffffff,2,.3); }
  else if(!e.def_.superArmor&&e.state!=='stun'&&e.state!=='dead'&&!e.boss&&amount>e.maxHp*.04){ e.state='recover'; e.t=0; e.recDur=.35; e.atk=null; e.anim.atk=null; interrupt(g,e); }
  if(spec.kb&&!e.boss){ const f=(spec.kb.f||4)*(e.def_.superArmor?.3:1); e.kb.x+=spec.kb.x*f; e.kb.z+=spec.kb.z*f; }
  e.anim.flash=.12; e.anim.hurtT=.18; g.alertGroup(e);
  if(!ally){ if(!spec.noUlt)P.ult=Math.min(100,P.ult+amount*.07*(1+m.ultCharge)); P.en=Math.min(P.stats.maxEn,P.en+(spec.energy??1.5)*(P.cls.id==='monk'?2:1));
    const ls=m.ls+(B.ls?B.ls.m:0); if(ls>0)P.hp=Math.min(st.maxHp,P.hp+amount*ls); }
  if(!ally&&!spec.noLegend&&P.legends.length&&!e.dead)legendHit(g,e,crit);
  g.fx.burst({x:e.pos.x,y:e.pos.y+e.h*.6,z:e.pos.z},ELEMENTS[el].color,crit?18:9,5,3,.4);
  if(crit){g.fx.shake=Math.max(g.fx.shake,.25);} g.fx.hitstop=Math.max(g.fx.hitstop,crit?.07:.035); g.sfx?.play(crit?'crit':'hit');
  return amount;
}
// efectos de armas legendarias
function legendHit(g,e,crit){ const P=g.player,L=P.legends,r=Math.random,at={x:e.pos.x,z:e.pos.z},sub={noLegend:true,ally:true,noUlt:true,energy:0};
  if(L.includes('inferno')&&r()<.15){ g.fx.ring(at,0xff6a2a,3.5,.4); g.fx.burst({x:at.x,y:e.pos.y+1,z:at.z},0xff6a2a,18,6,4,.5); enemiesIn(g,o=>{ if(Math.hypot(o.pos.x-at.x,o.pos.z-at.z)<3.5+o.rad)dealToEnemy(g,o,{...sub,mult:.8,element:'fire'}); }); }
  if(L.includes('tormenta')&&crit){ let n=0; enemiesIn(g,o=>{ if(n<2&&o!==e&&Math.hypot(o.pos.x-at.x,o.pos.z-at.z)<8){ n++; g.fx.bolt({x:at.x,y:e.pos.y+1.2,z:at.z},{x:o.pos.x,y:o.pos.y+1.2,z:o.pos.z},0xfff27a); dealToEnemy(g,o,{...sub,mult:.9,element:'lightning'}); } }); }
  if(L.includes('vampiro')&&crit&&g.time-(P._vt||-9)>.3){ P._vt=g.time; P.heal(P.stats.maxHp*.04); }
  if(L.includes('glacial')&&r()<.2)e.status.chill=3.5;
  if(L.includes('vacio')&&r()<.12){ g.fx.ring(at,0x7a4ac0,4,.5); enemiesIn(g,o=>{ if(Math.hypot(o.pos.x-at.x,o.pos.z-at.z)<4+o.rad)dealToEnemy(g,o,{...sub,mult:.9,element:'shadow'}); }); } }
export function applyHit(g,e,amount,el,crit,tag){
  e.hp-=amount; e.aggro=true; g.ui.float(e.pos,Math.round(amount),(crit?'crit ':'')+(tag||'')+' '+el,e.h,crit);
  if(e.hp<=0&&!e.dead) g.killEnemy(e);
}
export function interrupt(g,e){ g.zones.cancelOf(e); releaseToken(g,e); }
export function stun(e,t){ if(e.dead)return; e.state='stun'; e.stunT=Math.max(e.stunT||0,t); e.t=0; e.atk=null; e.anim.atk=null; e.anim.stun=true; }
export function releaseToken(g,e){ if(e.hasToken){e.hasToken=false;g.tokens=Math.max(0,g.tokens-1);} }

export function enemiesIn(g,fn){ for(const e of g.enemies) if(!e.dead&&!e.dormant) fn(e); }
export function inCone(o,dir,range,half,p,pad=0.4){ const dx=p.x-o.x,dz=p.z-o.z,d=Math.hypot(dx,dz); if(d>range+pad)return false; if(d<.8)return true; return Math.abs(angDiff(Math.atan2(dir.x,dir.z),Math.atan2(dx,dz)))<=half; }
export function nearestEnemy(g,from,maxD=12,dir=null,halfAng=1.1){ let b=null,bd=maxD; enemiesIn(g,e=>{ const d=Math.hypot(e.pos.x-from.x,e.pos.z-from.z); if(d<bd&&(!dir||inCone(from,dir,maxD,halfAng,e.pos,0))){bd=d;b=e;} }); return b; }

// ---- Zonas de peligro ----
const flat=new THREE.MeshBasicMaterial({color:0xff2a3a,transparent:true,opacity:.28,depthWrite:false,side:THREE.DoubleSide});
const fillM=new THREE.MeshBasicMaterial({color:0xff5060,transparent:true,opacity:.5,depthWrite:false,side:THREE.DoubleSide});
const circG=new THREE.CircleGeometry(1,40).rotateX(-Math.PI/2), lineG=new THREE.PlaneGeometry(1,1).rotateX(-Math.PI/2).translate(0,0,.5), coneCache={};
function coneG(half){ const k=half.toFixed(2); if(coneCache[k])return coneCache[k]; const pts=[0,0,0]; const n=20; for(let i=0;i<=n;i++){const a=-half+2*half*i/n; pts.push(Math.sin(a),0,Math.cos(a));}
  const idx=[]; for(let i=0;i<n;i++)idx.push(0,i+1,i+2); const g=new THREE.BufferGeometry(); g.setAttribute('position',new THREE.Float32BufferAttribute(pts,3)); g.setIndex(idx); return coneCache[k]=g; }
export class Zones {
  constructor(g){this.g=g;this.list=[];}
  // z: {shape,x,z,dir,r|range+half|len+width,delay,dmg,element,owner,follow,lock,onFire}
  add(z){ z.t=0; z.element=z.element||'physical'; const od=z.owner&&z.owner.def_; if(od&&od.region>0&&od.el&&!z.friendly)z.element=od.el;
    const geo=z.shape==='circle'?circG:z.shape==='cone'?coneG(z.half):lineG;
    if(z.friendly){ const cc=ELEMENTS[z.element].color, mk=o=>new THREE.MeshBasicMaterial({color:cc,transparent:true,opacity:o,depthWrite:false,side:THREE.DoubleSide}); z.base=new THREE.Mesh(geo,mk(.2)); z.fill=new THREE.Mesh(geo,mk(.4)); } else { z.base=new THREE.Mesh(geo,flat); z.fill=new THREE.Mesh(geo,fillM); } z.base.renderOrder=2; z.fill.renderOrder=3; this.g.scene.add(z.base,z.fill); this.place(z,0); this.list.push(z); return z; }
  place(z,p){ const y=H(z.x,z.z)+.12; for(const m of[z.base,z.fill]){ m.position.set(z.x,y,z.z); m.rotation.y=z.dir?Math.atan2(z.dir.x,z.dir.z):0; }
    const S=z.shape==='circle'?[z.r,1,z.r]:z.shape==='cone'?[z.range,1,z.range]:[z.width,1,z.len]; z.base.scale.set(...S);
    z.fill.scale.set(S[0]*(z.shape==='line'?1:Math.max(.02,p)),1,S[2]*(z.shape==='line'?Math.max(.02,p):Math.max(.02,p))); }
  hits(z,p,pad){ const dx=p.x-z.x,dz=p.z-z.z;
    if(z.shape==='circle') return Math.hypot(dx,dz)<=z.r+pad;
    if(z.shape==='cone') return inCone(z,z.dir,z.range,z.half,p,pad);
    const al=dx*z.dir.x+dz*z.dir.z, pe=Math.abs(-dx*z.dir.z+dz*z.dir.x); return al>-pad&&al<z.len+pad&&pe<z.width/2+pad; }
  update(dt){ const g=this.g;
    for(let i=this.list.length-1;i>=0;i--){ const z=this.list[i]; z.t+=dt; const p=z.t/z.delay;
      if(z.follow&&!z.follow.dead&&p<(z.lock??.6)){ z.x=z.follow.pos.x;z.z=z.follow.pos.z; z.dir={x:Math.sin(z.follow.facing),z:Math.cos(z.follow.facing)}; }
      this.place(z,p); if(!z.friendly)fillM.opacity=.35+.2*Math.sin(z.t*18);
      const cancel=z.cancel||(z.owner&&z.owner.dead);
      if(p>=1||cancel){ if(!cancel){ if(z.dmg>0&&this.hits(z,g.player.pos,.45)) g.player.hurt(z.dmg,z,z.element); z.onFire?.(z); if(!z.friendly)g.activity?.zoneFired?.(z);
          if(!z.friendly){ const c=ELEMENTS[z.element].color; if(z.shape==='circle'){g.fx.ring(z,0xff8060,z.r,.35);g.fx.burst({x:z.x,y:z.y??H(z.x,z.z)+.3,z:z.z},c,10,z.r*1.5,3,.5);} else g.fx.slash({x:z.x,y:H(z.x,z.z),z:z.z},z.dir||{x:0,z:1},0xff8070,(z.range||3),.25,.8); } }
        if(z.friendly){z.base.material.dispose();z.fill.material.dispose();}
        g.scene.remove(z.base,z.fill); this.list.splice(i,1); } }
  }
  cancelOf(o){ for(const z of this.list) if(z.owner===o) z.cancel=true; }
  clear(){ for(const z of this.list)this.g.scene.remove(z.base,z.fill); this.list.length=0; }
}
// ---- Proyectiles ----
const orbG=new THREE.SphereGeometry(.28,10,8);
export class Projectiles {
  constructor(g){this.g=g;this.list=[];}
  // p:{x,y,z,dx,dz,speed,dmg,element,from:'enemy'|'player',pierce,r,life,mult}
  add(p){ p.life=p.life??3; p.r=p.r??.6; p.hitSet=new Set(); const c=ELEMENTS[p.element||'physical'].color;
    p.mesh=new THREE.Mesh(orbG,new THREE.MeshBasicMaterial({color:c})); p.mesh.scale.setScalar(p.size||1); p.mesh.position.set(p.x,p.y,p.z); this.g.scene.add(p.mesh); this.list.push(p); }
  update(dt){ const g=this.g;
    for(let i=this.list.length-1;i>=0;i--){ const p=this.list[i]; if(!p)continue; p.life-=dt; p.x+=p.dx*p.speed*dt; p.z+=p.dz*p.speed*dt; p.mesh.position.set(p.x,p.y,p.z);
      if(Math.random()<.6) g.fx.burst(p.mesh.position,ELEMENTS[p.element||'physical'].color,1,.5,.2,.3);
      let dead=p.life<=0;
      if(p.from==='enemy'){ const P=g.player; if(Math.hypot(P.pos.x-p.x,P.pos.z-p.z)<p.r+.4&&Math.abs(P.pos.y+1-p.y)<1.8){ P.hurt(p.dmg,p,p.element); dead=true; } } if(!dead&&g.activity?.projHit?.(p))dead=true;
      else enemiesIn(g,e=>{ if(dead&&!p.pierce)return; if(p.hitSet.has(e))return; if(Math.hypot(e.pos.x-p.x,e.pos.z-p.z)<p.r+e.rad){ p.hitSet.add(e);
        dealToEnemy(g,e,{mult:p.mult,element:p.element,crit:p.crit,ally:p.ally,kb:{x:p.dx,z:p.dz,f:5}}); if(!p.pierce)dead=true; } });
      if(dead&&p.explode&&p.from==='player'){ const X=p.explode; g.fx.ring(p,ELEMENTS[p.element||'physical'].color,X.r,.4); g.fx.shake=Math.max(g.fx.shake,.3); enemiesIn(g,e=>{ if(Math.hypot(e.pos.x-p.x,e.pos.z-p.z)<X.r+e.rad) dealToEnemy(g,e,{mult:X.mult,element:p.element,ally:p.ally,noUlt:true}); }); }
      if(dead){ g.fx.burst(p.mesh.position,ELEMENTS[p.element||'physical'].color,8,3,2,.3); g.scene.remove(p.mesh); p.mesh.material.dispose(); this.list.splice(i,1); } }
  }
  clear(){ for(const p of this.list){this.g.scene.remove(p.mesh);p.mesh.material.dispose();} this.list.length=0; }
}
