import * as THREE from '../vendor/three.module.min.js';
import {ELEMENTS, enemyScale, clamp, angDiff} from './data.js';
import {H} from './world.js';
// Sistema de daño, zonas de peligro telegrafiadas y proyectiles.
const hex=c=>'#'+c.toString(16).padStart(6,'0');

// Daño del jugador a un enemigo. spec:{mult,element,poise,kb,stun,noCrit}
export function dealToEnemy(g,e,spec){
  if(e.dead||e.invuln) return 0; const P=g.player, st=P.stats, el=spec.element||'physical';
  let amount=st.atk*(spec.mult||1)*(.92+Math.random()*.16);
  const crit=!spec.noCrit && Math.random()<st.crit; if(crit) amount*=st.critMult;
  let res=(e.def_.resist[el]??1); amount*=res; let tag=res>1.1?'weak':res<.9?'resist':'';
  // reacciones elementales
  if(e.status.chill>0 && (el==='fire')){ amount*=1.4; e.status.chill=0; g.ui.float(e.pos,'DERRETIR','react',e.h); g.fx.ring(e.pos,0xff9a40,3,.4); }
  else if(e.status.chill>0 && el==='impact'){ amount*=1.5; e.status.chill=0; g.ui.float(e.pos,'QUEBRAR','react',e.h); g.fx.ring(e.pos,0x9fe8ff,3,.4); }
  amount*=100/(100+e.def_.def*(1+.1*(e.level-1)));
  applyHit(g,e,amount,el,crit,tag);
  // estados
  if(el==='fire'){ e.status.burn=3; e.status.burnDps=st.atk*.18; }
  else if(el==='ice'){ e.status.chill=3.5; }
  else if(el==='lightning'&&Math.random()<.3&&!e.def_.superArmor){ stun(e,.5); }
  // poise / reacción al golpe
  const pz=(spec.poise??amount*.6)*(el==='impact'?1.8:1); e.poise+=pz;
  if(spec.stun||e.poise>=e.def_.poiseMax){ if(!e.boss){ stun(e,spec.stun||1.2); interrupt(g,e); } e.poise=0; if(!e.boss)g.fx.ring(e.pos,0xffffff,2,.3); }
  else if(!e.def_.superArmor&&e.state!=='stun'&&e.state!=='dead'&&!e.boss&&amount>e.maxHp*.04){ e.state='recover'; e.t=0; e.recDur=.35; e.atk=null; e.anim.atk=null; interrupt(g,e); }
  if(spec.kb&&!e.boss){ const f=(spec.kb.f||4)*(e.def_.superArmor?.3:1); e.kb.x+=spec.kb.x*f; e.kb.z+=spec.kb.z*f; }
  e.anim.flash=.12; e.anim.hurtT=.18; g.alertGroup(e);
  if(!spec.noUlt)P.ult=Math.min(100,P.ult+amount*.07); P.en=Math.min(P.stats.maxEn,P.en+(spec.energy??1.5));
  g.fx.burst({x:e.pos.x,y:e.pos.y+e.h*.6,z:e.pos.z},ELEMENTS[el].color,crit?18:9,5,3,.4);
  if(crit){g.fx.shake=Math.max(g.fx.shake,.25);} g.fx.hitstop=Math.max(g.fx.hitstop,crit?.07:.035);
  return amount;
}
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
  add(z){ z.t=0; z.element=z.element||'physical';
    const geo=z.shape==='circle'?circG:z.shape==='cone'?coneG(z.half):lineG;
    z.base=new THREE.Mesh(geo,flat); z.fill=new THREE.Mesh(geo,fillM); z.base.renderOrder=2; z.fill.renderOrder=3; this.g.scene.add(z.base,z.fill); this.place(z,0); this.list.push(z); return z; }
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
      this.place(z,p); fillM.opacity=.35+.2*Math.sin(z.t*18);
      const cancel=z.cancel||(z.owner&&z.owner.dead);
      if(p>=1||cancel){ if(!cancel){ if(z.dmg>0&&this.hits(z,g.player.pos,.45)) g.player.hurt(z.dmg,z,z.element); z.onFire?.(z);
          const c=ELEMENTS[z.element].color; if(z.shape==='circle'){g.fx.ring(z,0xff8060,z.r,.35);g.fx.burst({x:z.x,y:z.y??H(z.x,z.z)+.3,z:z.z},c,10,z.r*1.5,3,.5);} else g.fx.slash({x:z.x,y:H(z.x,z.z),z:z.z},z.dir||{x:0,z:1},0xff8070,(z.range||3),.25,.8); }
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
    for(let i=this.list.length-1;i>=0;i--){ const p=this.list[i]; p.life-=dt; p.x+=p.dx*p.speed*dt; p.z+=p.dz*p.speed*dt; p.mesh.position.set(p.x,p.y,p.z);
      if(Math.random()<.6) g.fx.burst(p.mesh.position,ELEMENTS[p.element||'physical'].color,1,.5,.2,.3);
      let dead=p.life<=0;
      if(p.from==='enemy'){ const P=g.player; if(Math.hypot(P.pos.x-p.x,P.pos.z-p.z)<p.r+.4&&Math.abs(P.pos.y+1-p.y)<1.8){ P.hurt(p.dmg,p,p.element); dead=true; } }
      else enemiesIn(g,e=>{ if(dead&&!p.pierce)return; if(p.hitSet.has(e))return; if(Math.hypot(e.pos.x-p.x,e.pos.z-p.z)<p.r+e.rad){ p.hitSet.add(e);
        dealToEnemy(g,e,{mult:p.mult,element:p.element,kb:{x:p.dx,z:p.dz,f:5}}); if(!p.pierce)dead=true; } });
      if(dead){ g.fx.burst(p.mesh.position,ELEMENTS[p.element||'physical'].color,8,3,2,.3); g.scene.remove(p.mesh); p.mesh.material.dispose(); this.list.splice(i,1); } }
  }
  clear(){ for(const p of this.list){this.g.scene.remove(p.mesh);p.mesh.material.dispose();} this.list.length=0; }
}
