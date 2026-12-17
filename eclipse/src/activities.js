import {REGIONS_DEF, variantOf, mobType, bossType, DIFF, regMat} from './regions.js?v=51';
import {spawnEnemy} from './enemies.js?v=51';
import {addMat, discover, BP, MATS} from './crafting.js?v=51';
import {generateItem} from './items.js?v=51';
import {H} from './world.js?v=51';
import {ZONES} from './zones.js?v=51';
import {ENEMIES} from './data.js?v=51';
import {rollMod} from './mods.js?v=51';
// Actividades de farmeo (instancias planas) + sistema de recompensas rotativas A-D + eventos del mundo.
const $=id=>document.getElementById(id), cl=(v,a,b)=>Math.max(a,Math.min(b,v)), pick=a=>a[Math.floor(Math.random()*a.length)];
const ring=(a,b)=>{ const t=Math.random()*6.283, r=a+Math.random()*(b-a); return [Math.cos(t)*r,Math.sin(t)*r]; };
export const ROT=['A · Materiales comunes','B · Componentes raros','C · Plano y equipo','D · Botín especial'];
export const ACTS={
  survival:{n:'Supervivencia',i:'⏳',d:'Rondas de 60 s contra oleadas crecientes. Tras cada ronda: extrae o arriesga más botín.'},
  exterminio:{n:'Exterminio',i:'☠',d:'Oleadas cada vez mayores: elimina a todos para completar la ronda.'},
  defensa:{n:'Defensa',i:'🛡',d:'Protege el Cristal Ancestral de las oleadas. Si cae, pierdes la mitad del botín.'},
  cronometrado:{n:'Desafío cronometrado',i:'⏱',d:'Cuota de bajas antes de que se acabe el tiempo; cada ronda es más exigente.'},
  portal:{n:'Portal dimensional',i:'🌀',d:'Enemigos de otra región con modificadores aleatorios. Botín ×1.5.'},
  mazmorra:{n:'Mazmorra',i:'🏰',d:'5 salas: combate, trampas, minijefe, tesoro y jefe final. Cofres y botín por sala.'},
  elite:{n:'Mazmorra élite',i:'💀',d:'La mazmorra con todos los enemigos élite. Botín ×1.5 y mejores objetos.'},
  jefe:{n:'Caza de jefe',i:'👑',d:'Duelo en arena cerrada contra el jefe de la región. Botín exclusivo del jefe.'},
  infiltracion:{n:'Infiltración',i:'🥷',d:'Hackea 3 consolas sin dar la alarma. Sigilo perfecto = recompensa extra.'},
  mision:{n:'Misión de extracción',i:'🚁',d:'Hordas sin fin: cumple el objetivo (exterminio o hackeo) y llega al punto de extracción antes de caer. Botín completo + un mod garantizado.'},
  ascension:{n:'Ascensión',i:'⚡',d:'Duelo contra tu reflejo maligno.',hidden:1},
  cueva:{n:'Cueva Xeno',i:'🕳',d:'Cavernas infestadas: 5 cámaras.',hidden:1},
  recoleccion:{n:'Recolección',i:'⛏',d:'80 s para recolectar los nodos de la región. Más nodos, mejores rondas.'},
};
// ---------- recompensas ----------
export const newPend=()=>({mats:{},items:[],bps:[],xp:0,ess:0});
export function addPend(p,q){ for(const k in q.mats)p.mats[k]=(p.mats[k]||0)+q.mats[k]; p.items.push(...q.items); p.bps.push(...q.bps); p.xp+=q.xp; p.ess+=q.ess; }
export function rewardFor(g,region,round,mult=1){ const P=g.player, D=g.dm, R=REGIONS_DEF[region], q=newPend(), ph=(round-1)%4, k=mult*(1+D.loot)*(1+.25*Math.floor((round-1)/4)), n=(a,b)=>Math.max(1,Math.round((a+Math.random()*(b-a))*k));
  const M=x=>regMat(region,x), ilvl=Math.max(P.level,R.lvl[0])+D.ilvl, cls=P.cls.base||P.cid, mat=(id,a,b)=>{ q.mats[id]=(q.mats[id]||0)+n(a,b); };
  if(ph===0){ mat(M('a'),6,10); mat(M('b'),3,5); q.xp=20*(region+1)*k; }
  else if(ph===1){ mat(M('c'),2,4); mat(M('d'),1,2); mat('aleacion',1,2); q.xp=35*(region+1)*k; }
  else if(ph===2){ mat(M('b'),4,7); q.xp=50*(region+1)*k; const c=BP.filter(b=>!P.save.bp[b.id]&&!b.src.onlyBoss&&(b.src.region===region||region===0&&(b.src.enemy||b.src.gather))); if(c.length&&Math.random()<.4*(1+D.loot))q.bps.push(pick(c).id); q.items.push(generateItem({ilvl,min:2,bonus:1,cls})); }
  else { mat(M('d'),2,4); mat('aleacion',2,3); q.xp=70*(region+1)*k; q.ess=30*k; q.items.push(generateItem({ilvl,min:3,bonus:1.5,cls})); if(Math.random()<.2*(1+D.loot))q.items.push(generateItem({ilvl,slot:'weapon',cls,rarity:4})); }
  return q; }
export function commit(g,q){ const P=g.player; for(const [id,n] of Object.entries(q.mats))addMat(P,id,n); for(const it of q.items)P.addItem(it); for(const id of q.bps)discover(P,id); if(q.xp)P.gainXp(Math.round(q.xp)); P.save.ess+=Math.round(q.ess||0); P.persist(); }
export const pendText=q=>[...Object.entries(q.mats).map(([id,n])=>MATS[id].i+'×'+n),q.items.length?'🎁'+q.items.length:'',q.bps.length?'📜'+q.bps.length+' plano(s)':'',q.xp?Math.round(q.xp)+' XP':''].filter(Boolean).join(' · ')||'nada';
export function grant(g,region,src){ const q=src==='chest'?rewardFor(g,region,1+(Math.random()<.5?1:0),.8):rewardFor(g,region,2+(Math.random()<.4?1:0),1); if(Math.random()<.5)q.items.push(generateItem({ilvl:Math.max(g.player.level,REGIONS_DEF[region].lvl[0]),min:2,bonus:.5})); commit(g,q); g.ui.msg((src==='chest'?'COFRE: ':'EVENTO: ')+pendText(q)); return q; }
// ---------- UI de resultados ----------
export function overlay(g,title,body,btns){ g.menu='act'; $('auT').textContent=title; $('auB').innerHTML=body; const b=$('auBtn'); b.innerHTML=''; for(const [t,fn] of btns){ const x=document.createElement('button'); x.className='btn'; x.textContent=t; x.onclick=()=>{ $('actui').style.display='none'; g.menu=null; if(!g.input.touch&&!g.TEST)g.renderer.domElement.requestPointerLock?.(); fn(); }; b.appendChild(x); } $('actui').style.display='flex'; if(g.input.locked&&!g.input.touch)document.exitPointerLock(); }
// ---------- actividad ----------
const KINDS=a=>{ const r=Math.random(), br=Math.min(.35,.15+.04*a.round); return r<br?'brute':r<br+.3?'archer':'grunt'; };
const T={
 ascension:{ init(a){ const g=a.g, P=g.player, L=g.ladder(), hi=L?REGIONS_DEF[L].lvl[1]:ZONES[3].lvl[1]; a.L=L; a.lvl=cl(Math.max(P.level,hi)+1,1,30);
      ENEMIES.doppel={...ENEMIES.boss,name:'Tu reflejo maligno',hp:1900+170*L,dmg:30,def:20+4*L,speed:5.3,windup:.7,recover:.75,scale:1.12,region:0,zone:0,zkey:'doppel',doppel:1,horns:false,color:0x1a0a22,accent:0xff2a55,resist:{},kit:[['cleave','charge','barrage'],['ring','slam'],['meteors','charge','cleave']]}; delete ENEMIES.doppel.minion;
      const b=spawnEnemy(g,'doppel',0,-12,a.lvl,'boss',{model:P.evilModel()}); b.facing=0; b.maxHp=b.hp=b.maxHp*(1+.04*L); g.boss=b; a.boss=b; g.ui.msg('ASCENSIÓN '+(L+1)); },
    upd(a){ if(a.boss.dead&&a.state==='run'){ a.state='end'; const g=a.g, sv=g.player.save; sv.asc=Math.max(sv.asc||0,a.L+1); g.player.persist(); addPend(a.pend,rewardFor(g,a.region,3,1.4+.15*a.L)); addPend(a.pend,rewardFor(g,a.region,4,1.4+.15*a.L)); g.quest?.emit('asc',a.L); g.ui.msg('ASCENSIÓN SUPERADA'); g.later(2.6,()=>a.finish(true,'Has vencido a tu reflejo. <b>Siguiente zona desbloqueada</b>: usa el portal violeta.')); } }, hud:a=>'Ascensión · vence a tu reflejo maligno' },
 survival:{ init(a){ a.dur=60; a.startRound(); }, upd(a,dt){ a.rt+=dt; a.sp-=dt; if(a.sp<=0&&a.alive()<6+2*a.round){ a.wave(1+(a.round>2?1:0)); a.sp=Math.max(1.4,4.5-a.round*.45)*(a.mod?.spawn||1); } if(a.rt>=a.dur)a.endRound(); }, hud:a=>`Ronda ${a.round} · ${Math.ceil(a.dur-a.rt)} s · bajas ${a.kills}` },
 portal:{ init(a){ const un=REGIONS_DEF.filter(r=>r.id!==a.region&&a.g.unlocked(r.id)); a.mobR=un.length?pick(un).id:a.region; const M=[{n:'Fortalecidos',hp:1.5},{n:'Golpes brutales',dmg:1.4},{n:'Horda',spawn:.55},{n:'Élite',elite:1}], m=[]; while(m.length<2){ const x=pick(M); if(!m.includes(x))m.push(x); } a.mod=Object.assign({},...m); a.modN=m.map(x=>x.n).join(' + '); a.mult=1.5;
      a.g.dm={...a.g.dm,hp:a.g.dm.hp*(a.mod.hp||1),dmg:a.g.dm.dmg*(a.mod.dmg||1)}; a.g.ui.msg('PORTAL: '+REGIONS_DEF[a.mobR].name.toUpperCase()); a.dur=60; a.startRound(); }, upd(a,dt){ T.survival.upd(a,dt); }, hud:a=>`Portal (${a.modN}) · Ronda ${a.round} · ${Math.ceil(a.dur-a.rt)} s` },
 exterminio:{ init(a){ a.startRound(); }, upd(a){ if(a.todo&&!a.alive())a.endRound(); }, start(a){ a.todo=8+2*a.round; a.wave(a.todo); }, hud:a=>`Ronda ${a.round} · enemigos ${a.alive()}` },
 defensa:{ init(a){ const hp=1500*(1+.35*a.tier); a.crystal={x:0,z:0,r:2.2,hp,max:hp}; const g=a.g, THREE=g.THREE, m=new THREE.Mesh(new THREE.OctahedronGeometry(1.6),new THREE.MeshBasicMaterial({color:0x7fe8ff})); m.scale.y=1.8; m.position.set(0,2.4,0); g.world.root.add(m); a.cm=m; g.world.colliders.push({x:0,z:0,r:2}); a.startRound(); },
   start(a){ a.todo=6+2*a.round; a.wave(Math.ceil(a.todo/2)); a.later=a.todo-Math.ceil(a.todo/2); }, upd(a,dt){ a.cm.rotation.y+=dt; const c=a.crystal; if(a.later>0&&a.alive()<=2){ a.wave(a.later); a.later=0; } if(a.todo&&!a.alive()&&!a.later){ c.hp=Math.min(c.max,c.hp+c.max*.3); a.endRound(); } if(c.hp<=0)a.fail('El Cristal Ancestral ha caído'); },
   hud:a=>`Ronda ${a.round} · Cristal ${Math.max(0,Math.round(a.crystal.hp/a.crystal.max*100))}% · enemigos ${a.alive()}` },
 cronometrado:{ init(a){ a.startRound(); }, start(a){ a.dur=Math.max(50,95-6*a.round); a.quota=10+3*a.round; a.k0=a.kills; a.wave(6); }, upd(a,dt){ a.rt+=dt; const done=a.kills-a.k0; if(done>=a.quota){ a.endRound(); return; } if(a.alive()<6)a.wave(2); if(a.rt>=a.dur)a.finish(a.round>1,'Tiempo agotado'); }, hud:a=>`Ronda ${a.round} · ${Math.ceil(a.dur-a.rt)} s · bajas ${a.kills-a.k0}/${a.quota}` },
 cueva:{ init(a){ a.room=-1; a.nextRoom(); }, upd(a,dt){ a.dungeon(dt); }, hud:a=>`${a.g.cave.n} · Cámara ${a.room+1}/5` },
 mazmorra:{ init(a){ a.room=-1; a.nextRoom(); }, upd(a,dt){ a.dungeon(dt); }, hud:a=>`Sala ${a.room+1}/5 · ${['Combate','Trampas','Minijefe','Tesoro','Jefe final'][a.room]}${a.elite?' · ÉLITE':''}` },
 jefe:{ init(a){ a.boss=a.spawnBoss(); a.g.ui.msg('CAZA DE JEFE'); }, upd(a){ if(a.boss.dead&&a.state==='run'){ a.state='end'; a.g.later(2.6,()=>{ addPend(a.pend,rewardFor(a.g,a.region,3,1.2)); addPend(a.pend,rewardFor(a.g,a.region,4,1.2)); a.finish(true,'Jefe derrotado'); }); } }, hud:a=>'Derrota a '+a.boss.def_.name },
 infiltracion:{ init(a){ const R=Math.random; a.hacked=0; for(let i=0;i<3;i++){ const ang=i*2.094+.5, x=Math.cos(ang)*34, z=Math.sin(ang)*34; a.console(x,z);
      for(let k=0;k<4;k++){ const e=spawnEnemy(a.g,mobType(a.region,k?'grunt':'archer',a.g.sz),x+(R()-.5)*14,z+(R()-.5)*14,a.lvl,'i'+i+k); e.aggroR=7; } }
    for(let k=0;k<4;k++){ const [x,z]=ring(8,22); const e=spawnEnemy(a.g,mobType(a.region,'grunt',a.g.sz),x,z,a.lvl,'ip'+k); e.aggroR=7; } a.g.ui.msg('INFILTRACIÓN: hackea 3 consolas'); }, upd(a){ }, hud:a=>`Consolas ${a.hacked}/3 · ${a.alarm?'¡ALARMA!':'Sigilo intacto'}` },
 recoleccion:{ init(a){ a.nodeCd=1e9; a.got=0; a.dur=80; a.nodes0=a.g.station.nodes.length; }, upd(a,dt){ a.rt+=dt; a.sp-=dt; if(a.sp<=0){ a.wave(1); a.sp=12; } if(a.rt>=a.dur||a.got>=a.nodes0){ const n=a.got; for(let r=1;r<=(n>=20?4:n>=14?3:n>=8?2:n>=3?1:0);r++)addPend(a.pend,rewardFor(a.g,a.region,r,.9)); a.finish(n>=3,n+' nodos recolectados'); } }, hud:a=>`Nodos ${a.got} · ${Math.ceil(a.dur-a.rt)} s` },
};
const OBJ=['exterminio','hackeo','captura','rescate','sabotaje','defensa'];
T.mision={ init(a){ a.obj=pick(OBJ); a.ph='obj'; a.t=0; a.hs=1; a.cap=14+4*a.tier; a.hacked=0; a.bossT=70; const g=a.g, at=(i,n,r0=18,r1=32)=>{ const an=i*6.283/n+Math.random()*.6, r=r0+Math.random()*(r1-r0); return [Math.cos(an)*r,Math.sin(an)*r]; };
   const O={ exterminio(){ a.quota=30+8*a.tier; g.ui.msg('MISIÓN: ELIMINA A LA HORDA ('+a.quota+')'); },
     hackeo(){ for(let i=0;i<3;i++){ const [x,z]=at(i,3); a.console(x,z); a.guard(x,z,3); } g.ui.msg('MISIÓN: HACKEA 3 CONSOLAS'); },
     captura(){ const [x,z]=at(0,1,24,34), e=spawnEnemy(g,mobType(a.region,'brute',a.sz),x,z,a.lvl+2,'tgt'); a.mk(e,3.5,1.5); a.tgt=e; a.guard(x,z,4); a.tb=a.beacon(x,z,0xff5a5a); g.ui.msg('MISIÓN: CAPTURA AL OBJETIVO MARCADO'); },
     rescate(){ const [x,z]=at(0,1,22,34), grp=a.beacon(x,z,0x7fffa0,14); a.guard(x,z,3); const p={x,z,label:'Liberar al rehén',mesh:grp,fn:()=>{ p.done=true; grp.visible=false; a.resc=0; a.wave(4,{lite:1}); g.ui.msg('¡ALARMA! RESISTE 20 s'); g.sfx?.play('boss'); }}; a.points.push(p); g.ui.msg('MISIÓN: RESCATA AL REHÉN'); },
     sabotaje(){ a.cores=[]; for(let i=0;i<3;i++){ const [x,z]=at(i,3); const m=new g.THREE.Mesh(new g.THREE.OctahedronGeometry(1.1),new g.THREE.MeshBasicMaterial({color:0xff9a3c})); m.position.set(x,H(x,z)+1.6,z); g.world.root.add(m); a.cores.push({x,z,m,p:0,done:false}); a.guard(x,z,3); } g.ui.msg('MISIÓN: SABOTEA 3 REACTORES (permanece cerca)'); },
     defensa(){ const hp=1300*(1+.35*a.tier); a.crystal={x:0,z:0,r:2.2,hp,max:hp}; const m=new g.THREE.Mesh(new g.THREE.OctahedronGeometry(1.6),new g.THREE.MeshBasicMaterial({color:0x7fe8ff})); m.scale.y=1.8; m.position.set(0,2.4,0); g.world.root.add(m); a.cm=m; g.world.colliders.push({x:0,z:0,r:2}); a.dT=0; g.ui.msg('MISIÓN: PROTEGE EL CRISTAL 75 s'); } };
   O[a.obj](); a.wave(8,{lite:1}); },
 upd(a,dt){ a.t+=dt; const ex=a.ph==='ext'?1.5:1, cap=Math.round((a.cap+Math.floor(a.t/45)*2)*ex), al=a.alive(), g=a.g, P=g.player.pos; a.hs-=dt;
   if(a.hs<=0&&al<cap){ a.wave(Math.min(cap-al,3+Math.floor(a.t/30)),{lite:1}); a.hs=Math.max(2.2,6-a.t/40)/ex; }
   if((a.bossT-=dt)<=0){ a.bossT=70; a.wave(1,{kind:'brute'}); g.ui.msg('¡REFUERZOS PESADOS!'); }
   if(a.ph!=='obj')return;
   if(a.obj==='exterminio'&&a.kills>=a.quota)a.objDone();
   else if(a.obj==='captura'){ if(a.tb)a.tb.position.set(a.tgt.pos.x,a.tgt.pos.y,a.tgt.pos.z); if(a.tgt.dead){ a.tb.visible=false; a.objDone(); } }
   else if(a.obj==='rescate'&&a.resc!==undefined){ a.resc+=dt; if(a.resc>=20)a.objDone(); }
   else if(a.obj==='sabotaje'){ let n=0; for(const c of a.cores){ if(!c.done){ if(Math.hypot(P.x-c.x,P.z-c.z)<3.4)c.p+=dt; else c.p=Math.max(0,c.p-dt*.5); c.m.rotation.y+=dt*2; c.m.scale.setScalar(1-.4*c.p/6); if(c.p>=6){ c.done=true; c.m.material.color.set(0x40ff70); g.fx.burst({x:c.x,y:2,z:c.z},0xff9a3c,30,6,4,.7); g.ui.msg('REACTOR SABOTEADO'); } } if(c.done)n++; } a.sab=n; if(n>=3)a.objDone(); }
   else if(a.obj==='defensa'){ a.cm.rotation.y+=dt; a.dT+=dt; if(a.crystal.hp<=0)a.fail('El Cristal Ancestral ha caído'); else if(a.dT>=75)a.objDone(); } },
 hud:a=>{ const g=a.g, P=g.player.pos, d=(x,z)=>Math.round(Math.hypot(x-P.x,z-P.z)); if(a.ph==='ext')return `EXTRACCIÓN · ve al punto marcado (${d(a.ex.x,a.ex.z)} m) · enemigos ${a.alive()}`;
   return {exterminio:()=>`Horda · bajas ${a.kills}/${a.quota}`,hackeo:()=>`Hackeo · consolas ${a.hacked}/3`,captura:()=>`Captura · objetivo a ${d(a.tgt.pos.x,a.tgt.pos.z)} m`,rescate:()=>a.resc===undefined?'Rescate · llega al rehén':`Rescate · resiste ${Math.max(0,Math.ceil(20-a.resc))} s`,sabotaje:()=>`Sabotaje · reactores ${a.sab||0}/3 · carga ${a.cores.filter(c=>!c.done).map(c=>Math.round(c.p/6*100)+'%').join(' ')}`,defensa:()=>`Defensa · Cristal ${Math.max(0,Math.round(a.crystal.hp/a.crystal.max*100))}% · ${Math.max(0,Math.ceil(75-a.dT))} s`}[a.obj]()+` · enemigos ${a.alive()}`; } };
T.elite=T.mazmorra;
export class Activity {
  constructor(g,type,region){ this.g=g; this.type=type; this.region=region; this.R=REGIONS_DEF[region]; this.sz=g.sz||0; this.tier=g.player.save.diff||0; this.pend=newPend(); this.round=0; this.rt=0; this.kills=0; this.sp=0; this.points=[]; this.state='run'; this.alarm=false; this.mult=1; this.elite=type==='elite'; this.nodeCd=90;
    const R=this.R; const LV=region===0?ZONES[this.sz].lvl:R.lvl; this.lvl=cl(Math.round(LV[0]+(LV[1]-LV[0])*(.5+.25*this.tier)),1,30); this.mobR=region; this.T=T[type]; this.T.init(this); }
  alive(){ return this.g.enemies.filter(e=>!e.dead&&!e.gone).length; }
  wave(n,o={}){ const g=this.g; for(let i=0;i<n;i++){ const [x,z]=ring(26,38), e=spawnEnemy(g,variantOf(mobType(this.mobR,o.kind||KINDS(this),this.sz),o.lite?.15:.25),x,z,this.lvl+(o.up||0),'a'); e.aggro=true; e.state='chase'; if(this.elite||o.elite||this.mod?.elite)this.mk(e,2.2,1.4); else if(o.lite&&e.def_.kind!=='brute'){ e.hp=e.maxHp=e.maxHp*.55; } } }
  mk(e,h,d){ e.hp=e.maxHp=e.maxHp*h; e.bdmg*=d; e.elite=true; e.root.scale.multiplyScalar(1.12); }
  spawnBoss(){ const g=this.g, b=spawnEnemy(g,this.region===0?ZONES[this.sz].boss:bossType(this.region),0,-12,this.region===0?ZONES[this.sz].lvl[1]+1:this.R.lvl[1],'boss'); b.facing=0; g.boss=b; if(this.elite)this.mk(b,1.3,1.2); return b; }
  console(x,z){ const g=this.g, m=new g.THREE.Mesh(new g.THREE.BoxGeometry(1.2,1.8,.8),new g.THREE.MeshLambertMaterial({color:0x2a3a5a,emissive:0x2a8aff})); m.position.set(x,H(x,z)+.9,z); g.world.root.add(m);
    const p={x,z,label:'Hackear consola',mesh:m,fn:()=>{ p.done=true; m.material.emissive.set(0x40ff70); this.hacked++; g.ui.msg('CONSOLA HACKEADA '+this.hacked+'/3'); if(this.hacked>=3&&this.type==='mision'){ this.objDone(); return; }
      if(this.hacked>=3){ addPend(this.pend,rewardFor(g,this.region,1,1)); addPend(this.pend,rewardFor(g,this.region,2,1)); addPend(this.pend,rewardFor(g,this.region,3,1)); if(!this.alarm){ addPend(this.pend,rewardFor(g,this.region,4,1.2)); g.ui.msg('¡SIGILO PERFECTO!'); } this.finish(true,'Infiltración completada'); } }}; this.points.push(p); }
  onAggro(e){ if(this.type!=='infiltracion'||this.alarm)return; this.alarm=true; this.g.ui.msg('¡ALARMA!'); for(const o of this.g.enemies)if(!o.dead&&!o.boss){ o.aggro=true; o.aggroR=undefined; } }
  onGather(){ this.got++; }
  onKill(e){ if(!e.minion)this.kills++; }
  targetFor(e){ const c=this.crystal; if(!c||c.hp<=0)return null; const P=this.g.player.pos; return Math.hypot(c.x-e.pos.x,c.z-e.pos.z)<Math.hypot(P.x-e.pos.x,P.z-e.pos.z)+8?{x:c.x,z:c.z,y:0}:null; }
  zoneFired(z){ const c=this.crystal; if(c&&c.hp>0&&z.dmg>0&&this.g.zones.hits(z,c,c.r)){ c.hp-=z.dmg; this.g.fx.burst({x:c.x,y:2,z:c.z},0x7fe8ff,6,3,2,.4); } }
  projHit(p){ const c=this.crystal; if(c&&c.hp>0&&Math.hypot(c.x-p.x,c.z-p.z)<c.r+p.r){ c.hp-=p.dmg; return true; } return false; }
  startRound(){ this.round++; this.rt=0; this.sp=0; this.g.ui.msg('RONDA '+this.round); this.T.start?.(this); }
  endRound(){ const g=this.g, q=rewardFor(g,this.region,this.round,this.mult); addPend(this.pend,q); this.state='prompt'; for(const e of g.enemies)if(!e.dead&&!e.boss){ e.dead=true; e.deadT=1.8; }
    overlay(g,`RONDA ${this.round} SUPERADA`,`<p>Recompensa ${ROT[(this.round-1)%4]}:<br><b>${pendText(q)}</b></p><p>Botín acumulado: <b>${pendText(this.pend)}</b></p><p style="color:#9a90b8;font-size:13px">Si caes en combate pierdes la mitad del botín acumulado. Siguiente: ${ROT[this.round%4]}</p>`,
      [['EXTRAER',()=>this.finish(true,'Botín extraído')],['CONTINUAR',()=>{ this.state='run'; this.startRound(); }]]); }
  guard(x,z,n){ const R=Math.random; for(let k=0;k<n;k++){ const e=spawnEnemy(this.g,mobType(this.region,k?'grunt':'archer',this.sz),x+(R()-.5)*12,z+(R()-.5)*12,this.lvl,'g'+k); e.aggroR=7; } }
  beacon(x,z,color,h=40){ const g=this.g, T3=g.THREE, grp=new T3.Group(), col=new T3.Mesh(new T3.CylinderGeometry(1.4,1.4,h,20,1,true),new T3.MeshBasicMaterial({color,transparent:true,opacity:.35,depthWrite:false,side:T3.DoubleSide})); col.position.y=h/2; const rg=new T3.Mesh(new T3.RingGeometry(2.4,3,32),new T3.MeshBasicMaterial({color,side:T3.DoubleSide})); rg.rotation.x=-Math.PI/2; rg.position.y=.1; grp.add(col,rg); grp.position.set(x,H(x,z),z); g.world.root.add(grp); return grp; }
  // --- misión de extracción: objetivo -> punto de extracción ---
  objDone(){ if(this.ph!=='obj')return; const g=this.g; this.ph='ext'; addPend(this.pend,rewardFor(g,this.region,1,1)); addPend(this.pend,rewardFor(g,this.region,2,1)); const P=g.player.pos, a=Math.atan2(-P.z,-P.x)+(Math.random()-.5)*.8, x=Math.cos(a)*36, z=Math.sin(a)*36;
    const grp=this.beacon(x,z,0x7fe8ff);
    const p={x,z,label:'Extraer',mesh:grp,fn:()=>{ p.done=true; grp.visible=false; addPend(this.pend,rewardFor(g,this.region,3,1.2)); addPend(this.pend,rewardFor(g,this.region,4,1.2)); g.player.addMod(rollMod(false)); this.finish(true,'¡Extracción completada! Mod garantizado'); }}; this.ex=p; this.points.push(p); g.ui.msg('OBJETIVO CUMPLIDO · ¡LLEGA A LA EXTRACCIÓN!'); g.sfx?.play('boss'); }
  // --- mazmorra ---
  nextRoom(){ const g=this.g; this.room++; this.rt=0; this.state='run'; this.cleared=false; this.traps=0; const r=this.room; g.player.pos.set(0,0,30); g.ui.msg('SALA '+(r+1)+'/5');
    if(r===0)this.wave(6+2*this.tier); else if(r===1){ this.wave(4); this.traps=1; } else if(r===2){ this.wave(4,{kind:'grunt'}); const [x,z]=ring(10,20), e=spawnEnemy(g,mobType(this.mobR,'brute',this.sz),x,z,this.lvl+2,'mini'); e.aggro=true; e.state='chase'; this.mk(e,3,1.4); g.ui.msg('MINIJEFE'); }
    else if(r===3){ this.wave(3,{elite:true}); for(let i=0;i<2;i++){ const [x,z]=ring(10,22); this.chest(x,z); } } else { this.boss=this.spawnBoss(); g.ui.msg('JEFE FINAL'); } }
  chest(x,z){ const g=this.g, m=new g.THREE.Mesh(new g.THREE.BoxGeometry(1.2,.8,.8),new g.THREE.MeshLambertMaterial({color:0xd8a030,emissive:0x6a4000})); m.position.set(x,.4,z); g.world.root.add(m);
    const p={x,z,label:'Abrir cofre del tesoro',mesh:m,fn:()=>{ p.done=true; m.visible=false; const q=rewardFor(g,this.region,2+(Math.random()<.5?1:0),1); addPend(this.pend,q); g.fx.burst({x,y:1,z},0xffd36a,24,6,4,.7); g.ui.msg('COFRE: '+pendText(q)); }}; this.points.push(p); }
  dungeon(dt){ const g=this.g; if(this.state!=='run')return; this.rt+=dt;
    if(this.traps&&this.rt>1.5){ this.rt=0; const P=g.player.pos; g.zones.add({shape:'circle',x:P.x+(Math.random()-.5)*5,z:P.z+(Math.random()-.5)*5,r:3.2,delay:1.2,dmg:16*(1+.09*this.lvl)*g.dm.dmg,element:this.R.el}); }
    const clear=this.alive()===0&&!this.points.some(p=>!p.done); if(!clear||this.cleared)return; this.cleared=true;
    if(this.room<4){ addPend(this.pend,rewardFor(g,this.region,this.room+1,(this.elite?1.5:1)*.8)); g.ui.msg('SALA SUPERADA'); g.later(2.5,()=>this.nextRoom()); }
    else { addPend(this.pend,rewardFor(g,this.region,3,this.elite?1.8:1.2)); addPend(this.pend,rewardFor(g,this.region,4,this.elite?1.8:1.2)); g.later(2.4,()=>this.finish(true,'Mazmorra completada')); } }
  update(dt){ if(this.state!=='run')return; this.T.upd(this,dt); const h=$('act'); h.style.display='block'; h.textContent=this.T.hud(this)+(Object.keys(this.pend.mats).length||this.pend.items.length?'  ·  Botín: '+pendText(this.pend):''); }
  // --- fin ---
  finish(win,why){ if(this.state==='over')return; const g=this.g; this.state='over'; commit(g,this.pend); if(win){ g.quest?.emit('act',this.region,this.type); if(this.type==='cueva')g.quest?.emit('cave',this.region); }
    overlay(g,(win?'COMPLETADO · ':'FIN · ')+ACTS[this.type].n.toUpperCase(),`<p>${why}</p><p>Botín obtenido: <b>${pendText(this.pend)}</b></p>`,[['VOLVER A '+this.R.name.toUpperCase(),()=>g.endActivity()]]); }
  fail(why){ if(this.state==='over')return; const p=this.pend; for(const k in p.mats)p.mats[k]=Math.floor(p.mats[k]/2); p.items=p.items.filter((_,i)=>i%2===0); p.xp=Math.round(p.xp/2); p.ess/=2; this.g.player.dead=false; this.g.ui.death(false); this.finish(false,why+' — conservas la mitad del botín'); }
  onDeath(){ this.fail('Has caído'); }
}
// ---------- eventos del mundo: emboscadas ----------
export function updateEvents(g,dt){ if(g.mode!=='open'||g.activity||g.menu||g.player.dead)return; const ev=g.ambush;
  if(ev){ if(ev.list.every(e=>e.dead)){ g.ambush=null; g.eventT=110+Math.random()*90; grant(g,g.region,'event'); g.quest?.emit('event',g.region); } return; }
  g.eventT-=dt; if(g.eventT>0)return; const P=g.player.pos; if(Math.hypot(P.x-g.ARENA.x,P.z-g.ARENA.z)<g.ARENA.r+10||g.enemies.some(e=>!e.dead&&e.state!=='idle'&&!e.boss)){ g.eventT=15; return; }
  const R=REGIONS_DEF[g.region], list=[]; for(let i=0;i<4;i++){ const a=i*1.57+Math.random(), x=P.x+Math.cos(a)*16, z=P.z+Math.sin(a)*16, e=spawnEnemy(g,mobType(g.region,i===0?'brute':i%2?'grunt':'archer',g.sz),x,z,Math.min(30,R.lvl[0]+2),'amb'); e.aggro=true; e.state='chase'; list.push(e); }
  g.ambush={list}; g.ui.msg('¡EMBOSCADA!'); }
