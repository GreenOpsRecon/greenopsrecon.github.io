import {ELEMENTS} from './data.js?v=52';
import {collide} from './world.js?v=52';
import {dealToEnemy, enemiesIn, nearestEnemy} from './combat.js?v=52';
// Primitivas de efectos. Una habilidad = lista de {t:<primitiva>, d:<retraso s>, ...}. ctx={g,P,idx,d,el,boost}
const mlt=(c,f)=>(f.mult||1)*(1+(c.P.mods['s'+c.idx]||0))*(1+c.P.mods.abDmg)*(c.idx==='u'?1+c.P.mods.ultDmg:1)*c.boost;
const col=(c,f)=>ELEMENTS[f.el||c.el].color;
const spec=(c,f,e,extra={})=>{ const dx=e.pos.x-c.P.pos.x,dz=e.pos.z-c.P.pos.z,l=Math.hypot(dx,dz)||1; return {mult:mlt(c,f),element:f.el||c.el,crit:f.crit,bleed:f.bleed,stun:f.stun,kb:f.kb?{x:dx/l,z:dz/l,f:f.kb}:null,...extra}; };
function point(c,f){ const {g,P,d}=c; if(f.at==='self'||!f.at) return {x:P.pos.x,z:P.pos.z}; const t=nearestEnemy(g,P.pos,18,d,.9); if(t)return {x:t.pos.x,z:t.pos.z}; const k=f.dist||8; return {x:P.pos.x+d.x*k,z:P.pos.z+d.z*k}; }
function area(c,f,p,r,extra){ const {g,P}=c; let sum=0; g.fx.ring(p,col(c,f),r,.4); g.fx.burst({x:p.x,y:P.pos.y+.4,z:p.z},col(c,f),Math.min(40,r*5),r*1.4,3,.5); if(f.shake)g.fx.shake=Math.max(g.fx.shake,f.shake);
  enemiesIn(g,e=>{ if(Math.hypot(e.pos.x-p.x,e.pos.z-p.z)<r+e.rad){ const dx=e.pos.x-p.x,dz=e.pos.z-p.z,l=Math.hypot(dx,dz)||1; sum+=dealToEnemy(g,e,{mult:mlt(c,f),element:f.el||c.el,crit:f.crit,bleed:f.bleed,stun:f.stun,kb:f.kb?{x:dx/l,z:dz/l,f:f.kb}:null,noUlt:c.idx==='u',...extra}); } });
  if(f.heal) P.heal(P.stats.maxHp*f.heal*(1+P.mods.healPow)); return sum; }
const PRIM={
  hop(c,f){ const {P,d}=c; P.fm={vx:-d.x*f.v,vz:-d.z*f.v,t:f.tt||.15}; },
  volley(c,f){ const {g,P}=c; for(let i=0;i<f.n;i++)g.later(i*f.dt,()=>{ if(P.dead)return; const d=P.aim(), a=(Math.random()-.5)*2*f.spread, cs=Math.cos(a), sn=Math.sin(a), dx=d.x*cs-d.z*sn, dz=d.x*sn+d.z*cs, off=i%2?.35:-.35;
      g.projectiles.add({x:P.pos.x+dx*.9-dz*off,y:P.pos.y+1.3,z:P.pos.z+dz*.9+dx*off,dx,dz,speed:f.speed,mult:mlt(c,f),element:c.el,from:'player',r:f.r,life:f.life,size:f.size}); P.anim.kick=1; P.gunFace=P.facing; P.gunT=.7; g.sfx?.play('shot'); g.fx.shake=Math.max(g.fx.shake,.04); g.fx.burst({x:P.pos.x+dx*.9,y:P.pos.y+1.3,z:P.pos.z+dz*.9},col(c,f),2,2,1,.15); }); },
  dashto(c,f){ const {g,P,d}=c, t=nearestEnemy(g,P.pos,f.dist+3); let dx=d.x, dz=d.z, dist=f.dist*.6; if(t){ dx=t.pos.x-P.pos.x; dz=t.pos.z-P.pos.z; const l=Math.hypot(dx,dz)||1; dx/=l; dz/=l; dist=Math.max(0,Math.min(f.dist,l-1.3)); P.facing=Math.atan2(dx,dz); }
    g.fx.burst({x:P.pos.x,y:P.pos.y+1,z:P.pos.z},col(c,f),14,5,2,.4); g.fx.slash(P.pos,{x:dx,z:dz},col(c,f),4,.22); P.fm={vx:dx*dist/.1,vz:dz*dist/.1,t:.1}; P.iframes=Math.max(P.iframes,.3); P.anim.swing=(P.anim.swing||0)+1;
    g.later(.1,()=>{ if(!P.dead)area(c,f,{x:P.pos.x+dx*1.2,z:P.pos.z+dz*1.2},f.r); }); },
  proj(c,f){ const {g,P,d}=c, n=f.n||1; for(let i=0;i<n;i++){ const a=Math.atan2(d.x,d.z)+(n>1?(i/(n-1)-.5)*(f.spread||0):0), dx=Math.sin(a),dz=Math.cos(a), el=f.el||c.el;
      g.projectiles.add({x:P.pos.x+dx*.8,y:P.pos.y+1.3,z:P.pos.z+dz*.8,dx,dz,speed:f.speed||22,mult:mlt(c,f),element:el,from:'player',pierce:f.pierce,r:f.r||.8,life:f.life||1,size:f.size||1.2,crit:f.crit,explode:f.explode?{r:f.explode,mult:mlt(c,f)*.6}:null}); }
    if(f.slash)g.fx.slash(P.pos,d,col(c,f),3.6,.25); },
  cone(c,f){ const {g,P,d}=c; g.fx.slash(P.pos,d,col(c,f),f.range*.85,.22,1.1); enemiesIn(g,e=>{ const dx=e.pos.x-P.pos.x,dz=e.pos.z-P.pos.z,l=Math.hypot(dx,dz); if(l<f.range+e.rad&&(l<.8||(dx*d.x+dz*d.z)/l>Math.cos(f.half))) dealToEnemy(g,e,spec(c,f,e)); }); },
  circle(c,f){ area(c,f,point(c,f),f.r); if(f.flash)c.g.ui.flash(); },
  rain(c,f){ const p=point(c,f), a=Math.random()*6.28,r=Math.random()*(f.spread||5), q={x:p.x+Math.cos(a)*r,z:p.z+Math.sin(a)*r};
    c.g.zones.add({shape:'circle',x:q.x,z:q.z,r:f.r,delay:f.delay||.5,dmg:0,friendly:1,element:f.el||c.el,onFire:()=>area(c,f,q,f.r)}); },
  chain(c,f){ const {g,P,d}=c; let cur=nearestEnemy(g,P.pos,16,d,1.2)||nearestEnemy(g,P.pos,10); let from={x:P.pos.x,y:P.pos.y+1.5,z:P.pos.z};
    if(!cur){ g.fx.bolt(from,{x:from.x+d.x*10,y:from.y,z:from.z+d.z*10},col(c,f)); return; } const hit=new Set();
    for(let i=0;i<f.n&&cur;i++){ hit.add(cur); const to={x:cur.pos.x,y:cur.pos.y+cur.h*.6,z:cur.pos.z}; g.fx.bolt(from,to,col(c,f)); dealToEnemy(g,cur,spec(c,f,cur)); from=to;
      let nx=null,bd=f.range||8; enemiesIn(g,e=>{ if(hit.has(e))return; const dd=Math.hypot(e.pos.x-cur.pos.x,e.pos.z-cur.pos.z); if(dd<bd){bd=dd;nx=e;} }); cur=nx; } },
  dash(c,f){ const {g,P,d}=c, a={x:P.pos.x,z:P.pos.z}; const b={x:a.x+d.x*f.dist,z:a.z+d.z*f.dist}; g.fx.burst({x:a.x,y:P.pos.y+1,z:a.z},col(c,f),20,5,2,.5);
    enemiesIn(g,e=>{ const ex=e.pos.x-a.x,ez=e.pos.z-a.z,al=ex*d.x+ez*d.z,pe=Math.abs(-ex*d.z+ez*d.x); if(al>-1&&al<f.dist+1&&pe<(f.w||1.3)+e.rad) dealToEnemy(g,e,spec(c,f,e)); });
    P.fm={vx:d.x*f.dist/.16,vz:d.z*f.dist/.16,t:.16}; P.iframes=Math.max(P.iframes,.3); g.fx.slash(P.pos,d,col(c,f),4,.25); },
  blink(c,f){ const {g,P,d}=c; g.fx.burst({x:P.pos.x,y:P.pos.y+1,z:P.pos.z},col(c,f),24,5,4,.5); P.pos.x+=d.x*f.dist; P.pos.z+=d.z*f.dist; collide(g.world,P.pos,P.rad); P.iframes=Math.max(P.iframes,.25); g.fx.burst({x:P.pos.x,y:P.pos.y+1,z:P.pos.z},col(c,f),24,5,4,.5); },
  buff(c,f){ const {g,P}=c, m=P.mods; if(f.barrier){ P.barrier=f.barrier+m.barrierT; g.fx.ring(P.pos,0xc07bff,3.5,.5); } if(f.heal)P.heal(P.stats.maxHp*f.heal*(1+m.healPow)); if(f.en)P.en=Math.min(P.stats.maxEn,P.en+f.en);
    if(f.stealth){ P.buffs.stealth=f.stealth+m.stealthT; } for(const k of['speed','dmg','ls']) if(f[k])P.buffs[k]={m:f[k].m,t:f[k].t}; g.fx.burst({x:P.pos.x,y:P.pos.y+1,z:P.pos.z},col(c,f),24,3,3,.7); },
  summon(c,f){ const {g,P}=c; g.allies.spawn(f.kind,f.n+P.mods.summonN,f.dur,f.mult); },
  trap(c,f){ const {g,P,d}=c; for(let i=0;i<f.n;i++){ const a=(i-(f.n-1)/2)*.7, dx=Math.sin(Math.atan2(d.x,d.z)+a), dz=Math.cos(Math.atan2(d.x,d.z)+a); g.allies.addTrap(P.pos.x+dx*(5+i*.5),P.pos.z+dz*(5+i*.5),mlt(c,f),f.r,f.life,c.el); } },
  drain(c,f){ const {P}=c, s=area(c,f,{x:P.pos.x,z:P.pos.z},f.r,{}); if(s>0)P.heal(s*(f.heal||.5)*(1+P.mods.healPow)); },
  hp(c,f){ const {P}=c; P.hp=Math.max(1,P.hp-P.stats.maxHp*f.pct); c.boost*=f.boost||1; P.anim.flash=.2; },
};
export function castDef(g,P,def,idx){
  const d=P.aim(); P.cast(def.pose||'cast',def.t||.3); if(def.gun){ P.gunT=Math.max(P.gunT,def.t+.5); P.gunFace=P.facing; } if(def.clip)P.anim.atk.clip=def.clip; if(def.skw){ P.anim.atk.skw=def.skw; if(def.hit)P.anim.atk.hitAt=def.hit; } if(def.iframes)P.iframes=Math.max(P.iframes,def.iframes);
  if(def.iframes>=.9)g.juice?.cinema(v=>v.set(P.pos.x,P.pos.y+1,P.pos.z),{dur:1.2,dist:8,h:3.6,ang:1.3,a0:.35,fov:10,ts:.5,tsT:.35});
  const c={g,P,idx,d,el:def.el||'physical',boost:1};
  for(const f of def.fx){ const run=()=>{ if(!P.dead)PRIM[f.t](c,f); }; if(f.d)g.later(f.d,run); else run(); } }
