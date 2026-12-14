import * as THREE from '../vendor/three.module.min.js';
import {ENEMIES, CAMPS, ARENA, ELEMENTS, clamp} from './data.js?v=4';
import {Input, setupTouch} from './input.js?v=4';
import {buildWorld, H} from './world.js?v=4';
import {FX} from './fx.js?v=4';
import {Zones, Projectiles, applyHit, releaseToken} from './combat.js?v=4';
import {Player} from './player.js?v=4';
import {spawnEnemy, updateEnemy} from './enemies.js?v=4';
import {UI} from './ui.js?v=4';
import {Allies} from './allies.js?v=4';
import {Loot} from './loot.js?v=4';
import {Station} from './station.js?v=4';
import {rollDrops} from './crafting.js?v=4';

const canvas=document.getElementById('c'), TEST=location.search.includes('test');
const renderer=new THREE.WebGLRenderer({canvas,antialias:true,powerPreference:'high-performance'}); renderer.setPixelRatio(Math.min(devicePixelRatio,1.75)); renderer.shadowMap.enabled=true; renderer.shadowMap.type=THREE.PCFSoftShadowMap; renderer.outputColorSpace=THREE.SRGBColorSpace;
const scene=new THREE.Scene(), camera=new THREE.PerspectiveCamera(58,1,.1,600);
const g={THREE,scene,camera,renderer,ARENA,enemies:[],orbs:[],tokens:0,maxTokens:2,time:0,bossDead:false,input:new Input(canvas),started:false};
g.TEST=TEST; g.world=buildWorld(scene); g.fx=new FX(scene); g.zones=new Zones(g); g.projectiles=new Projectiles(g); g.allies=new Allies(g); g.loot=new Loot(g); g.player=new Player(g); g.station=new Station(g); g.ui=new UI(g); if(g.input.touch)setupTouch(g); g.ui.rebuild();
g.timers=[]; g.later=(t,fn)=>g.timers.push({t,fn});
g.minions=()=>g.enemies.filter(e=>e.minion&&!e.dead).length;
g.alertGroup=e=>{ if(e.boss)return; for(const o of g.enemies) if(!o.dead&&!o.boss&&o.group===e.group&&o.state==='idle'&&Math.hypot(o.pos.x-e.pos.x,o.pos.z-e.pos.z)<26){ o.aggro=true; } };
g.applyDot=(e,amt,el)=>{ applyHit(g,e,amt*(e.def_.resist[el]??1),el,false,''); };
// ---- campamentos ----
const camps=CAMPS.map((c,i)=>({...c,id:i,list:[],respawnAt:0}));
function fillCamp(c){ c.list=c.mob.map((t,k)=>{ const a=k/c.mob.length*6.28+Math.random(), r=2.5+Math.random()*3; return spawnEnemy(g,t,c.x+Math.cos(a)*r,c.z+Math.sin(a)*r,c.lvl,'c'+c.id); }); c.respawnAt=0; }
camps.forEach(fillCamp);
const boss=spawnEnemy(g,'boss',ARENA.x,ARENA.z-4,4,'boss'); boss.facing=0; g.boss=boss;
// ---- orbes de recuperación ----
const orbG=new THREE.OctahedronGeometry(.28);
function dropOrb(p,type){ const m=new THREE.Mesh(orbG,new THREE.MeshBasicMaterial({color:type==='hp'?0x5dff8a:0x5cb8ff})); m.position.set(p.x+(Math.random()-.5)*1.5,p.y+.8,p.z+(Math.random()-.5)*1.5); scene.add(m); g.orbs.push({m,type,t:0,life:25}); }
g.killEnemy=e=>{ if(e.dead)return; e.dead=true; e.deadT=0; e.state='dead'; e.anim.atk=null; releaseToken(g,e); g.zones.cancelOf(e); const P=g.player;
  const xp=Math.round(e.def_.xp*(1+.3*(e.level-1))); P.gainXp(xp); g.ui.float(e.pos,'+'+xp+' XP','xp',e.h+.4);
  g.fx.burst({x:e.pos.x,y:e.pos.y+e.h*.5,z:e.pos.z},e.def_.accent,e.boss?120:24,e.boss?14:6,5,.9); if(e.boss)g.fx.ring(e.pos,0xff4fa0,16,1.2);
  if(!e.minion){ g.loot.dropFrom(e); rollDrops(g,e); }
  const n=e.boss?6:1; for(let i=0;i<n;i++){ if(Math.random()<(e.boss?1:.32))dropOrb(e.pos,'hp'); if(Math.random()<(e.boss?1:.28))dropOrb(e.pos,'en'); }
  if(e.boss){ g.bossDead=true; g.fx.shake=1; g.enemies.forEach(o=>{ if(o.minion&&!o.dead)g.killEnemy(o); }); g.projectiles.clear(); g.zones.clear(); g.later(1.8,()=>g.ui.victory()); }
  const c=camps.find(c=>c.list.includes(e)); if(c&&c.list.every(o=>o.dead)) c.respawnAt=g.time+35; };
g.onPlayerDeath=()=>{ g.ui.death(true); if(document.exitPointerLock&&!TEST)document.exitPointerLock(); };
g.respawn=()=>{ const P=g.player; g.timers.length=0; g.allies.clear(); P.pos.set(0,0,3); P.reset(); g.projectiles.clear(); g.zones.clear(); g.tokens=0; g.ui.death(false);
  for(const e of g.enemies){ if(e.dead)continue; e.hasToken=false; if(e.boss){ e.state='idle'; e.hp=e.maxHp; e.phase=0; e.atk=null; e.anim.atk=null; e.pos.set(ARENA.x,H(ARENA.x,ARENA.z-4),ARENA.z-4); e.facing=0; g.ui.bossE=null; document.getElementById('boss').style.display='none'; }
    else if(e.minion){ e.dead=true; e.deadT=9; } else if(e.state!=='idle'){ e.state='idle'; e.aggro=false; e.atk=null; e.anim.atk=null; } } };
// ---- bucle ----
function resize(){ renderer.setSize(innerWidth,innerHeight,false); camera.aspect=innerWidth/innerHeight; camera.updateProjectionMatrix(); } addEventListener('resize',resize); resize();
const startEl=document.getElementById('start'), treeEl=document.getElementById('tree'), invEl=document.getElementById('inv'), craftEl=document.getElementById('craft');
g.showClassSelect=()=>{ g.menu='class'; startEl.style.display='flex'; startEl.querySelector('h2').textContent=g.started?'PAUSA · CAMBIAR DE CLASE':'ELIGE TU CLASE'; document.querySelectorAll('.card').forEach(c=>c.classList.toggle('sel',c.dataset.id===g.player.cid)); if(g.input.locked&&!g.input.touch)document.exitPointerLock(); };
g.selectClass=id=>{ if(id!==g.player.cid)g.player.setClass(id); g.menu=null; begin(); };
const menuOpen=(name,on)=>{ g.menu=on?name:null; treeEl.style.display=on&&name==='tree'?'flex':'none'; invEl.style.display=on&&name==='inv'?'flex':'none'; craftEl.style.display=on&&name==='craft'?'flex':'none'; if(on){ if(g.input.locked&&!g.input.touch)document.exitPointerLock(); } else { g.ui.treeHint(); if(!g.input.touch&&!TEST)canvas.requestPointerLock?.(); } };
g.toggleTree=on=>{ on=on??g.menu!=='tree'; if(on&&(!g.started||g.player.dead))return; menuOpen('tree',on); if(on)g.ui.tree(); };
g.toggleCraft=on=>{ on=on??g.menu!=='craft'; if(on&&(!g.started||g.player.dead))return; menuOpen('craft',on); if(on)g.ui.craft.render(); };
g.toggleInv=on=>{ on=on??g.menu!=='inv'; if(on&&(!g.started||g.player.dead))return; menuOpen('inv',on); if(on)g.ui.inv.render(); };
const begin=()=>{ g.started=true; startEl.style.display='none'; if(g.input.touch){ document.documentElement.requestFullscreen?.().catch(()=>{}); screen.orientation?.lock?.('landscape').catch(()=>{}); } else canvas.requestPointerLock?.(); };
g.showClassSelect(); if(TEST){ g.started=true; g.menu=null; startEl.style.display='none'; }
addEventListener('keydown',e=>{ if(e.code==='KeyR'&&g.player.dead)g.respawn(); if(e.code==='KeyT')g.toggleTree(); if(e.code==='KeyI')g.toggleInv(); if(e.code==='KeyE'){ if(g.menu==='craft')g.toggleCraft(false); else g.station.interact(); } });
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
  // orbes
  const P=g.player; for(let i=g.orbs.length-1;i>=0;i--){ const o=g.orbs[i]; o.t+=dt; o.life-=dt; o.m.rotation.y+=dt*3; o.m.position.y+=Math.sin(o.t*4)*.004;
    const dx=P.pos.x-o.m.position.x,dz=P.pos.z-o.m.position.z,d=Math.hypot(dx,dz);
    if(d<5&&!P.dead){ o.m.position.x+=dx/d*14*dt; o.m.position.z+=dz/d*14*dt; o.m.position.y+=(P.pos.y+1-o.m.position.y)*dt*6; }
    if(d<1.1&&!P.dead){ if(o.type==='hp')P.heal(P.stats.maxHp*.12); else P.en=Math.min(P.stats.maxEn,P.en+30); g.fx.burst(o.m.position,o.type==='hp'?0x5dff8a:0x5cb8ff,8,3,2,.4); o.life=0; }
    if(o.life<=0){ scene.remove(o.m); o.m.material.dispose(); g.orbs.splice(i,1); } }
  // cámara
  const cd=g.input; const tx=P.pos.x,ty=P.pos.y+1.9,tz=P.pos.z, cp=Math.cos(cd.pitch), dist=9.5;
  const f=cd.fwd; let cx=tx-f.x*cp*dist, cy=ty+Math.sin(cd.pitch)*dist, cz=tz-f.z*cp*dist; cy=Math.max(cy,H(cx,cz)+1.2);
  const k=1-Math.pow(.0005,dt); camera.position.x+=(cx-camera.position.x)*k; camera.position.y+=(cy-camera.position.y)*k; camera.position.z+=(cz-camera.position.z)*k;
  const sh=g.fx.shake*.35; camera.position.x+=(Math.random()-.5)*sh; camera.position.y+=(Math.random()-.5)*sh;
  camera.lookAt(tx+f.x*2.5,ty-.3,tz+f.z*2.5);
  g.world.update(g.time,P.pos); g.ui.update(dt); I.endFrame();
}
function loop(){ requestAnimationFrame(loop); const rdt=Math.min(clock.getDelta(),.1);
  if(g.started&&!g.menu&&(g.input.locked||TEST||g.player.dead||g.bossDead)&&!g.paused) step(rdt); else clock.getDelta();
  renderer.render(scene,camera); }
camera.position.set(0,6,14); loop(); window.__E=g; window.__step=step;
