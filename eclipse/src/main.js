import * as THREE from '../vendor/three.module.min.js';
import {ENEMIES, CAMPS, ARENA, ELEMENTS, clamp} from './data.js?v=17';
import {REGIONS_DEF, DIFF, campMobs, campLevel, bossType} from './regions.js?v=17';
import {Activity, grant, updateEvents} from './activities.js?v=17';
import {Quests} from './quests.js?v=17';
import {WorldUI} from './worldui.js?v=17';
import {Sfx, loadCfg, saveCfg} from './audio.js?v=17';
import {Input, setupTouch} from './input.js?v=17';
import {buildWorld, H, PAL0} from './world.js?v=17';
import {FX} from './fx.js?v=17';
import {Zones, Projectiles, applyHit, releaseToken} from './combat.js?v=17';
import {Player} from './player.js?v=17';
import {spawnEnemy, updateEnemy} from './enemies.js?v=17';
import {UI} from './ui.js?v=17';
import {Allies} from './allies.js?v=17';
import {Loot} from './loot.js?v=17';
import {Station} from './station.js?v=17';
import {rollDrops} from './crafting.js?v=17';
import {loadNecro} from './glbmodel.js?v=17';
import {Post} from './post.js?v=17';

const canvas=document.getElementById('c'), TEST=location.search.includes('test');
const renderer=new THREE.WebGLRenderer({canvas,antialias:true,powerPreference:'high-performance'}); renderer.setPixelRatio(Math.min(devicePixelRatio,1.75)); renderer.shadowMap.enabled=true; renderer.shadowMap.type=THREE.PCFSoftShadowMap; renderer.outputColorSpace=THREE.SRGBColorSpace;
const scene=new THREE.Scene(), camera=new THREE.PerspectiveCamera(58,1,.1,600);
const g={THREE,scene,camera,renderer,ARENA,enemies:[],orbs:[],tokens:0,maxTokens:2,time:0,bossDead:false,input:new Input(canvas),started:false};
g.TEST=TEST; g.cfg=loadCfg(TEST); g.post=new Post(renderer); g.sfx=new Sfx(g); renderer.shadowMap.enabled=true; g.applyCfg=()=>{ g.baseRatio=Math.min(devicePixelRatio,[1,2.5,3][g.cfg.q]); g.dynS=Math.min(g.dynS||1,1); renderer.setPixelRatio(g.baseRatio*g.dynS); renderer.setSize(innerWidth,innerHeight,false); g.input.sens=g.cfg.sens; g.post.set(g.cfg.anime&&g.cfg.q>0); g.post.resize(); if(g.world?.sun)g.world.sun.castShadow=g.cfg.shadows; g.sfx.apply(); saveCfg(g); };
await loadNecro();
g.region=0; g.mode='open'; g.dm=DIFF[0]; g.eventT=90; g.world=buildWorld(scene,PAL0,'open'); g.fx=new FX(scene); g.zones=new Zones(g); g.projectiles=new Projectiles(g); g.allies=new Allies(g); g.loot=new Loot(g); g.player=new Player(g); g.station=new Station(g,0); g.ui=new UI(g); if(g.input.touch)setupTouch(g); g.ui.rebuild(); g.dm=DIFF[g.player.save.diff||0]; g.quest=new Quests(g); g.wui=new WorldUI(g); g.reward=(r,s)=>grant(g,r,s);
g.unlocked=r=>r===0||!!(g.player.save.bossKills||{})[r-1];
g.timers=[]; g.later=(t,fn)=>g.timers.push({t,fn});
g.minions=()=>g.enemies.filter(e=>e.minion&&!e.dead).length;
g.alertGroup=e=>{ if(e.boss)return; for(const o of g.enemies) if(!o.dead&&!o.boss&&o.group===e.group&&o.state==='idle'&&Math.hypot(o.pos.x-e.pos.x,o.pos.z-e.pos.z)<26){ o.aggro=true; } };
g.applyDot=(e,amt,el)=>{ applyHit(g,e,amt*(e.def_.resist[el]??1),el,false,''); };
// ---- campamentos / jefe de la región actual ----
let camps=[];
function fillCamp(c){ const mobs=campMobs(g.region,c); c.list=mobs.map((t,k)=>{ const a=k/mobs.length*6.28+Math.random(), r=2.5+Math.random()*3; return spawnEnemy(g,t,c.x+Math.cos(a)*r,c.z+Math.sin(a)*r,campLevel(g.region,c),'c'+c.id); }); c.respawnAt=0; }
function spawnRegion(){ camps=CAMPS.map((c,i)=>({...c,id:i,list:[],respawnAt:0})); camps.forEach(fillCamp); const R=REGIONS_DEF[g.region]; const boss=spawnEnemy(g,bossType(g.region),ARENA.x,ARENA.z-4,g.region?R.lvl[1]:4,'boss'); boss.facing=0; g.boss=boss; }
// viaje: libera mundo/estación/enemigos y construye la región (open) o una arena plana (instance)
g.loadWorld=(r,mode='open')=>{ for(const e of g.enemies){ scene.remove(e.root); e.root.traverse(o=>{ o.geometry?.dispose(); const m=o.material; if(m)[].concat(m).forEach(x=>x.dispose()); }); } g.enemies.length=0;
  for(const o of g.orbs){ scene.remove(o.m); o.m.material.dispose(); } g.orbs.length=0; g.loot.clear(); g.zones.clear(); g.projectiles.clear(); g.allies.clear(); g.timers.length=0; g.tokens=0; g.ambush=null; g.eventT=90+Math.random()*60;
  g.station?.dispose(); g.world?.dispose(); g.region=r; g.mode=mode; g.bossDead=false; g.boss=null; g.dm=DIFF[g.player.save.diff||0]; g.ui.bossE=null; document.getElementById('boss').style.display='none'; document.getElementById('victory').style.display='none';
  g.world=buildWorld(scene,REGIONS_DEF[r].pal,mode); const inst=mode==='instance'; g.world.sun.castShadow=g.cfg.shadows;
  g.station=new Station(g,r,inst?{forge:false,nodes:g.pendingNodes||0,chests:0,inst:true}:{}); g.pendingNodes=0; camps=[]; if(!inst)spawnRegion();
  const P=g.player; P.pos.set(0,0,inst?30:3); P.reset(); camera.position.set(0,6,P.pos.z+14); g.ui.treeHint(); };
g.travel=r=>{ g.activity=null; document.getElementById('act').style.display='none'; g.loadWorld(r,'open'); g.ui.msg(REGIONS_DEF[r].name.toUpperCase()); };
g.startActivity=(type,r)=>{ g.activity=null; g.pendingNodes=type==='recoleccion'?26:0; g.loadWorld(r,'instance'); g.activity=new Activity(g,type,r); };
g.endActivity=()=>{ const r=g.activity.region; g.activity=null; document.getElementById('act').style.display='none'; g.loadWorld(r,'open'); };
g.toggleCfg=on=>{ on=on??g.menu!=='cfg'; if(on&&!g.started)return; menuOpen('cfg',on); if(on)g.ui.cfgRender(); };
g.toggleMap=on=>{ on=on??g.menu!=='map'; if(on&&(!g.started||g.player.dead||g.activity))return; menuOpen('map',on); if(on)g.wui.render(); };
g.loadWorld(0,'open');
// ---- orbes de recuperación ----
const orbG=new THREE.OctahedronGeometry(.28);
function dropOrb(p,type){ const m=new THREE.Mesh(orbG,new THREE.MeshBasicMaterial({color:type==='hp'?0x5dff8a:0x5cb8ff})); m.position.set(p.x+(Math.random()-.5)*1.5,p.y+.8,p.z+(Math.random()-.5)*1.5); scene.add(m); g.orbs.push({m,type,t:0,life:25}); }
g.killEnemy=e=>{ if(e.dead)return; e.dead=true; e.deadT=0; e.state='dead'; e.anim.atk=null; releaseToken(g,e); g.zones.cancelOf(e); const P=g.player;
  const xp=Math.round(e.def_.xp*(1+.3*(e.level-1))); P.gainXp(xp); g.ui.float(e.pos,'+'+xp+' XP','xp',e.h+.4);
  g.fx.burst({x:e.pos.x,y:e.pos.y+e.h*.5,z:e.pos.z},e.def_.accent,e.boss?120:24,e.boss?14:6,5,.9); if(e.boss)g.fx.ring(e.pos,0xff4fa0,16,1.2);
  if(!e.minion){ g.loot.dropFrom(e); rollDrops(g,e); }
  const n=e.boss?6:1; for(let i=0;i<n;i++){ if(Math.random()<(e.boss?1:.32))dropOrb(e.pos,'hp'); if(Math.random()<(e.boss?1:.28))dropOrb(e.pos,'en'); }
  g.sfx?.play('kill'); g.activity?.onKill?.(e); g.quest.emit('kill',e);
  if(e.boss){ g.bossDead=true; g.fx.shake=1; g.enemies.forEach(o=>{ if(o.minion&&!o.dead)g.killEnemy(o); }); g.projectiles.clear(); g.zones.clear(); g.onBossKilled(e); }
  const c=camps.find(c=>c.list.includes(e)); if(c&&c.list.every(o=>o.dead)) c.respawnAt=g.time+35; };
g.onBossKilled=e=>{ const rg=e.def_.region, sv=g.player.save; const first=!(sv.bossKills||{})[rg]; (sv.bossKills=sv.bossKills||{})[rg]=((sv.bossKills||{})[rg]||0)+1; g.player.persist();
  if(g.activity)return; const nx=REGIONS_DEF[rg+1]; g.later(1.8,()=>{ g.ui.victory(`${e.def_.name} ha caído.`+(first&&nx?` <b>Región desbloqueada: ${nx.name}</b> (abre el Mapa)`:'')); if(first&&nx)g.ui.msg('REGIÓN DESBLOQUEADA'); }); };
g.onPlayerDeath=()=>{ if(g.activity&&g.activity.state!=='over'){ g.activity.onDeath(); return; } g.ui.death(true); if(document.exitPointerLock&&!TEST)document.exitPointerLock(); };
g.respawn=()=>{ const P=g.player; g.timers.length=0; g.allies.clear(); P.pos.set(0,0,3); P.reset(); g.projectiles.clear(); g.zones.clear(); g.tokens=0; g.ui.death(false);
  for(const e of g.enemies){ if(e.dead)continue; e.hasToken=false; if(e.boss){ e.state='idle'; e.hp=e.maxHp; e.phase=0; e.atk=null; e.anim.atk=null; e.pos.set(ARENA.x,H(ARENA.x,ARENA.z-4),ARENA.z-4); e.facing=0; g.ui.bossE=null; document.getElementById('boss').style.display='none'; }
    else if(e.minion){ e.dead=true; e.deadT=9; } else if(e.state!=='idle'){ e.state='idle'; e.aggro=false; e.atk=null; e.anim.atk=null; } } };
// ---- bucle ----
function resize(){ renderer.setSize(innerWidth,innerHeight,false); g.post?.resize(); camera.aspect=innerWidth/innerHeight; camera.updateProjectionMatrix(); } addEventListener('resize',resize); resize();
const startEl=document.getElementById('start'), treeEl=document.getElementById('tree'), invEl=document.getElementById('inv'), craftEl=document.getElementById('craft'), worldEl=document.getElementById('world'), cfgEl=document.getElementById('cfg');
g.showClassSelect=()=>{ g.menu='class'; startEl.style.display='flex'; startEl.querySelector('h2').textContent=g.started?'PAUSA · CAMBIAR DE CLASE':'ELIGE TU CLASE'; document.querySelectorAll('.card').forEach(c=>c.classList.toggle('sel',c.dataset.id===g.player.cid)); if(g.input.locked&&!g.input.touch)document.exitPointerLock(); };
g.selectClass=id=>{ if(id!==g.player.cid)g.player.setClass(id); g.menu=null; begin(); };
const menuOpen=(name,on)=>{ g.menu=on?name:null; treeEl.style.display=on&&name==='tree'?'flex':'none'; invEl.style.display=on&&name==='inv'?'flex':'none'; craftEl.style.display=on&&name==='craft'?'flex':'none'; worldEl.style.display=on&&name==='map'?'flex':'none'; cfgEl.style.display=on&&name==='cfg'?'flex':'none'; if(on){ if(g.input.locked&&!g.input.touch)document.exitPointerLock(); } else { g.ui.treeHint(); if(!g.input.touch&&!TEST)canvas.requestPointerLock?.(); } };
g.toggleTree=on=>{ on=on??g.menu!=='tree'; if(on&&(!g.started||g.player.dead))return; menuOpen('tree',on); if(on)g.ui.tree(); };
g.toggleCraft=on=>{ on=on??g.menu!=='craft'; if(on&&(!g.started||g.player.dead))return; menuOpen('craft',on); if(on)g.ui.craft.render(); };
g.toggleInv=on=>{ on=on??g.menu!=='inv'; if(on&&(!g.started||g.player.dead))return; menuOpen('inv',on); if(on)g.ui.inv.render(); };
const begin=()=>{ g.sfx.init(); g.applyCfg(); g.started=true; startEl.style.display='none'; if(g.input.touch){ document.documentElement.requestFullscreen?.().catch(()=>{}); screen.orientation?.lock?.('landscape').catch(()=>{}); } else canvas.requestPointerLock?.(); };
g.showClassSelect(); if(TEST){ g.started=true; g.menu=null; startEl.style.display='none'; }
addEventListener('keydown',e=>{ if(e.code==='KeyR'&&g.player.dead)g.respawn(); if(e.code==='KeyT')g.toggleTree(); if(e.code==='KeyI')g.toggleInv(); if(e.code==='KeyM')g.toggleMap(); if(e.code==='KeyE'){ if(g.menu==='craft')g.toggleCraft(false); else g.station.interact(); } });
document.getElementById('retry').onclick=()=>{ g.respawn(); canvas.requestPointerLock?.(); };
document.addEventListener('pointerlockchange',()=>{ if(g.started&&!g.input.locked&&!g.player.dead&&!g.bossDead&&!TEST&&!g.menu){ g.showClassSelect(); startEl.querySelector('h2').textContent='PAUSA'; } });
const clock=new THREE.Clock(); let acc=0;
function step(rdt){
  if(g.fx.hitstop>0){ g.fx.hitstop-=rdt; rdt*=.06; } const dt=Math.min(rdt,.05); g.time+=dt; const I=g.input;
  for(let i=g.timers.length-1;i>=0;i--){ const T=g.timers[i]; T.t-=dt; if(T.t<=0){ g.timers.splice(i,1); T.fn(); } }
  I.update(dt); g.player.update(dt);
  for(const e of g.enemies) updateEnemy(g,e,dt);
  for(let i=g.enemies.length-1;i>=0;i--) if(g.enemies[i].gone) g.enemies.splice(i,1);
  g.zones.update(dt); g.projectiles.update(dt); g.allies.update(dt); g.loot.update(dt); g.station.update(dt); g.fx.update(dt);
  for(const c of camps) if(c.respawnAt&&g.time>=c.respawnAt) fillCamp(c);
  g.activity?.update(dt); updateEvents(g,dt);
  // orbes
  const P=g.player; for(let i=g.orbs.length-1;i>=0;i--){ const o=g.orbs[i]; o.t+=dt; o.life-=dt; o.m.rotation.y+=dt*3; o.m.position.y+=Math.sin(o.t*4)*.004;
    const dx=P.pos.x-o.m.position.x,dz=P.pos.z-o.m.position.z,d=Math.hypot(dx,dz);
    if(d<5&&!P.dead){ o.m.position.x+=dx/d*14*dt; o.m.position.z+=dz/d*14*dt; o.m.position.y+=(P.pos.y+1-o.m.position.y)*dt*6; }
    if(d<1.1&&!P.dead){ if(o.type==='hp')P.heal(P.stats.maxHp*.12); else P.en=Math.min(P.stats.maxEn,P.en+30); g.fx.burst(o.m.position,o.type==='hp'?0x5dff8a:0x5cb8ff,8,3,2,.4); o.life=0; }
    if(o.life<=0){ scene.remove(o.m); o.m.material.dispose(); g.orbs.splice(i,1); } }
  // cámara
  const cd=g.input; const tx=P.pos.x,ty=P.pos.y+1.9,tz=P.pos.z, cp=Math.cos(cd.pitch), dist=g.input.touch?7.8:9.5;
  const f=cd.fwd; let cx=tx-f.x*cp*dist, cy=ty+Math.sin(cd.pitch)*dist, cz=tz-f.z*cp*dist; cy=Math.max(cy,H(cx,cz)+1.2);
  const k=1-Math.pow(.0005,dt); camera.position.x+=(cx-camera.position.x)*k; camera.position.y+=(cy-camera.position.y)*k; camera.position.z+=(cz-camera.position.z)*k;
  const sh=g.fx.shake*.35; camera.position.x+=(Math.random()-.5)*sh; camera.position.y+=(Math.random()-.5)*sh;
  camera.lookAt(tx+f.x*2.5,ty-.3,tz+f.z*2.5);
  if(g.camO){ camera.position.copy(g.camO.p); camera.lookAt(g.camO.l); }
  g.world.update(g.time,P.pos); g.ui.update(dt); I.endFrame();
}
// resolución dinámica: si el fotograma tarda >24 ms baja el ratio de píxel (hasta 55 %); si va holgado (<15 ms) lo sube de nuevo
const dyn={t:0,n:0,cd:0,up:0};
function dynRes(raw){ if(TEST||!g.started||g.paused||raw>.25)return; dyn.t+=raw; dyn.n++; dyn.cd-=raw; if(dyn.n<45)return; const avg=dyn.t/dyn.n; dyn.t=dyn.n=0; if(dyn.cd>0)return;
  const s0=g.dynS||1; let s=s0; dyn.up-=avg*45; if(avg>.024){ s=Math.max(.55,s0-.15); dyn.up=12; } else if(avg<.0185&&dyn.up<=0)s=Math.min(1,s0+.1); if(s!==s0){ g.dynS=s; dyn.cd=1.5; renderer.setPixelRatio(g.baseRatio*s); renderer.setSize(innerWidth,innerHeight,false); g.post.resize(); } }
function loop(){ requestAnimationFrame(loop); const rdt=Math.min(clock.getDelta(),.1); dynRes(rdt);
  if(g.started&&!g.menu&&(g.input.locked||TEST||g.player.dead||g.bossDead)&&!g.paused) step(rdt); else clock.getDelta();
  if(g.post.on)g.post.render(scene,camera); else renderer.render(scene,camera); }
camera.position.set(0,6,14); loop(); window.__E=g; window.__step=step;
