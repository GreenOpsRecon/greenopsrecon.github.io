import {REGIONS_DEF, regMat} from './regions.js?v=51';
import {ENEMIES} from './data.js?v=51';
import {ZONES} from './zones.js?v=51';
import {MATS, addMat} from './crafting.js?v=51';
// Misiones principales (una cadena por región, termina en su jefe) y secundarias. Progreso persistente en P.save.q.
const Q=[];
// una cadena por zona de la escalera (7 regiones; la zona 1 = archipiélago de 4 islas, su jefe final es el de la isla 4). Termina en la Ascensión (portal violeta).
const ZL=REGIONS_DEF.filter(R=>R.id>1).map(R=>({r:R.id,z:R.id?undefined:3,L:R.id,name:R.name,B:ENEMIES[R.id?R.boss:'z3_boss'].name,big:ENEMIES[R.id?`r${R.id}_brute`:'brute'].name,k:R.id,mk:'m'+R.id}));
for(const Z of ZL){ const r=Z.r, sc=Z.L+1, M=x=>regMat(r,x), nx=REGIONS_DEF[Z.L+1]?.name;
  Q.push({id:Z.mk+'a',main:1,r,t:`Purga de ${Z.name}: elimina enemigos`,ev:'kill',n:12,xp:60*sc,mats:{[M('a')]:6}},
    {id:Z.mk+'b',main:1,r,z:Z.z,t:`Derrota a ${Z.B}`,ev:'boss',n:1,xp:200*sc,mats:{[M('c')]:3,aleacion:1}},
    {id:Z.mk+'c',main:1,r,t:`Ascensión: vence a tu reflejo maligno${nx?` y abre ${nx}`:''}`,ev:'asc',n:1,L:Z.L,xp:300*sc,mats:{[M('d')]:2,aleacion:2}},
    {id:'s'+Z.k+'a',r,t:`Recolector: obtén recursos en ${Z.name}`,ev:'gather',n:6,xp:40*sc,mats:{[M('b')]:5}},
    {id:'s'+Z.k+'b',r,t:`Caza mayor: abate ${Z.big}`,ev:'kill',k:'brute',n:4,xp:70*sc,mats:{[M('c')]:2}},
    {id:'s'+Z.k+'c',r,t:`Veterano: completa una actividad en ${Z.name}`,ev:'act',n:1,xp:90*sc,mats:{aleacion:2}},
    {id:'s'+Z.k+'d',r,t:`Tesorero: abre un cofre en ${Z.name}`,ev:'chest',n:1,xp:30*sc,mats:{[M('a')]:4}}); }
Q.push({id:'sx',r:1,t:'Artesano: fabrica 3 objetos en la Forja',ev:'craft',n:3,xp:120,mats:{aleacion:2}});
// Zona 1 (Bosque de los Ancestros): cadena principal guiada (a→h) y secundarias estilo Warframe (oleadas, defensa, hackeo, exploración, cuevas…)
{ const M=x=>regMat(1,x), A=(at,n)=>({ev:'act',at,n});
  Q.push({id:'m1a',main:1,r:1,t:'Aterrizaje: elimina a 8 xenos y asegura la zona',ev:'kill',n:8,xp:60,mats:{[M('a')]:6}},
    {id:'m1b',main:1,r:1,t:'Reconocimiento: llega a las Ruinas del Alba (sigue el camino dorado)',ev:'poi',poi:'ruins0',n:1,xp:80,mats:{[M('b')]:5}},
    {id:'m1c',main:1,r:1,t:'Primer contrato: completa una Misión de extracción',...A('mision',1),xp:140,mats:{[M('a')]:8,aleacion:1}},
    {id:'m1d',main:1,r:1,t:'Nido I: limpia una Cueva Xeno (entrada en la ladera)',ev:'cave',n:1,xp:180,mats:{[M('c')]:3,aleacion:1}},
    {id:'m1e',main:1,r:1,t:'Resiste la oleada: completa una Supervivencia',...A('survival',1),xp:200,mats:{[M('b')]:8,aleacion:1}},
    {id:'m1f',main:1,r:1,t:'Nidos profundos: limpia 2 Cuevas Xeno más',ev:'cave',n:2,xp:260,mats:{[M('c')]:4,[M('d')]:1}},
    {id:'m1g',main:1,r:1,t:'Derrota a la Reina de la Colmena',ev:'boss',n:1,xp:400,mats:{[M('c')]:4,[M('d')]:2,aleacion:2}},
    {id:'m1h',main:1,r:1,t:'Ascensión: vence a tu reflejo maligno y abre el Desierto de las Cenizas',ev:'asc',n:1,L:1,xp:500,mats:{[M('d')]:3,aleacion:3}},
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
    {id:'s1l',r:1,t:'Emboscada: sobrevive a un ataque sorpresa',ev:'event',n:1,xp:70,mats:{[M('c')]:1}}); }
export const QUESTS=Q;
export class Quests {
  constructor(g){ this.g=g; }
  get st(){ const s=this.g.player.save; return s.q=s.q||{p:{},done:{}}; }
  open(q){ return !this.st.done[q.id]&&this.g.unlocked(q.r)&&(q.z===undefined||this.g.zoneOK(q.z))&&(!q.main||q.id.endsWith('a')||this.st.done[q.id.slice(0,-1)+String.fromCharCode(q.id.charCodeAt(q.id.length-1)-1)]); }
  emit(ev,a,b){ const g=this.g, st=this.st; for(const q of Q){ if(q.ev!==ev||!this.open(q))continue; let ok;
      if(ev==='kill'||ev==='boss')ok=a.def_.region===q.r&&!a.def_.doppel&&!a.minion&&(!q.k||a.def_.kind===q.k)&&(q.r||q.z===undefined||(a.def_.zone||0)===q.z); else if(ev==='craft')ok=true; else if(ev==='asc')ok=a===q.L; else if(ev==='poi')ok=q.poi==='*'||a===q.poi; else if(ev==='cave')ok=a===q.r; else ok=a===q.r&&(q.r||q.z===undefined||g.sz===q.z)&&(!q.at||q.at===b);
      if(!ok)continue; st.p[q.id]=(st.p[q.id]||0)+1; if(st.p[q.id]>=q.n){ st.done[q.id]=1; const P=g.player; for(const [id,n] of Object.entries(q.mats||{}))addMat(P,id,n); P.gainXp(q.xp); g.ui.msg('MISIÓN COMPLETADA: '+q.t.split(':')[0].toUpperCase()); if(q.main){ const nx=Q.find(x=>x.main&&this.open(x)); if(nx)g.later(2.6,()=>g.ui.msg('NUEVO OBJETIVO: '+nx.t)); } g.ui.float(P.pos,'+'+q.xp+' XP · '+Object.entries(q.mats||{}).map(([id,n])=>MATS[id].i+n).join(' '),'xp',3); } g.player.persist(); }
    // 'kill' también cuenta para 'boss'
    if(ev==='kill'&&a.boss)this.emit('boss',a); }
  prog(q){ return Math.min(q.n,this.st.p[q.id]||0); }
  tracker(){ const gr=this.g.region, here0=q=>q.r===gr&&(gr||q.z===undefined||q.z===this.g.sz), mq=Q.filter(q=>q.main&&this.open(q)), cur=(mq.filter(here0)[0]?mq.filter(here0):mq).slice(0,1), here=Q.filter(q=>!q.main&&here0(q)&&this.open(q)).slice(0,2);
    return [...cur,...here].map(q=>(q.main?'★ ':'• ')+q.t+` (${this.prog(q)}/${q.n})`).join('\n')||'Todas las misiones de la región completadas'; }
}
