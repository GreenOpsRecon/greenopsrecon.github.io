import {REGIONS_DEF, regMat} from './regions.js?v=52';
import {ENEMIES} from './data.js?v=52';
import {ZONES} from './zones.js?v=52';
import {MATS, addMat} from './crafting.js?v=52';
// Misiones principales (una cadena por región, termina en su jefe) y secundarias. Progreso persistente en P.save.q.
const Q=[];
// una cadena por zona de la escalera (7 regiones; la zona 1 = archipiélago de 4 islas, su jefe final es el de la isla 4). Termina en la Ascensión (portal violeta).
const ZL=REGIONS_DEF.filter(R=>R.id>1).map(R=>({r:R.id,z:R.id?undefined:3,L:R.id,name:R.name,B:ENEMIES[R.id?R.boss:'z3_boss'].name,big:ENEMIES[R.id?`r${R.id}_brute`:'brute'].name,k:R.id,mk:'m'+R.id}));
for(const Z of ZL){ const r=Z.r, sc=Z.L+1, M=x=>regMat(r,x), nx=REGIONS_DEF[Z.L+1]?.name;
  Q.push({id:Z.mk+'a',main:1,r,t:`Purga de ${Z.name}: elimina enemigos`,ev:'kill',n:12,xp:60*sc,mats:{[M('a')]:6}},
    {id:Z.mk+'b',main:1,r,boss:1,z:Z.z,t:`JEFE FINAL: derrota a ${Z.B}`,ev:'boss',n:1,xp:200*sc,mats:{[M('c')]:3,aleacion:1}},
    {id:'s'+Z.k+'a',r,t:`Recolector: obtén recursos en ${Z.name}`,ev:'gather',n:6,xp:40*sc,mats:{[M('b')]:5}},
    {id:'s'+Z.k+'b',r,t:`Caza mayor: abate ${Z.big}`,ev:'kill',k:'brute',n:4,xp:70*sc,mats:{[M('c')]:2}},
    {id:'s'+Z.k+'c',r,t:`Veterano: completa una actividad en ${Z.name}`,ev:'act',n:1,xp:90*sc,mats:{aleacion:2}},
    {id:'s'+Z.k+'d',r,t:`Tesorero: abre un cofre en ${Z.name}`,ev:'chest',n:1,xp:30*sc,mats:{[M('a')]:4}}); }
Q.push({id:'sx',r:1,t:'Artesano: fabrica 3 objetos en la Forja',ev:'craft',n:3,xp:120,mats:{aleacion:2}});
// Zona 1 (Bosque de los Ancestros): cadena principal guiada (a→h) y secundarias estilo Warframe (oleadas, defensa, hackeo, exploración, cuevas…)
{ const M=x=>regMat(1,x), A=(at,n)=>({ev:'act',at,n});
  Q.push({id:'f1a',main:1,r:1,t:'Despierta: escucha a ORÁCULO, la I.A. de la nave',ev:'story',at:'talk',n:1,xp:30,mats:{}},
    {id:'f1b',main:1,r:1,t:'Acude a la mesa de despliegue de la sala central',ev:'story',at:'console',n:1,xp:30,mats:{}},
    {id:'f1c',main:1,r:1,t:'Despliega en la Zona 1: Bosque de los Ancestros',ev:'story',at:'deploy',n:1,xp:50,mats:{[M('a')]:4}},
    {id:'f1d',main:1,r:1,t:'Reconocimiento: llega a las Ruinas del Alba (sigue el marcador)',ev:'poi',poi:'ruins0',n:1,xp:80,mats:{[M('b')]:5}},
    {id:'f1e',main:1,r:1,t:'Oleadas: sobrevive a una Supervivencia (consola de misiones)',...A('survival',1),xp:160,mats:{[M('b')]:8,aleacion:1}},
    {id:'f1f',main:1,r:1,t:'Exterminio: completa un Exterminio',...A('exterminio',1),xp:170,mats:{[M('a')]:8,aleacion:1}},
    {id:'f1g',main:1,r:1,t:'Defensa: protege el Cristal Ancestral',...A('defensa',1),xp:190,mats:{[M('c')]:3,aleacion:1}},
    {id:'f1h',main:1,r:1,t:'Infiltración: completa una Infiltración',...A('infiltracion',1),xp:190,mats:{[M('b')]:6,aleacion:1}},
    {id:'f1i',main:1,r:1,t:'Cronometrado: completa un Desafío cronometrado',...A('cronometrado',1),xp:200,mats:{[M('a')]:8,aleacion:1}},
    {id:'f1j',main:1,r:1,t:'Cuevas: limpia una Cueva Xeno (entrada en la ladera)',ev:'cave',n:1,xp:230,mats:{[M('c')]:3,aleacion:1}},
    {id:'f1k',main:1,r:1,t:'Recolección: completa una misión de Recolección',...A('recoleccion',1),xp:210,mats:{[M('b')]:8,aleacion:1}},
    {id:'f1l',main:1,r:1,t:'Extracción: completa una Misión de extracción',...A('mision',1),xp:260,mats:{[M('c')]:4,aleacion:2}},
    {id:'f1m',main:1,r:1,boss:1,t:'JEFE FINAL: derrota a la Entidad de la Colmena y abre la Zona 2',ev:'boss',n:1,xp:500,mats:{[M('c')]:4,[M('d')]:2,aleacion:3}},
    {id:'s1a',r:1,t:'Oleadas: completa una Supervivencia',...A('survival',1),xp:80,mats:{[M('a')]:6}},
    {id:'s1b',r:1,t:'Exterminio: completa un Exterminio',...A('exterminio',1),xp:80,mats:{[M('b')]:5}},
    {id:'s1c',r:1,t:'Guardián: defiende el Cristal Ancestral',...A('defensa',1),xp:100,mats:{[M('c')]:2}},
    {id:'s1d',r:1,t:'Hacker: completa una Infiltración',...A('infiltracion',1),xp:100,mats:{[M('b')]:5,aleacion:1}},
    {id:'s1e',r:1,t:'Contrarreloj: completa un Desafío cronometrado',...A('cronometrado',1),xp:90,mats:{[M('a')]:6}},
    {id:'s1f',r:1,t:'Cartógrafo: descubre 3 puntos de interés',ev:'poi',poi:'*',n:3,xp:90,mats:{[M('b')]:5}},
    {id:'s1g',r:1,t:'Espeleólogo: limpia 3 Cuevas Xeno',ev:'cave',n:3,xp:200,mats:{[M('d')]:1,aleacion:2}},
    {id:'s1h',r:1,t:'Caza mayor: abate 4 Colosos Quitinosos',ev:'kill',k:'brute',n:4,xp:100,mats:{[M('c')]:2}},
    {id:'s1i',r:1,t:'Francotirador: abate 10 Espinadores Vorax',ev:'kill',k:'archer',n:10,xp:90,mats:{[M('b')]:5}},
    {id:'s1j',r:1,t:'Recolector: obtén recursos en el Bosque',ev:'gather',n:6,xp:50,mats:{[M('b')]:5}},
    {id:'s1k',r:1,t:'Tesorero: abre un cofre',ev:'chest',n:1,xp:30,mats:{[M('a')]:4}},
    {id:'s1m',r:1,t:'Plaga de patas: abate 8 Arañas de la Colmena',ev:'kill',v:'spider',n:8,xp:110,mats:{m1_quitina:6,m1_veneno:2}},
    {id:'s1n',r:1,t:'Cielos limpios: abate 6 Avispas Aguijón',ev:'kill',v:'wasp',n:6,xp:110,mats:{m1_veneno:4,m1_ala:3}},
    {id:'s1o',r:1,t:'Descanso eterno: abate 6 Caídos de las Ruinas',ev:'kill',v:'fallen',n:6,xp:110,mats:{m1_hueso:5,m1_ambar:2}},
    {id:'s1p',r:1,t:'Cazadragones: abate 2 Dragones de la Colmena',ev:'kill',v:'drake',n:2,xp:220,mats:{m1_escama:3,m1_umbral:1}},
    {id:'s1q',r:1,t:'Minero: extrae 5 minerales (Cuarzo o Hierro Meteórico)',ev:'gather',n:5,xp:90,mats:{m1_cuarzo:3,m1_hierro:2}},
    {id:'s1l',r:1,t:'Emboscada: sobrevive a un ataque sorpresa',ev:'event',n:1,xp:70,mats:{[M('c')]:1}}); }
export const QUESTS=Q;
export class Quests {
  constructor(g){ this.g=g; }
  get st(){ const s=this.g.player.save; return s.q=s.q||{p:{},done:{}}; }
  open(q){ return !this.st.done[q.id]&&this.g.unlocked(q.r)&&(q.z===undefined||this.g.zoneOK(q.z))&&(!q.main||q.id.endsWith('a')||this.st.done[q.id.slice(0,-1)+String.fromCharCode(q.id.charCodeAt(q.id.length-1)-1)]); }
  emit(ev,a,b){ const g=this.g, st=this.st; for(const q of Q){ if(q.ev!==ev||!this.open(q))continue; let ok;
      if(ev==='kill'||ev==='boss')ok=a.def_.region===q.r&&!a.def_.doppel&&!a.minion&&(!q.k||a.def_.kind===q.k)&&(!q.v||a.def_.variant===q.v)&&(q.r||q.z===undefined||(a.def_.zone||0)===q.z); else if(ev==='craft')ok=true; else if(ev==='asc')ok=a===q.L; else if(ev==='poi')ok=q.poi==='*'||a===q.poi; else if(ev==='cave')ok=a===q.r; else ok=a===q.r&&(q.r||q.z===undefined||g.sz===q.z)&&(!q.at||q.at===b);
      if(!ok)continue; st.p[q.id]=(st.p[q.id]||0)+1; if(st.p[q.id]>=q.n){ st.done[q.id]=1; const P=g.player; for(const [id,n] of Object.entries(q.mats||{}))addMat(P,id,n); P.gainXp(q.xp); g.ui.msg('MISIÓN COMPLETADA: '+q.t.split(':')[0].toUpperCase()); if(q.main){ const nx=Q.find(x=>x.main&&this.open(x)); if(nx)g.later(2.6,()=>g.ui.msg('NUEVO OBJETIVO: '+nx.t)); } g.ui.float(P.pos,'+'+q.xp+' XP · '+Object.entries(q.mats||{}).map(([id,n])=>MATS[id].i+n).join(' '),'xp',3); } g.player.persist(); }
    // 'kill' también cuenta para 'boss'
    if(ev==='kill'&&a.boss)this.emit('boss',a); }
  bossReady(r){ return !Q.some(q=>q.main&&q.r===r&&!q.boss&&!this.st.done[q.id]); }
  cur(){ return Q.find(q=>q.main&&this.open(q)); }
  /* objetivo del marcador (estilo Genshin) de la misión principal activa */
  target(){ const g=this.g, q=this.cur(); if(!q||g.activity||g.player.dead)return null; const L=g.world?.layout, P=g.player.pos, near=(a)=>a.filter(Boolean).sort((p,r)=>Math.hypot(p.x-P.x,p.z-P.z)-Math.hypot(r.x-P.x,r.z-P.z))[0];
    if(g.mode==='hub'){ if(q.at==='talk'&&g.holo)return {x:g.holo.x,z:g.holo.z,label:'ORÁCULO'}; { const b=g.world.layout?.beacon||{x:7,z:0}; return {x:b.x,z:b.z,label:'Mesa de despliegue'}; }; }
    if(g.mode!=='open'||g.region!==q.r||!L||q.at==='deploy')return null; let t=null, lb='Objetivo';
    if(q.ev==='poi'){ const ps=[...(L.ruins||[]),...(L.caves||[])], f=g.station?.poiL||[]; t=q.poi==='*'?near(f.filter(p=>!p.f)):ps.find(p=>p.id===q.poi); lb=t?.name||'Punto de interés'; }
    else if(q.ev==='boss'){ t=L.arena; lb='Jefe final'; } else if(q.ev==='cave'){ t=near(L.caves||[]); lb='Cueva Xeno'; }
    else if(q.ev==='act'){ t=L.beacon; lb='Consola de misiones'; } else if(q.ev==='gather'){ t=near((g.station?.nodes||[]).filter(n=>n.mesh?.visible!==false)); lb='Recurso'; }
    else if(q.ev==='chest'){ t=near(g.station?.chests||[]); lb='Cofre'; } else if(q.ev==='kill'){ t=near(L.camps||[]); lb='Zona hostil'; }
    else if(q.ev==='craft'){ t=L.forge; lb='Forja'; }
    if(!t&&q.ev==='kill'){ t=near(g.enemies.filter(e=>!e.dead&&!e.ally)); lb='Enemigo'; }
    if(!t){ t=L.beacon; lb='Consola de misiones'; }   /* respaldo: siempre hay un marcador */
    return t?{x:t.x,z:t.z,label:lb}:null; }
  prog(q){ return Math.min(q.n,this.st.p[q.id]||0); }
  tracker(){ const gr=this.g.region, here0=q=>q.r===gr&&(gr||q.z===undefined||q.z===this.g.sz), mq=Q.filter(q=>q.main&&this.open(q)), cur=(mq.filter(here0)[0]?mq.filter(here0):mq).slice(0,1), here=Q.filter(q=>!q.main&&here0(q)&&this.open(q)).slice(0,2);
    return [...cur,...here].map(q=>(q.main?'★ ':'• ')+q.t+` (${this.prog(q)}/${q.n})`).join('\n')||'Todas las misiones de la región completadas'; }
}
