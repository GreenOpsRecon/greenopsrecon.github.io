import * as THREE from '../vendor/three.module.min.js';
import {ENEMIES, CAMPS, ARENA, ELEMENTS, clamp} from './data.js?v=52';
import {REGIONS_DEF, DIFF, variantOf, campMobs, campLevel, bossType} from './regions.js?v=52';
import {Activity, grant, updateEvents, overlay} from './activities.js?v=52';
import {ZONES, zoneMob, loadArchi, zoneCache, ensureIsland, applyLayout} from './zones.js?v=52';
import {loadForest, forestCache, FZONE} from './forest.js?v=52';
import {drawMap} from './minimap.js?v=52';
import {Story} from './story.js?v=52';
import {QMark} from './qmark.js?v=52';
import {THEME,THEMES} from './maps.js?v=52';
import {CAVES} from './cave.js?v=52';
import {Quests} from './quests.js?v=52';
import {WorldUI} from './worldui.js?v=52';
import {Sfx, loadCfg, saveCfg} from './audio.js?v=52';
import {Input, setupTouch} from './input.js?v=52';
import {buildWorld, H, PAL0} from './world.js?v=52';
import {buildHub, loadHubAssets} from './hub.js?v=52';
import {buildShip25, loadShip25} from './ship25.js?v=52';
const HUB3D=new URLSearchParams(location.search).has('hub3d');   // ?hub3d = interior 3D antiguo en primera persona
import {FX} from './fx.js?v=52';
import {Zones, Projectiles, applyHit, releaseToken} from './combat.js?v=52';
import {Player} from './player.js?v=52';
import {spawnEnemy, updateEnemy} from './enemies.js?v=52';
import {loadAliens} from './alien.js?v=52';
import {loadClips} from './clipmodel.js?v=52';
import {Juice} from './juice.js?v=52';
import {UI} from './ui.js?v=52';
import {Allies} from './allies.js?v=52';
import {Loot} from './loot.js?v=52';
import {Station, FORGE} from './station.js?v=52';
import {rollDrops} from './crafting.js?v=52';
import {loadNecro} from './glbmodel.js?v=52';
import {loadHero,heroReady} from './hero.js?v=52';
import {Post} from './post.js?v=52';

const canvas=document.getElementById('c'), TEST=location.search.includes('test');
const renderer=new THREE.WebGLRenderer({canvas,antialias:true,powerPreference:'high-performance'}); renderer.setPixelRatio(Math.min(devicePixelRatio,1.75)); renderer.shadowMap.enabled=true; renderer.shadowMap.type=THREE.PCFSoftShadowMap; renderer.outputColorSpace=THREE.SRGBColorSpace;
const scene=new THREE.Scene(), camera=new THREE.PerspectiveCamera(58,1,.1,600); scene.userData.cam=camera;
const g={THREE,scene,camera,renderer,ARENA,enemies:[],orbs:[],tokens:0,maxTokens:2,time:0,bossDead:false,input:new Input(canvas),started:false};
g.TEST=TEST; g.cfg=loadCfg(TEST); g.post=new Post(renderer); g.sfx=new Sfx(g); renderer.shadowMap.enabled=true; g.applyCfg=()=>{ g.baseRatio=Math.min(devicePixelRatio,[1,1.5,2][g.cfg.q]); g.dynS=Math.min(g.dynS||1,1); renderer.setPixelRatio(g.baseRatio*g.dynS); renderer.setSize(innerWidth,innerHeight,false); g.input.sens=g.cfg.sens; g.post.set(g.cfg.anime&&g.cfg.q>0&&!g.world?.ortho); g.post.resize(); if(g.world?.sun)g.world.sun.castShadow=g.cfg.shadows; g.sfx.apply(); saveCfg(g); };
BOOT.stage(.02,'Cargando personaje'); await loadHero(); if(!heroReady())await loadNecro(); BOOT.stage(.3,'Ensamblando personaje');
// pantalla completa (solo táctil; debe pedirse dentro de un gesto) y clase elegida mientras aún carga la nave
const goFull=()=>{ if(!g.input.touch)return; const d=document.documentElement; if(!document.fullscreenElement)try{ (d.requestFullscreen||d.webkitRequestFullscreen)?.call(d)?.catch?.(()=>{}); }catch(e){} screen.orientation?.lock?.('landscape').catch(()=>{}); };
g.region=0; g.mode='open'; g.dm=DIFF[0]; g.eventT=90; g.world=buildWorld(scene,PAL0,'open'); g.fx=new FX(scene); g.juice=new Juice(g); g.zones=new Zones(g); g.projectiles=new Projectiles(g); g.allies=new Allies(g); g.loot=new Loot(g); g.player=new Player(g); g.station=new Station(g,0); g.ui=new UI(g); if(g.input.touch)setupTouch(g); g.ui.rebuild(); g.dm=DIFF[g.player.save.diff||0]; g.quest=new Quests(g); g.wui=new WorldUI(g); g.reward=(r,s)=>grant(g,r,s);
// escalera de 7 zonas = regiones 0-6 (la zona 1 son las 4 islas del archipiélago). Cada Ascensión superada (save.asc) abre la siguiente.
const asc=()=>g.player.save.asc||0; g.sz=0; g.spawn={x:0,z:3};
g.ladder=(r=g.region)=>r; g.unlocked=r=>r<=1||asc()>=r; g.zoneOK=()=>true; g.bossKey=L=>L?L:'z3'; g.bossDown=L=>!!(g.player.save.bossKills||{})[g.bossKey(L)];
g.zoneName=(r=g.region,z=g.sz)=>r?REGIONS_DEF[r].name:ZONES[z].name;
{ const sv=g.player.save, bk=sv.bossKills||{}; for(let r=6;r>=2;r--)if(bk[r-1]){ sv.asc=Math.max(sv.asc||0,r); break; } sv.asc=Math.min(Math.max(sv.asc||0,1),6); }   // partidas antiguas: conservan las regiones ya abiertas
g.timers=[]; g.later=(t,fn)=>g.timers.push({t,fn});
g.minions=()=>g.enemies.filter(e=>e.minion&&!e.dead).length;
g.alertGroup=e=>{ if(e.boss)return; for(const o of g.enemies) if(!o.dead&&!o.boss&&o.group===e.group&&o.state==='idle'&&Math.hypot(o.pos.x-e.pos.x,o.pos.z-e.pos.z)<26){ o.aggro=true; } };
g.applyDot=(e,amt,el)=>{ applyHit(g,e,amt*(e.def_.resist[el]??1),el,false,''); };
// ---- campamentos / jefe de la región actual ----
let camps=[];
function fillCamp(c){ const zn=g.region===0?ZONES[g.sz]:null, mobs=zn?c.mob.map(k=>zoneMob(g.sz,k)):campMobs(g.region,c), lv=zn?Math.min(zn.lvl[1],zn.lvl[0]+c.lvl-1):campLevel(g.region,c); c.list=mobs.map((t,k)=>{ const a=k/mobs.length*6.28+Math.random(), r=2.5+Math.random()*3; let x=c.x+Math.cos(a)*r, z=c.z+Math.sin(a)*r; if(g.world.field)[x,z]=g.world.field.nearest(x,z); return spawnEnemy(g,variantOf(t,.18),x,z,lv,'c'+c.id); }); c.respawnAt=0; }
function spawnRegion(){ camps=CAMPS.map((c,i)=>({...c,id:i,list:[],respawnAt:0})); camps.forEach(fillCamp); const R=REGIONS_DEF[g.region]; const zn=g.region===0?ZONES[g.sz]:null, boss=spawnEnemy(g,zn?zn.boss:bossType(g.region),ARENA.x,ARENA.z-4,zn?zn.lvl[1]+1:R.lvl[1],'boss'); boss.facing=0; g.boss=boss; }
// viaje: libera mundo/estación/enemigos y construye la región (open) o una arena plana (instance)
const clearEnemies=()=>{ for(const e of g.enemies){ scene.remove(e.root); e.root.traverse(o=>{ o.geometry?.dispose(); const m=o.material; if(m)[].concat(m).forEach(x=>x.dispose()); }); } g.enemies.length=0; };
let hubA=null;
g.loadWorld=(r,mode='open',sz=g.sz)=>{ g.landFx=g.mode==='hub'&&mode==='open'; clearEnemies();
  for(const o of g.orbs){ scene.remove(o.m); o.m.material.dispose(); } g.orbs.length=0; g.loot.clear(); g.zones.clear(); g.projectiles.clear(); g.allies.clear(); g.timers.length=0; g.tokens=0; g.ambush=null; g.eventT=90+Math.random()*60;
  g.station?.dispose(); g.world?.dispose(); g.region=r; g.mode=mode; g.bossDead=false; g.boss=null; g.dm=DIFF[g.player.save.diff||0]; g.ui.bossE=null; document.getElementById('boss').style.display='none'; document.getElementById('victory').style.display='none';
  /* sin archipiélago cargado (p.ej. sin red) → región procedural */ const Z=mode==='open'?r===0?zoneCache():r===1?forestCache():null:null; if(Z){ g.sz=r===0?Math.min(sz,3):0; Z.open=()=>true; } let zp=Z?{...REGIONS_DEF[r].pal,sky:(r?FZONE:ZONES[0]).pal.sky,fog:(r?FZONE:ZONES[0]).pal.fog,accent:(r?FZONE:ZONES[0]).pal.accent}:REGIONS_DEF[r].pal; if(mode==='instance'&&g.theme&&r>=1){ const T=THEMES[g.theme]; zp={...zp,sky:T.sky,fog:T.fog,accent:T.accent,g:T.g,theme:g.theme}; } if(mode==='instance'&&g.cave)Object.assign(zp={...zp},{sky:g.cave.sky,fog:g.cave.fog,accent:g.cave.glow,cave:g.cave});
  g.world=mode==='hub'?(HUB3D?buildHub(scene,hubA):buildShip25(scene,hubA)):buildWorld(scene,zp,mode,Z,g.sz); const inst=mode==='instance', L=g.world.layout; Object.assign(FORGE,L?L.forge:{x:7,z:2}); g.spawn=inst?{x:0,z:30}:L?{x:L.spawn.x,z:L.spawn.z}:{x:0,z:3}; g.world.sun.castShadow=g.cfg.shadows;
  g.station=new Station(g,r,inst?{forge:false,nodes:g.pendingNodes||0,chests:0,inst:true}:mode==='hub'?{forge:false,nodes:0,chests:0,inst:true}:{layout:g.world.layout}); g.pendingNodes=0; camps=[]; if(!inst&&mode!=='hub')spawnRegion();
  const P=g.player; P.pos.set(g.spawn.x,0,g.spawn.z); P.pos._ok=null; P.reset(); camera.position.set(g.spawn.x,P.pos.y+6,g.spawn.z+14); g.ui.treeHint();
  { const hub=mode==='hub'; g.input.pmin=hub?-1.2:-.1; if(!g.world.ortho){ camera.fov=hub?72:58; camera.updateProjectionMatrix(); } P.wrap.visible=!hub||!!g.world.ortho; if(g.world.ortho){ g.post.on=false; } else g.post.set(g.cfg.anime&&g.cfg.q>0); document.body.classList.toggle('hub',hub); if(hub){ g.input.pitch=0; g.input.yaw=Math.PI/2; } else if(g.input.pitch<0)g.input.pitch=.38; } };
// cruzar un puente cambia de isla: se liberan los enemigos de la anterior y se pueblan campamentos/jefe/estación de la nueva
g.setIsland=k=>{ const Z=zoneCache(); if(!Z||g.mode!=='open'||g.region!==0||k===g.sz)return; const L=Z.isl[k].layout; clearEnemies(); g.zones.clear(); g.projectiles.clear(); g.allies.clear(); g.ambush=null; g.sz=k; g.bossDead=false; g.boss=null; g.ui.bossE=null; document.getElementById('boss').style.display='none';
  applyLayout(L); Object.assign(ARENA,L.arena); Object.assign(FORGE,L.forge); g.spawn={x:L.spawn.x,z:L.spawn.z}; g.world.layout=L; g.world.setIsland?.(k); g.station.dispose(); g.station=new Station(g,0,{layout:L}); spawnRegion(); g.ui.msg(ZONES[k].name.toUpperCase()); const sv=g.player.save; sv.zone=k; g.player.persist(); };
const loadEl=document.createElement('div'); loadEl.style.cssText='position:fixed;inset:0;display:none;align-items:center;justify-content:center;background:#0a0618;color:#e8d8ff;font:600 22px Georgia,serif;letter-spacing:.2em;z-index:99'; document.body.appendChild(loadEl);
g.travel=async(r,sz=0)=>{ g.activity=null; document.getElementById('act').style.display='none'; if(r===1)await Promise.all([loadAliens(),loadClips()]); if(r===0){ loadEl.textContent='CARGANDO '+ZONES[sz].name.toUpperCase()+'…'; loadEl.style.display='flex'; try{ await loadArchi(); await ensureIsland(sz); }catch(e){ loadEl.style.display='none'; g.ui.msg('No se pudo cargar la zona'); console.error(e); return; } loadEl.style.display='none'; }
  if(r===1){ loadEl.textContent='CARGANDO '+FZONE.name.toUpperCase()+'…'; loadEl.style.display='flex'; try{ await loadForest(); }catch(e){ console.warn('Zona 2 glTF no disponible; mundo procedural',e); } loadEl.style.display='none'; }
  if(r===0){ const Zc=zoneCache(); if(Zc)Zc.onReady=k=>g.world.addIsland?.(k); }
  if(!g.input.touch&&!TEST&&g.menu===null)canvas.requestPointerLock?.();
  if(r===0&&g.region===0&&g.mode==='open'&&g.world.field?.isl){ g.setIsland(sz); const P=g.player; P.pos.set(g.spawn.x,0,g.spawn.z); P.pos._ok=null; P.reset(); g.ui.msg(ZONES[sz].name.toUpperCase()); return; }   // dentro del archipiélago: teletransporte
  g.loadWorld(r,'open',sz); const sv=g.player.save; if(r===0){ sv.zone=sz; g.player.persist(); } g.ui.msg(g.zoneName(r,sz).toUpperCase()); if(r===1)for(const k of['talk','console','deploy'])g.quest?.emit('story',1,k); if(r===1)g.later(3,()=>{ const q=g.quest?.cur(); if(q&&g.mode==='open')g.ui.msg('OBJETIVO: '+q.t+' · sigue el ◆ amarillo'); }); };
// nave nodriza (hub): punto de aparición y consola de despliegue
g.loadHub=async()=>{ try{ hubA=hubA||await (HUB3D?loadHubAssets():loadShip25()); }catch(e){ g.ui.msg('Nave no disponible'); console.error(e); return false; } g.activity=null; document.getElementById('act').style.display='none'; g.loadWorld(0,'hub'); g.ui.msg('NAVE NODRIZA · CONSOLA DE DESPLIEGUE'); return true; };
g.startActivity=(type,r,cave)=>{ if(r===1){ loadAliens(); loadClips(); } g.cave=type==='cueva'?CAVES[cave|0]:null; g.theme=g.cave?null:(THEME[type]||'hive'); g.activity=null; g.pendingNodes=type==='recoleccion'?26:0; g.loadWorld(r,'instance'); g.activity=new Activity(g,type,r); };
g.endActivity=()=>{ const r=g.activity.region; g.activity=null; document.getElementById('act').style.display='none'; g.loadWorld(r,'open'); };
// portal de Ascensión: sin jefe caído no se abre; superada la prueba lleva a la siguiente zona
g.gateUse=()=>{ const L=g.ladder(); if(asc()>L){ if(L>=6)return g.ui.msg('HAS COMPLETADO EL CAMINO'); return g.travel(L+1,0); } g.ui.msg(g.quest.bossReady(L)?'Derrota al jefe final de la zona para abrir el portal':'Completa las misiones principales y derrota al jefe final'); };
g.toggleCfg=on=>{ on=on??g.menu!=='cfg'; if(on&&!g.started)return; menuOpen('cfg',on); if(on)g.ui.cfgRender(); };
g.openCave=i=>{ if(!g.started||g.player.dead||g.activity||g.menu)return; g.wui.cv=i; g.wui.tab='cave'; menuOpen('map',true); g.wui.render(); };
g.toggleMap=on=>{ on=on??g.menu!=='map'; if(on&&g.wui.tab==='cave')g.wui.tab='regions'; if(on&&(!g.started||g.player.dead||g.activity))return; menuOpen('map',on); if(on)g.wui.render(); };
BOOT.stage(.35,'Construyendo la nave'); g.sz=Math.min(g.player.save.zone||0,3); if(!await g.loadHub()){ try{ await loadArchi(); await ensureIsland(g.sz); }catch(e){ console.warn('Mapa glTF no disponible; mundo procedural',e); } zoneCache()&&(zoneCache().onReady=k=>g.world.addIsland?.(k)); g.loadWorld(0,'open',g.sz); }
// ---- orbes de recuperación ----
const orbG=new THREE.OctahedronGeometry(.28);
function dropOrb(p,type){ const m=new THREE.Mesh(orbG,new THREE.MeshBasicMaterial({color:type==='hp'?0x5dff8a:0x5cb8ff})); m.position.set(p.x+(Math.random()-.5)*1.5,p.y+.8,p.z+(Math.random()-.5)*1.5); scene.add(m); g.orbs.push({m,type,t:0,life:25}); }
g.killEnemy=e=>{ if(e.dead)return; e.dead=true; e.deadT=0; e.state='dead'; e.anim.atk=null; releaseToken(g,e); g.zones.cancelOf(e); const P=g.player;
  const xp=Math.round(e.def_.xp*(1+.3*(e.level-1))); P.gainXp(xp); g.ui.float(e.pos,'+'+xp+' XP','xp',e.h+.4);
  g.fx.burst({x:e.pos.x,y:e.pos.y+e.h*.5,z:e.pos.z},e.def_.accent,e.boss?120:24,e.boss?14:6,5,.9); if(e.boss)g.fx.ring(e.pos,0xff4fa0,16,1.2);
  if(!e.minion&&!e.def_.doppel){ g.loot.dropFrom(e); rollDrops(g,e); }
  const n=e.boss?6:1; for(let i=0;i<n;i++){ if(Math.random()<(e.boss?1:.32))dropOrb(e.pos,'hp'); if(Math.random()<(e.boss?1:.28))dropOrb(e.pos,'en'); }
  g.sfx?.play('kill'); g.activity?.onKill?.(e); g.quest.emit('kill',e);
  if(e.boss){ g.bossDead=true; g.fx.shake=1; g.juice.cinema(v=>v.set(e.pos.x,e.pos.y+e.h*.4,e.pos.z),{dur:2.6,dist:e.h*2.6,h:e.h*.2,ang:1.1,a0:2.4,fov:10,ts:.22,tsT:1}); g.enemies.forEach(o=>{ if(o.minion&&!o.dead)g.killEnemy(o); }); g.projectiles.clear(); g.zones.clear(); g.onBossKilled(e); }
  const c=camps.find(c=>c.list.includes(e)); if(c&&c.list.every(o=>o.dead)) c.respawnAt=g.time+35; };
g.onBossKilled=e=>{ if(e.def_.doppel)return; const rg=e.def_.zkey&&e.def_.zkey!=='z0'?e.def_.zkey:e.def_.region, sv=g.player.save; const first=!(sv.bossKills||{})[rg]; (sv.bossKills=sv.bossKills||{})[rg]=((sv.bossKills||{})[rg]||0)+1; g.player.persist();
  if(rg>=1&&rg<6&&(sv.asc||0)<rg+1){ sv.asc=rg+1; g.player.persist(); }
  if(g.activity)return; g.later(1.8,()=>{ g.ui.victory(`${e.def_.name} ha caído.`+(first&&rg<6?` <b>${REGIONS_DEF[rg+1].name} desbloqueado</b>: usa el portal violeta para viajar.`:'')); if(first)g.ui.msg('ZONA SIGUIENTE DESBLOQUEADA'); }); };
g.onPlayerDeath=()=>{ if(g.activity&&g.activity.state!=='over'){ g.activity.onDeath(); return; } g.ui.death(true); if(document.exitPointerLock&&!TEST)document.exitPointerLock(); };
g.respawn=()=>{ const P=g.player; g.timers.length=0; g.allies.clear(); P.pos.set(g.spawn.x,0,g.spawn.z); P.pos._ok=null; P.reset(); g.projectiles.clear(); g.zones.clear(); g.tokens=0; g.ui.death(false);
  for(const e of g.enemies){ if(e.dead)continue; e.hasToken=false; if(e.boss){ e.state='idle'; e.hp=e.maxHp; e.phase=0; e.atk=null; e.anim.atk=null; e.pos.set(ARENA.x,H(ARENA.x,ARENA.z-4),ARENA.z-4); e.facing=0; g.ui.bossE=null; document.getElementById('boss').style.display='none'; }
    else if(e.minion){ e.dead=true; e.deadT=9; } else if(e.state!=='idle'){ e.state='idle'; e.aggro=false; e.atk=null; e.anim.atk=null; } } };
// ---- bucle ----
function resize(){ renderer.setSize(innerWidth,innerHeight,false); g.post?.resize(); camera.aspect=innerWidth/innerHeight; camera.updateProjectionMatrix(); } addEventListener('resize',resize); document.addEventListener('fullscreenchange',()=>setTimeout(resize,150)); addEventListener('orientationchange',()=>setTimeout(resize,300)); resize();
addEventListener('touchend',()=>{ if(g.started&&g.input.touch&&!document.fullscreenElement)goFull(); },{passive:true});
const startEl=document.getElementById('start'), treeEl=document.getElementById('tree'), invEl=document.getElementById('inv'), modsEl=document.getElementById('mods'), craftEl=document.getElementById('craft'), worldEl=document.getElementById('world'), cfgEl=document.getElementById('cfg');
g.showClassSelect=()=>{ g.menu='class'; startEl.style.display='flex'; startEl.querySelector('h2').textContent=g.started?'PAUSA':'LISTO PARA DESPLEGAR'; document.querySelectorAll('.card').forEach(c=>c.classList.toggle('sel',c.dataset.id===g.player.cid)); if(g.input.locked&&!g.input.touch)document.exitPointerLock(); };
g.selectClass=id=>{ if(id!==g.player.cid)g.player.setClass(id); g.menu=null; begin(); };
g.story=new Story(g); g.qm=new QMark(g); let mmT=0; const menuOpen=(name,on)=>{ g.menu=on?name:null; treeEl.style.display=on&&name==='tree'?'flex':'none'; invEl.style.display=on&&name==='inv'?'flex':'none'; modsEl.style.display=on&&name==='mods'?'flex':'none'; craftEl.style.display=on&&name==='craft'?'flex':'none'; worldEl.style.display=on&&name==='map'?'flex':'none'; cfgEl.style.display=on&&name==='cfg'?'flex':'none'; if(on){ if(g.input.locked&&!g.input.touch)document.exitPointerLock(); } else { g.ui.treeHint(); if(!g.input.touch&&!TEST)canvas.requestPointerLock?.(); } };
g.toggleTree=on=>{ on=on??g.menu!=='tree'; if(on&&(!g.started||g.player.dead))return; menuOpen('tree',on); if(on)g.ui.tree(); };
g.toggleCraft=on=>{ on=on??g.menu!=='craft'; if(on&&(!g.started||g.player.dead))return; menuOpen('craft',on); if(on)g.ui.craft.render(); };
g.toggleMods=on=>{ on=on??g.menu!=='mods'; if(on&&(!g.started||g.player.dead))return; menuOpen('mods',on); if(on)g.ui.mods.render(); };
g.toggleInv=on=>{ on=on??g.menu!=='inv'; if(on&&(!g.started||g.player.dead))return; menuOpen('inv',on); if(on)g.ui.inv.render(); };
const begin=()=>{ g.sfx.init(); g.applyCfg(); g.started=true; startEl.style.display='none'; if(g.input.touch)goFull(); else try{ canvas.requestPointerLock?.()?.catch?.(()=>{}); }catch(e){} };
g.startGame=()=>{ g.menu=null; begin(); }; BOOT.ready(g.startGame); if(TEST){ g.started=true; g.menu=null; startEl.style.display='none'; }
addEventListener('keydown',e=>{ if(e.code==='KeyR'&&g.player.dead)g.respawn(); if(e.code==='KeyT')g.toggleTree(); if(e.code==='KeyI')g.toggleInv(); if(e.code==='KeyN')g.toggleMods(); if(e.code==='KeyM')g.toggleMap(); if(e.code==='KeyV'&&g.mode==='hub')g.world.toggleView(); if(e.code==='KeyC'&&g.mode==='hub')g.world.togglePerson(); if(e.code==='KeyE'){ if(g.menu==='craft')g.toggleCraft(false); else g.station.interact(); } });
document.getElementById('retry').onclick=()=>{ g.respawn(); canvas.requestPointerLock?.(); };
document.addEventListener('pointerlockchange',()=>{ if(g.started&&!g.input.locked&&!g.player.dead&&!g.bossDead&&!TEST&&!g.menu){ g.showClassSelect(); startEl.querySelector('h2').textContent='PAUSA'; } });
const clock=new THREE.Clock(); let acc=0;
function step(rdt){
  g.rawDt=rdt; if(g.fx.hitstop>0){ g.fx.hitstop-=rdt; rdt*=.06; } rdt*=g.juice.ts; const dt=Math.min(rdt,.05); g.time+=dt; const I=g.input;
  for(let i=g.timers.length-1;i>=0;i--){ const T=g.timers[i]; T.t-=dt; if(T.t<=0){ g.timers.splice(i,1); T.fn(); } }
  I.update(dt); g.player.update(dt);
  { const F=g.world.field; if(F?.isl&&!g.activity&&g.mode==='open'){ const k=F.of(g.player.pos.x,g.player.pos.z); if(k>=0&&k!==g.sz)g.setIsland(k); } }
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
  // cámara (primera persona o exterior en la nave; tercera persona en el resto)
  if(g.world.fpv)g.world.camera(camera,P,I); else {
  const cd=g.input; const tx=P.pos.x,ty=P.pos.y+1.9,tz=P.pos.z, cp=Math.cos(cd.pitch), dist=g.input.touch?7.8:9.5;
  const f=cd.fwd; let cx=tx-f.x*cp*dist, cy=ty+Math.sin(cd.pitch)*dist, cz=tz-f.z*cp*dist; const F=g.world.field; if(F){ cy=Math.min(Math.max(cy,F.top(cx,cz)+1.6),ty+9); let t=1; for(;t>.2;t-=.08){ if(ty+(cy-ty)*t>F.top(tx+(cx-tx)*t,tz+(cz-tz)*t)+1)break; } cx=tx+(cx-tx)*t; cy=ty+(cy-ty)*t; cz=tz+(cz-tz)*t; } { const t=g.juice.pull(tx,ty,tz,cx,cy,cz); if(t<1){ cx=tx+(cx-tx)*t; cy=ty+(cy-ty)*t; cz=tz+(cz-tz)*t; } } cy=Math.max(cy,H(cx,cz)+1.2);
  const k=1-Math.pow(.0005,dt); camera.position.x+=(cx-camera.position.x)*k; camera.position.y+=(cy-camera.position.y)*k; camera.position.z+=(cz-camera.position.z)*k;
  const sh=g.fx.shake*.35; camera.position.x+=(Math.random()-.5)*sh; camera.position.y+=(Math.random()-.5)*sh;
  camera.lookAt(tx+f.x*2.5,ty-.3,tz+f.z*2.5); }
  g.juice.update(dt); if(!g.world.fpv){ g.juice.applyCam(camera); g.juice.lens(camera); }
  if(g.camO){ camera.position.copy(g.camO.p); camera.lookAt(g.camO.l); }
  g.world.update(g.time,P.pos); g.ui.update(dt); g.story.update(dt); g.qm.update(dt); mmT-=dt; if(mmT<=0){ mmT=.2; const mm=document.getElementById('mm'); mm.style.display=g.mode==='open'&&drawMap(mm,g,{local:90})?'block':'none'; } I.endFrame();
}
// resolución dinámica: si el fotograma tarda >24 ms baja el ratio de píxel (hasta 55 %); si va holgado (<15 ms) lo sube de nuevo
const dyn={t:0,n:0,cd:0,up:0};
function dynRes(raw){ if(TEST||!g.started||g.paused||raw>.25)return; dyn.t+=raw; dyn.n++; dyn.cd-=raw; if(dyn.n<45)return; const avg=dyn.t/dyn.n; dyn.t=dyn.n=0; if(dyn.cd>0)return;
  const s0=g.dynS||1; let s=s0; dyn.up-=avg*45; if(avg>.024){ s=Math.max(.7,s0-.12); dyn.up=12; } else if(avg<.0185&&dyn.up<=0)s=Math.min(1,s0+.1); if(s!==s0){ g.dynS=s; dyn.cd=1.5; renderer.setPixelRatio(g.baseRatio*s); renderer.setSize(innerWidth,innerHeight,false); g.post.resize(); } }
function loop(){ requestAnimationFrame(loop); const rdt=Math.min(clock.getDelta(),.1); dynRes(rdt);
  if(g.started&&!g.menu&&(g.input.locked||TEST||g.player.dead||g.bossDead)&&!g.paused) step(rdt); else clock.getDelta();
  if(g.post.on)g.post.render(scene,camera); else renderer.render(scene,camera); }
camera.position.set(0,6,14); loop(); window.__E=g; window.__step=step;
