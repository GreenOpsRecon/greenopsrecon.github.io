import {REGIONS_DEF, regMat} from './regions.js?v=15';
import {ENEMIES} from './data.js?v=15';
import {MATS, addMat} from './crafting.js?v=15';
// Misiones principales (una cadena por región, termina en su jefe) y secundarias. Progreso persistente en P.save.q.
const Q=[];
for(const R of REGIONS_DEF){ const r=R.id, B=ENEMIES[R.boss].name, big=ENEMIES[r?`r${r}_brute`:'brute'].name, sc=r+1;
  Q.push({id:'m'+r+'a',main:1,r,t:`Purga de ${R.name}: elimina enemigos`,ev:'kill',n:12,xp:60*sc,mats:{[regMat(r,'a')]:6}},
    {id:'m'+r+'b',main:1,r,t:`Derrota a ${B}`,ev:'boss',n:1,xp:200*sc,mats:{[regMat(r,'c')]:3,aleacion:1}},
    {id:'s'+r+'a',r,t:`Recolector: obtén recursos en ${R.name}`,ev:'gather',n:6,xp:40*sc,mats:{[regMat(r,'b')]:5}},
    {id:'s'+r+'b',r,t:`Caza mayor: abate ${big}`,ev:'kill',k:'brute',n:4,xp:70*sc,mats:{[regMat(r,'c')]:2}},
    {id:'s'+r+'c',r,t:`Veterano: completa una actividad en ${R.name}`,ev:'act',n:1,xp:90*sc,mats:{aleacion:2}},
    {id:'s'+r+'d',r,t:`Tesorero: abre un cofre en ${R.name}`,ev:'chest',n:1,xp:30*sc,mats:{[regMat(r,'a')]:4}}); }
Q.push({id:'sx',r:0,t:'Artesano: fabrica 3 objetos en la Forja',ev:'craft',n:3,xp:120,mats:{aleacion:2}});
export const QUESTS=Q;
export class Quests {
  constructor(g){ this.g=g; }
  get st(){ const s=this.g.player.save; return s.q=s.q||{p:{},done:{}}; }
  open(q){ return !this.st.done[q.id]&&this.g.unlocked(q.r)&&(!q.main||q.id.endsWith('a')||this.st.done[q.id.slice(0,-1)+'a']); }
  emit(ev,a,b){ const g=this.g, st=this.st; for(const q of Q){ if(q.ev!==ev||!this.open(q))continue; let ok;
      if(ev==='kill'||ev==='boss')ok=a.def_.region===q.r&&!a.minion&&(!q.k||a.def_.kind===q.k); else if(ev==='craft')ok=true; else ok=a===q.r;
      if(!ok)continue; st.p[q.id]=(st.p[q.id]||0)+1; if(st.p[q.id]>=q.n){ st.done[q.id]=1; const P=g.player; for(const [id,n] of Object.entries(q.mats||{}))addMat(P,id,n); P.gainXp(q.xp); g.ui.msg('MISIÓN COMPLETADA: '+q.t.split(':')[0].toUpperCase()); g.ui.float(P.pos,'+'+q.xp+' XP · '+Object.entries(q.mats||{}).map(([id,n])=>MATS[id].i+n).join(' '),'xp',3); } g.player.persist(); }
    // 'kill' también cuenta para 'boss'
    if(ev==='kill'&&a.boss)this.emit('boss',a); }
  prog(q){ return Math.min(q.n,this.st.p[q.id]||0); }
  tracker(){ const mq=Q.filter(q=>q.main&&this.open(q)), cur=(mq.filter(q=>q.r===this.g.region)[0]?mq.filter(q=>q.r===this.g.region):mq).slice(0,1), here=Q.filter(q=>!q.main&&q.r===this.g.region&&this.open(q)).slice(0,2);
    return [...cur,...here].map(q=>(q.main?'★ ':'• ')+q.t+` (${this.prog(q)}/${q.n})`).join('\n')||'Todas las misiones de la región completadas'; }
}
