import * as THREE from '../vendor/three.module.min.js';
import {playerStats, xpFor, MAX_LVL, angDiff} from './data.js?v=52';
import {CLASSES, WBY,WSK} from './classes.js?v=52';
/* Arsenal fijo: 4 armas (menú inferior) */
const WSET=['dual','melee','sword','spear'].map(i=>WBY[i]);
import {MODS, loadSum, loadCost, modCost, capacity, upgradeCost, catOf, rollMod} from './mods.js?v=52';
import {buildHumanoid, pose, newAnim, applyGear} from './actors.js?v=52';
import {glbReady, buildNecro} from './glbmodel.js?v=52';
import {heroReady, buildHero} from './hero.js?v=52';
import {collide, H} from './world.js?v=52';
import {dealToEnemy, enemiesIn, inCone, nearestEnemy} from './combat.js?v=52';
import {castDef} from './skills.js?v=52';
import {initCrafting, mat} from './crafting.js?v=52';
import {gearTotals, generateItem, upgCost, dismantleValue, MAX_UPG, RARITY} from './items.js?v=52';

const RUN=8.2, DODGE_CD=.65, KEY='eclipse_save_v2';
export class Player {
  constructor(g){
    this.g=g; this.wrap=new THREE.Group(); g.scene.add(this.wrap); this.pos=this.wrap.position; this.rad=.5;
    const bm=new THREE.Mesh(new THREE.SphereGeometry(1.4,20,14),new THREE.MeshBasicMaterial({color:0xc07bff,transparent:true,opacity:.25,depthWrite:false,blending:THREE.AdditiveBlending})); bm.position.y=1.1; bm.visible=false; this.wrap.add(bm); this.bubble=bm;
    let sv=null; if(!g.TEST){ try{ sv=JSON.parse(localStorage.getItem(KEY)); }catch(e){} } this.save=sv||{last:null,cls:{}}; this.save.items=this.save.items||[]; this.save.ess=this.save.ess||0; this.save.nid=this.save.nid||1; initCrafting(this.save); { const S=this.save; S.mods=S.mods||{vit:0,redir:0,serr:0,carg:0,filo:0,rafag:0}; S.load=S.load||{frame:['vit','redir'],primary:['serr'],secondary:['carg'],melee:['filo']}; S.arm=S.arm||{primary:'rifle',secondary:'pistol',melee:'melee'}; S.wown=S.wown||['rifle','pistol','melee']; } this.legends=[]; this.sets={};
    this.ult=0; this.buffs={}; this.mods=new Proxy({}, {get:(t,k)=>t[k]||0});
    this.setClass('necromancer');   /* personaje único (sin clases, estilo Warframe) */
  }
  wlist(){ return WSET; }
  wmods(i){ return (this.wm||{})[i?'melee':'secondary']||{}; }
  skDef(i){ const P=this; return i<2?(WSK[P.wlist()[P.wi].id]?.[i]||P.cls.skills[i]):P.cls.skills[i]; }
  selWeapon(i){ const P=this; if(i===P.wi)return; const st=P.wcd=P.wcd||{}, t=P.g.time, o=P.wlist()[P.wi].id, n=P.wlist()[i].id; st[o]=[t+P.cds[0],t+P.cds[1]]; const q=st[n]||[0,0]; P.cds[0]=Math.max(0,q[0]-t); P.cds[1]=Math.max(0,q[1]-t); P.wi=i; P.reload=0; if(P.state==='shoot'){ P.state='free'; P.anim.atk=null; } P.comboT=0; if(P.wlist()[i].kind==='melee')P.mi=i; P.g.ui.msg(P.wlist()[i].icon+' '+P.wlist()[i].name); P.g.ui.rebuild?.(); P.g.sfx?.play('ui'); }
  magOf(i){ const W=this.wlist()[i]; return Math.round((W.mag||0)*(1+(this.wmods(i).mag||0))); }
  mcombo(){ return WSET[this.mi||1].combo; }
  fillAmmo(){ this.ammo=this.wlist().map((w,i)=>this.magOf(i)); }
  /* mods */
  addMod(id){ const S=this.save; if(id in S.mods){ const v=8+MODS[id].rar*10; S.ess+=v; this.g.ui.float(this.pos,'MOD repetido · +'+v+' esencia','xp',2.4); } else { S.mods[id]=0; this.g.ui.msg('MOD: '+MODS[id].n); this.g.ui.float(this.pos,MODS[id].i+' '+MODS[id].n,'loot',2.6); } this.persist(); }
  modUsed(){ const L=this.save.load; return Object.values(L).flat(); }
  modCap(slot){ return capacity(this.level); }
  modFree(slot){ return this.modCap(slot)-loadCost(this.save.load[slot],this.save.mods); }
  equipMod(slot,id){ const S=this.save, m=MODS[id]; if(!m||!(id in S.mods)||m.cat!==catOf(slot)||this.modUsed().includes(id)||S.load[slot].length>=8||modCost(id,S.mods[id])>this.modFree(slot))return false; S.load[slot].push(id); this.recalc(); this.fillAmmoKeep(); this.persist(); return true; }
  unequipMod(slot,id){ const L=this.save.load[slot], i=L.indexOf(id); if(i<0)return false; L.splice(i,1); this.recalc(); this.fillAmmoKeep(); this.persist(); return true; }
  upgradeMod(id){ const S=this.save, r=S.mods[id], m=MODS[id]; if(r===undefined||r>=m.max)return false; const c=upgradeCost(id,r); if(S.ess<c)return false; const slot=Object.keys(S.load).find(k=>S.load[k].includes(id)); if(slot&&modCost(id,r+1)-modCost(id,r)>this.modFree(slot))return false; S.ess-=c; S.mods[id]++; this.recalc(); this.fillAmmoKeep(); this.persist(); return true; }
  fillAmmoKeep(){ if(!this.ammo)return; this.wlist().forEach((w,i)=>{ this.ammo[i]=Math.min(this.ammo[i],this.magOf(i)); }); }
  get level(){return this.prog.level} get xp(){return this.prog.xp}
  persist(){ if(this.g.TEST)return; this.save.last=this.cid; this.save.cls[this.cid]=this.prog; try{ localStorage.setItem(KEY,JSON.stringify(this.save)); }catch(e){} }
  setClass(id){ this.cid=id; this.cls={id,...CLASSES[id]}; this.prog=this.save.cls[id]||(this.save.cls[id]={level:1,xp:0,nodes:{}}); if(!this.prog.starter){ this.prog.starter=1; this.addItem(generateItem({slot:'weapon',rarity:0,ilvl:1,cls:CLASSES[id].base||id}),id); } this.build(); this.recalc(); this.reset(); this.g.allies?.clear(); this.persist(); this.g.ui?.rebuild?.(); }
  evilModel(){ const c=this.cls; if(heroReady()){ const h=buildHero({accent:0xff2a55,tint:0xc06070}); return h; } const m=c.glb&&glbReady()?buildNecro({accent:0xff2a55}):buildHumanoid({color:0x1a0a22,accent:0xff2a55,hair:0x15101c,weapon:c.weapon,head:c.head,look:c.look,cape:true}); if(c.glb)m.mats[0].color.setHex(0xc06070); return m; }   // reflejo maligno (Ascensión)
  build(){ if(this.model)this.wrap.remove(this.model.root); const c=this.cls; const m=heroReady()?buildHero({accent:c.accent}):c.glb&&glbReady()?buildNecro({accent:c.accent}):buildHumanoid({color:c.color,accent:c.accent,hair:c.hair,weapon:c.weapon,head:c.head,look:c.look,cape:true}); this.model=m; this.wrap.add(m.root); this.h={root:this.wrap,rig:m.rig,mats:m.mats}; this.anim=newAnim(this.h); this._st=1; }
  // modificadores = suma de efectos de nodos del árbol (rango × efecto)
  recalc(){ const m=this.mods; for(const k of Object.keys(m))delete m[k]; for(const n of this.cls.tree){ const r=this.prog.nodes[n.id]||0; if(r) for(const k in n.eff) m[k]=(m[k]||0)+n.eff[k]*r; }
    { const S=this.save, fs=loadSum(S.load.frame,S.mods); for(const k in fs)m[k]=(m[k]||0)+fs[k]; this.wm={primary:loadSum(S.load.primary,S.mods),secondary:loadSum(S.load.secondary,S.mods),melee:loadSum(S.load.melee,S.mods)}; }
    const eq=this.equipped(), T=gearTotals(eq); for(const k in T.m)m[k]=(m[k]||0)+T.m[k]; this.legends=T.legends; this.sets=T.sets; applyGear(this.model,eq,this.save.cosm);
    const b=playerStats(this.level), c=this.cls, s=c.st, ratio=this.stats?this.hp/this.stats.maxHp:1;
    this.stats={maxSh:Math.round((60+this.level*14)*(1+m.sh)),maxHp:Math.round((b.maxHp*s.hp+m.hpFlat)*(1+m.hp)),maxEn:Math.round(b.maxEn*s.en*(1+m.en)),atk:(b.atk*s.atk+m.atkFlat)*(1+m.atk),armor:(b.armor*s.armor+m.armorFlat)*(1+m.armor),crit:b.crit+(c.crit||0)+m.crit,critMult:b.critMult+m.critMul,speed:RUN*s.speed*(1+m.speed),enRegen:6*(1+m.enRegen)+(c.enRegen||0)*6};
    this.hp=Math.min(this.stats.maxHp,Math.max(1,ratio*this.stats.maxHp)); this.en=Math.min(this.en??this.stats.maxEn,this.stats.maxEn); }
  // ---- inventario ----
  get items(){return this.save.items} get ess(){return this.save.ess}
  equipped(){ return this.save.items.filter(i=>i.eq===this.cid); }
  addItem(it,eqFor){ if(this.save.items.length>=60){ this.save.ess+=dismantleValue(it); this.persist(); return 'full'; } it.id=this.save.nid++; if(eqFor){ it.eq=eqFor; } this.save.items.push(it); if(this.g.ui&&this.g.ui.invRefresh)this.g.ui.invRefresh(); this.persist(); return 'ok'; }
  canWield(it){ return it.slot!=='weapon'||it.cls===this.cid||it.cls===this.cls.base; }
  upgradeStone(it){ if(it.upg>=MAX_UPG||mat(this,'piedra_refuerzo')<1)return false; this.save.mats.piedra_refuerzo--; it.upg++; this.recalc(); this.persist(); return true; }
  equip(it){ if(!this.canWield(it))return false; for(const o of this.save.items)if(o.eq===this.cid&&o.slot===it.slot)o.eq=null; it.eq=this.cid; this.recalc(); this.persist(); return true; }
  unequip(it){ it.eq=null; this.recalc(); this.persist(); }
  upgrade(it){ const c=upgCost(it); if(it.upg>=MAX_UPG||this.save.ess<c)return false; this.save.ess-=c; it.upg++; this.recalc(); this.persist(); return true; }
  dismantle(it){ if(it.eq)return 0; const v=dismantleValue(it); this.save.ess+=v; this.save.items.splice(this.save.items.indexOf(it),1); this.persist(); return v; }
  dismantleBelow(maxR){ let t=0; for(const it of this.save.items.slice())if(!it.eq&&it.rarity<=maxR)t+=this.dismantle(it); return t; }
  spent(){ return this.cls.tree.reduce((s,n)=>s+(this.prog.nodes[n.id]||0)*(n.cost||1),0); }
  points(){ return this.level-1-this.spent(); }
  can(n){ const r=this.prog.nodes[n.id]||0; if(r>=n.max)return 'Máximo'; if(this.points()<(n.cost||1))return 'Faltan puntos'; if(n.req?.pts&&this.spent()<n.req.pts)return 'Requiere '+n.req.pts+' puntos gastados'; if(n.req?.spec&&!this.prog.nodes.A&&!this.prog.nodes.B)return 'Requiere una especialización';
    if(n.excl&&this.prog.nodes[n.excl])return 'Excluyente'; return ''; }
  buy(id){ const n=this.cls.tree.find(x=>x.id===id); if(!n||this.can(n))return false; this.prog.nodes[id]=(this.prog.nodes[id]||0)+1; this.recalc(); this.persist(); return true; }
  respec(){ this.prog.nodes={}; this.recalc(); this.persist(); }
  reset(){ this.shield=this.stats.maxSh; this.shT=0; this.fillAmmo(); this.reload=0; this.slideT=0; this.slideCd=0; this.gunT=0; this.wi=this.wi||0; this.mi=this.mi||1; this.dj=false; this.jy=0; this.vy=0; this.hp=this.stats.maxHp; this.en=this.stats.maxEn; this.ult=0; this.pos.set(this.pos.x||0,0,this.pos.z||3); this.pos.y=H(this.pos.x,this.pos.z); this.vel={x:0,z:0}; this.facing=Math.PI; this.state='free'; this.dead=false; this.cds=[0,0,0,0]; this.barrier=0; this.iframes=0; this.dodgeCd=0; this.combo=-1; this.comboT=0; this.hitDone=false; this.buf=false; this.holdT=0; this.chargeT=0; this.stag=0; this.stateT=0; this.rateT=0; this.fm=null; this.buffs={}; this.wrap.rotation.set(0,0,0); this.anim.atk=null; }
  aim(){ const g=this.g, f=g.input.fwd; const t=nearestEnemy(g,this.pos,14,f,1.0); let d=f; if(t){ const dx=t.pos.x-this.pos.x,dz=t.pos.z-this.pos.z,l=Math.hypot(dx,dz)||1; d={x:dx/l,z:dz/l}; } this.facing=Math.atan2(d.x,d.z); return d; }
  dir(){ return {x:Math.sin(this.facing),z:Math.cos(this.facing)}; }
  cast(kind,t){ this.state='cast'; this.stateT=0; this.stateDur=t; this.anim.atk={t:0,dur:t,hitAt:.3,kind,side:1}; }
  heal(n){ this.hp=Math.min(this.stats.maxHp,this.hp+n); this.g.ui.float(this.pos,'+'+Math.round(n),'heal',2); }
  gainXp(n){ if(this.level>=MAX_LVL)return; this.prog.xp+=n; let up=false; while(this.prog.xp>=xpFor(this.level)&&this.level<MAX_LVL){ this.prog.xp-=xpFor(this.level); this.prog.level++; up=true; }
    if(up){ this.recalc(); this.hp=this.stats.maxHp; this.en=this.stats.maxEn; this.g.ui.msg('¡NIVEL '+this.level+'!'); this.g.fx.ring(this.pos,0xffd36a,6,.8); this.g.fx.burst({x:this.pos.x,y:this.pos.y+1,z:this.pos.z},0xffd36a,40,6,6,1); this.g.ui.treeHint(); } this.persist(); }
  hurt(dmg,src,el='physical'){
    if(this.dead)return false;
    if(this.iframes>0){ if(this.g.time-(this._dt||-9)>.4){this._dt=this.g.time;this.en=Math.min(this.stats.maxEn,this.en+6);this.g.ui.float(this.pos,'ESQUIVA','react',2);} return false; }
    const K=60+10*this.level; let raw=dmg*(this.barrier>0?.5:1); this.buffs.stealth=0; this.shT=3.2;   /* escudo: absorbe sin armadura y se regenera tras 3 s sin daño */
    if(this.shield>0){ const a=Math.min(this.shield,raw); this.shield-=a; raw-=a; this.anim.flash=.1; this.g.ui.float(this.pos,Math.round(a),'react',2); this.g.sfx?.play('hit'); if(raw<=0)return true; }
    let d=Math.max(1,raw*K/(K+this.stats.armor));
    this.hp-=d; this.ult=Math.min(100,this.ult+d*.12*(1+this.mods.ultCharge)); this.anim.flash=.15; this.anim.hurtT=.2; this.g.ui.float(this.pos,Math.round(d),'pdmg',2); this.g.ui.hurt();
    this.g.sfx?.play('hurt'); this.g.fx.shake=Math.max(this.g.fx.shake,Math.min(.8,d/40)); this.g.fx.burst({x:this.pos.x,y:this.pos.y+1.2,z:this.pos.z},0xff5060,10,4,3,.4); this.g.fx.hitstop=Math.max(this.g.fx.hitstop,.04);
    if(src&&src.x!==undefined){ const dx=this.pos.x-src.x,dz=this.pos.z-src.z,l=Math.hypot(dx,dz)||1; this.vel.x+=dx/l*4; this.vel.z+=dz/l*4; }
    if(d>this.stats.maxHp*.08&&this.state!=='dodge'){ this.state='free'; this.anim.atk=null; this.stag=.22; this.combo=-1; this.chargeT=0; }
    if(this.hp<=0) this.die(); return true;
  }
  die(){ this.dead=true; this.state='dead'; this.hp=0; this.anim.atk=null; this.g.onPlayerDeath(); }
  update(dt){
    const g=this.g, I=g.input, P=this, C=P.cls; P.anim.stun=false; if(!P.ammo){ P.fillAmmo(); P.wi=0; P.shield=P.stats.maxSh; P.shT=0; P.slideT=0; P.slideCd=0; P.gunT=0; P.reload=0; P.dj=false; } if(P.dead){ P.wrap.rotation.x=Math.min(1.5,P.wrap.rotation.x+dt*3); return; }
    P.en=Math.min(P.stats.maxEn,P.en+P.stats.enRegen*dt); P.hp=Math.min(P.stats.maxHp,P.hp+.4*dt); if((P.shT-=dt)<=0)P.shield=Math.min(P.stats.maxSh,(P.shield||0)+P.stats.maxSh*.3*dt); P.gunT-=dt; P.slideCd-=dt;
    const cdm=1-Math.min(.5,P.mods.cdr); for(let i=0;i<4;i++)P.cds[i]=Math.max(0,P.cds[i]-dt); P.dodgeCd-=dt; P.anim.kick=Math.max(0,(P.anim.kick||0)-dt*7); P.iframes-=dt; P.stag-=dt; P.comboT-=dt; P.rateT-=dt; P.barrier=Math.max(0,P.barrier-dt); P.bubble.visible=P.barrier>0; if(P.bubble.visible)P.bubble.material.opacity=.15+.1*Math.sin(g.time*8);
    for(const k of['speed','dmg','ls']) if(P.buffs[k]&&(P.buffs[k].t-=dt)<=0)delete P.buffs[k]; if(P.buffs.stealth>0)P.buffs.stealth-=dt;
    const st=P.buffs.stealth>0?1:0; if(st!==P._st){ P._st=st; for(const m of P.model.mats){ m.transparent=true; m.opacity=st?.3:1; } }
    P.stateT+=dt; const mv=I.moveVec(); let speedMul=1; const basic=C.basic, hub=g.mode==='hub', W=P.wlist()[P.wi||0], WM=P.wmods(P.wi||0);
    /* armas: X o rueda = cambiar, R = recargar */
    if((I.hit('KeyX')||I.hit('WheelDown'))&&P.state==='free'){ P.selWeapon(((P.wi||0)+1)%4); }
    if(I.hit('WheelUp')&&P.state==='free'){ P.selWeapon(((P.wi||0)+3)%4); }
    for(let i=0;i<4;i++)if(I.hit('Digit'+(i+5))&&P.state==='free')P.selWeapon(i);
    if(W.kind==='gun'&&I.hit('KeyR')&&P.reload<=0&&P.ammo[P.wi]<P.magOf(P.wi))P.reload=P.reloadDur=W.reload/(1+(WM.rel||0));
    if(P.reload>0&&!P._rl){ P._rl=1; g.sfx?.play('rel_a'); } else if(P.reload<=0)P._rl=0;
    if(P.reload>0&&(P.reload-=dt)<=0){ P.reload=0; P._rl=0; P.ammo[P.wi]=P.magOf(P.wi); g.sfx?.play('rel_b'); }
    const sprint=!hub&&mv&&(I.down('ShiftLeft')||(I.touch&&I.joy&&I.joy.run))&&P.state==='free'&&!(P.jy>0);
    const canAct=P.state==='free'||P.state==='shoot'||(P.state==='attack'&&P.anim.atk&&P.anim.atk.t>P.anim.atk.dur*P.anim.atk.hitAt)||P.state==='charge';
    if(P.stag<=0){
      if(!hub&&(I.hit('KeyC')||I.hit('ControlLeft'))&&mv&&P.state==='free'&&!(P.jy>0)&&P.slideCd<=0){ P.state='slide'; P.stateT=0; P.slideT=.8; P.slideDir=mv; P.slideCd=1; P.facing=Math.atan2(mv.x,mv.z); P.anim.atk=null; g.sfx?.play('dodge'); }
      else if(I.hit('Space')&&P.dodgeCd<=0&&P.state!=='dodge'&&P.state!=='cast'&&P.state!=='slide'){ P.startDodge(mv); g.sfx?.play('dodge'); }
      else if(canAct||(P.state==='cast'&&P.stateT>P.stateDur*.7)){
        if(I.hit('KeyQ')&&P.ult>=100){ P.ult=0; castDef(g,P,C.ult,'u'); g.sfx?.play('boss'); g.ui.pulse(4); }
        else for(let i=0;i<4;i++){ const def=P.skDef(i); const cost=def.cost*(1-Math.min(.5,P.mods.abCost)); if(I.hit('Digit'+(i+1))&&P.cds[i]<=0&&P.en>=cost){ g.sfx?.play('skill'); P.en-=cost; P.cds[i]=def.cd*cdm; castDef(g,P,def,i); g.ui.pulse(i); break; } }
      }
      if(!hub&&W.kind==='gun'){ if(I.attackDown&&!sprint&&P.rateT<=0&&P.reload<=0&&(P.state==='free'||P.state==='shoot')){ if(P.ammo[P.wi]>0)P.fireGun(W,WM); else P.reload=P.reloadDur=W.reload/(1+(WM.rel||0)); } P.holdT=0; }
      else if(I.attackPressed&&(P.state==='free'||P.state==='attack'||P.state==='charge')){ if(P.state==='free'||P.state==='charge') P.startAttack(); else if(P.state==='attack') P.buf=true; P.holdT=0; }
      else if(I.attackDown) P.holdT+=dt; else P.holdT=0;
      /* golpe rápido con V (fuera de la nave) */
      if(!hub&&I.hit('KeyV')&&P.state==='free'){ P.startAttack(); }
    }
    if(P.state==='free'&&P.holdT>.3&&I.attackDown){ P.state='charge'; P.chargeT=0; }
    if(P.state==='charge'){ P.chargeT=Math.min(1,P.chargeT+dt/(C.charge.time||.8)); speedMul=.4; if(P.chargeT>.5&&Math.random()<.5)g.fx.burst({x:P.pos.x,y:P.pos.y+1.5,z:P.pos.z},C.accent,1,2,2,.4);
      if(!I.attackDown){ if(P.chargeT>=.55){ castDef(g,P,C.charge,'c'); } else P.state='free'; P.chargeT=0; } }
    if(P.state==='shoot'){ speedMul=W.mv||.6; if(P.stateT>=(P.shootDur||.2)){ P.state='free'; P.anim.atk=null; } else if(P.anim.atk)P.anim.atk.t+=dt; }
    if(P.state==='attack'){ const k=P.anim.atk, c=P.mcombo()[P.combo]; k.t+=dt*(1+(P.wmods(P.mi||1).spd||0)); speedMul=k.t<k.dur*k.hitAt?.45:.3; if(k.t<k.dur*k.hitAt&&mv){ const ta=Math.atan2(mv.x,mv.z); let da=ta-P.facing; da=Math.atan2(Math.sin(da),Math.cos(da)); P.facing+=da*Math.min(1,dt*9); }
      if(!P.hitDone&&k.t>=k.dur*k.hitAt){ P.hitDone=true; P.meleeHit(c); }
      if(P.buf&&P.hitDone&&k.t>=k.dur*Math.max(k.hitAt+.1,.62)){ P.buf=false; P.startAttack(); }
      else if(k.t>=k.dur){ P.anim.atk=null; if(P.buf){P.buf=false;P.startAttack();} else {P.state='free'; P.comboT=.6;} } }
    if(P.state==='cast'){ const k=P.anim.atk; if(k)k.t+=dt; speedMul=.35; if(P.stateT>=P.stateDur){P.state='free';P.anim.atk=null;} }
    if(P.state==='dodge'){ if(P.stateT>=.22){P.state='free';} }
    if(P.state==='slide'&&(P.slideT-=dt)<=0)P.state='free';
    // movimiento
    if(P.state==='slide'){ const k=Math.max(0,P.slideT/.8); P.vel.x=P.slideDir.x*(6+16*k); P.vel.z=P.slideDir.z*(6+16*k); if(Math.random()<.6)g.fx.burst({x:P.pos.x,y:P.pos.y+.2,z:P.pos.z},0xcfe4ff,2,1.5,.5,.3); }
    else if(P.state==='dodge'){ P.vel.x=P.dodgeDir.x*26; P.vel.z=P.dodgeDir.z*26; if(Math.random()<.7)g.fx.burst({x:P.pos.x,y:P.pos.y+1,z:P.pos.z},0x8fd8ff,2,1,.5,.35); }
    else if(P.fm){ P.vel.x=P.fm.vx; P.vel.z=P.fm.vz; P.fm.t-=dt; if(P.fm.t<=0)P.fm=null; if(Math.random()<.8)g.fx.burst({x:P.pos.x,y:P.pos.y+1,z:P.pos.z},C.accent,2,1,.5,.35); }
    else { let tx=0,tz=0; const sp=P.stats.speed*(1+(P.buffs.speed?P.buffs.speed.m:0))*(g.mode==='hub'?(g.world.hubSpd?g.world.hubSpd[I.down('ShiftLeft')?1:0]:(I.down('ShiftLeft')?.73:.43)):1)*(sprint?1.55:1); if(mv&&P.stag<=0){ tx=mv.x*sp*speedMul; tz=mv.z*sp*speedMul; }
      const a=Math.min(1,dt*(mv?14:10)); P.vel.x+=(tx-P.vel.x)*a; P.vel.z+=(tz-P.vel.z)*a; }
    P.pos.x+=P.vel.x*dt; P.pos.z+=P.vel.z*dt; collide(g.world,P.pos,P.rad);
    // salto (F / botón táctil): se suma al suelo; el suelo manda al aterrizar
    if(I.hit('KeyF')&&!P.wall&&P.stag<=0&&P.state!=='dodge'&&P.state!=='cast'&&!P.dead){
      if(!(P.jy>0)){ P.vy=12; P.jy=.001; g.sfx?.play('dodge'); if(P.state==='slide'){ P.vy=13.5; P.fm={vx:P.slideDir.x*21,vz:P.slideDir.z*21,t:.55}; P.state='free'; g.fx.ring(P.pos,0x8fd8ff,2,.3); } }   /* salto en carrera / bullet jump tras deslizar */
      else if(!P.dj){ P.dj=true; P.vy=11; g.fx.ring(P.pos,0x8fd8ff,1.8,.3); g.sfx?.play('dodge'); } }   /* doble salto */
    P.wallCd=(P.wallCd||0)-dt;
    if(P.jy>0&&!P.dead&&P.state==='free'&&g.mode!=='hub'){
      if(P.wall){ const w=P.wall, c=w.c, nx=Math.cos(w.a), nz=Math.sin(w.a); w.t-=dt;
        if(I.hit('KeyF')){ P.fm={vx:nx*17,vz:nz*17,t:.4}; P.vy=12; P.dj=false; P.ad=false; P.wall=null; P.wallCd=.4; g.fx.ring(P.pos,0x8fd8ff,2,.3); g.sfx?.play('dodge'); }   /* salto de pared */
        else if(w.t<=0)P.wall=null,P.wallCd=.4;
        else { w.a+=w.s*14/(c.r+P.rad)*dt; P.pos.x=c.x+Math.cos(w.a)*(c.r+P.rad); P.pos.z=c.z+Math.sin(w.a)*(c.r+P.rad); P.vy=.6; P.facing=Math.atan2(-w.s*Math.sin(w.a),w.s*Math.cos(w.a)); if(Math.random()<.7)g.fx.burst({x:P.pos.x,y:P.pos.y+P.jy+1,z:P.pos.z},0x8fd8ff,2,1,.5,.35); } }
      else if(P.wallCd<=0&&!P.slam){ const vx=P.vel.x,vz=P.vel.z; if(vx*vx+vz*vz>16)for(const c of g.world.colliders){ if(c.r<.7)continue; const dx=P.pos.x-c.x,dz=P.pos.z-c.z,d=Math.hypot(dx,dz); if(d<c.r+P.rad+.35&&d>1e-4&&-(vx*dx+vz*dz)/d>2){ P.wall={c,a:Math.atan2(dz,dx),s:(dx*vz-dz*vx)>0?1:-1,t:1.6}; P.vy=.6; P.dj=false; P.ad=false; g.fx.ring(P.pos,0x8fd8ff,1.6,.3); break; } } } }
    if(P.jy>0&&!P.dead&&P.state!=='dodge'&&P.state!=='cast'){
      if(!P.ad&&!P.slam&&I.hit('ShiftLeft')){ P.ad=true; const dd=mv||{x:Math.sin(P.facing),z:Math.cos(P.facing)}; P.fm={vx:dd.x*26,vz:dd.z*26,t:.3}; P.vy=Math.max(P.vy,3); g.fx.ring(P.pos,0x8fd8ff,2,.3); g.sfx?.play('dodge'); }   /* impulso aéreo */
      else if(!P.slam&&I.hit('KeyC')||!P.slam&&I.hit('ControlLeft')){ P.slam=true; P.vy=-34; P.fm=null; g.fx.ring(P.pos,0xff9a3c,2,.3); }   /* golpe de aterrizaje */
      else if(!P.slam&&P.vy<0&&I.down('KeyF')&&P.dj){ P.vy=Math.max(P.vy,-3.2); P.glide=true; } else P.glide=false; }
    if(P.jy>0){ P.vy-=(P.wall?0:P.glide?10:36)*dt; P.jy+=P.vy*dt; if(P.jy<=0){ P.jy=0; P.vy=0; P.dj=false; P.ad=false; P.wall=null; g.fx.ring(P.pos,0xcfe4ff,1.4,.25);
      if(P.slam){ P.slam=false; g.fx.ring(P.pos,0xff9a3c,5,.5); g.fx.burst({x:P.pos.x,y:P.pos.y+.3,z:P.pos.z},0xffb35a,30,6,4,.7); g.fx.shake=Math.max(g.fx.shake,.6); g.sfx?.play('boss'); enemiesIn(g,e=>{ const dx=e.pos.x-P.pos.x,dz=e.pos.z-P.pos.z,d=Math.hypot(dx,dz); if(d<5.5+e.rad){ dealToEnemy(g,e,{mult:2.4*(1+(0)),element:'impact',kb:{x:dx/(d||1),z:dz/(d||1),f:6},poise:e.def_.poiseMax*.6,energy:3}); } }); } } } P.pos.y+=P.jy||0; P.anim.air=P.jy>0?1:0; P.anim.aim=(P.wlist()[P.wi||0].kind==='gun'&&(P.gunT>0||P.state==='shoot'))?1:0; P.anim.wpn=WSET[P.state==='attack'&&P.wlist()[P.wi].kind==='gun'?(P.mi||1):P.wi||0].id;
    const sp=Math.hypot(P.vel.x,P.vel.z);
    if(P.state==='free'&&mv&&P.stag<=0){ P.facing=Math.atan2(P.vel.x,P.vel.z); }
    if(P.gunT>0&&(P.state==='free'||P.state==='shoot'))P.facing=P.gunFace;
    const cur=P.wrap.rotation.y; P.wrap.rotation.y=cur+angDiff(cur,P.facing)*Math.min(1,dt*16);
    P.anim.walk=Math.min(1,sp/RUN)*(P.state==='dodge'?0:1); P.anim.dodge=P.state==='dodge'; P.anim.charging=P.state==='charge'; { const A=P.anim; A.air=P.jy>0; A.vy=P.vy; A.dj=P.dj; A.slide=P.state==='slide'; A.slam=!!P.slam; A.reload=P.reload>0?1:0; A.reloadDur=P.reloadDur; A.aim=P.gunT>0?1:0; A.dead=P.dead; } pose(P.anim,dt);
    if(P.state==='charge'){ P.h.rig.armR.rotation.x=-2.4; P.h.rig.body.rotation.x=.15; }
    if(P.state==='dodge'){ P.h.rig.body.rotation.x=.7; }
    if(P.state==='slide'){ P.h.rig.body.rotation.x=-.8; }
  }
  startAttack(){ const P=this,cb=P.mcombo(); P.combo=P.comboT>0&&P.combo>=0?(P.combo+1)%cb.length:0; const c=cb[P.combo]; P.g.sfx?.play('sw_'+(P.wlist()[P.wi]?.id||'melee'));
    P.state='attack'; P.buf=false; P.hitDone=false; P.anim.atk={t:0,dur:c.dur,hitAt:c.hit,kind:c.pose,side:c.side,clip:'c_'+(P.wlist()[P.mi||1]?.id||'melee')+'_'+P.combo}; let d=P.aim(), ls=c.lunge*1.5;
    /* magnetismo: se orienta al enemigo más cercano en el cono frontal y frena el impulso para no pasarse */
    const t=nearestEnemy(P.g,P.pos,7.5,d,.9); if(t){ const dx=t.pos.x-P.pos.x, dz=t.pos.z-P.pos.z, l=Math.hypot(dx,dz)||1; d={x:dx/l,z:dz/l}; P.facing=Math.atan2(d.x,d.z); ls=Math.max(0,Math.min(ls,(l-t.rad-1.4)*7)); }
    P.vel.x+=d.x*ls; P.vel.z+=d.z*ls; P.g.fx.shake=Math.max(P.g.fx.shake,.12); }
  fireGun(W,WM){ const P=this,g=P.g,d=P.aim(); P.gunFace=P.facing; P.gunT=.7; P.ammo[P.wi]--; g.sfx?.play('w_'+W.id); P.rateT=W.rate/(1+(WM.rate||0)); P.state='shoot'; P.stateT=0; P.shootDur=Math.max(.1,P.rateT*1.3);
    const dbl=W.id==='dual'&&((P.gc=(P.gc||0)+1)%4===0), n=(W.pellets||1)+Math.floor(WM.pel||0)+(dbl?1:0), sp=W.spread*(1-Math.min(.85,WM.spread||0)), pierce=(W.pierce||0)+Math.floor(WM.pierce||0), mult=W.mult*(1+(WM.dmg||0));
    for(let i=0;i<n;i++){ const a=(n>1&&W.pellets?(Math.random()-.5)*2:(Math.random()-.5)*2)*sp+(n>1&&!W.pellets?(i-(n-1)/2)*.08:0), c=Math.cos(a), s=Math.sin(a), dx=d.x*c-d.z*s, dz=d.x*s+d.z*c;
      g.projectiles.add({x:P.pos.x+dx*.9,y:P.pos.y+1.3,z:P.pos.z+dz*.9,dx,dz,speed:W.speed,mult,element:W.el,from:'player',r:W.r,life:W.life,size:W.size,pierce:pierce||undefined}); }
    P.anim.atk={t:0,dur:.18,hitAt:.3,kind:'cast',side:(P.gc||0)%2?-1:1}; P.anim.kick=1; if(dbl)g.fx.ring?.({x:P.pos.x+d.x*.9,y:P.pos.y+1.3,z:P.pos.z+d.z*.9},P.cls.accent,1.2,.25); g.fx.burst({x:P.pos.x+d.x*.9,y:P.pos.y+1.3,z:P.pos.z+d.z*.9},P.cls.accent,2,2,1,.2); g.fx.shake=Math.max(g.fx.shake,.03+(W.pellets?.04:0)); g.sfx?.play('shot'); }
  meleeHit(c){ const g=this.g,P=this,d=P.dir(), el=c.el||'physical'; const org={x:P.pos.x,z:P.pos.z}; let hit=0; const last=P.combo===P.mcombo().length-1, WM=P.wmods(P.mi||1), rg=c.range*(1+(WM.rng||0));
    g.fx.slash({x:P.pos.x,y:P.pos.y,z:P.pos.z},d,last?P.cls.accent:0xcfe4ff,rg*.85,.2,1.1); if(last)g.fx.shake=Math.max(g.fx.shake,.3);
    enemiesIn(g,e=>{ if(inCone(org,d,rg+e.rad,c.half,e.pos,0)){ hit++; dealToEnemy(g,e,{mult:c.mult*(1+(WM.dmg||0)),element:el,kb:{x:d.x,z:d.z,f:c.kb},poise:last?e.def_.poiseMax*.5:undefined,energy:2.5}); } });
    if(hit){ g.fx.hitstop=Math.max(g.fx.hitstop,Math.min(.1,.035+.02*c.mult)); g.fx.shake=Math.max(g.fx.shake,.08+.05*c.mult); } }
  startDodge(mv){ const P=this; P.state='dodge'; P.stateT=0; P.iframes=.3; P.dodgeCd=DODGE_CD; P.anim.atk=null; P.combo=-1; P.chargeT=0; P.buf=false;
    const d=mv||{x:-Math.sin(P.facing),z:-Math.cos(P.facing)}; P.dodgeDir=d; if(mv)P.facing=Math.atan2(d.x,d.z); P.g.ui.pulse(5); P.g.fx.ring(P.pos,0x8fd8ff,1.5,.25); }
}
