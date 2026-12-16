import {REGIONS_DEF, regMat} from './regions.js?v=19';
import {ENEMIES} from './data.js?v=19';
import {ZONES} from './zones.js?v=19';
import {MATS, addMat} from './crafting.js?v=19';
// Misiones principales (una cadena por región, termina en su jefe) y secundarias. Progreso persistente en P.save.q.
const Q=[];
// una cadena por zona de la escalera: 4 mapas del Reino inicial (r=0, z=0..3) + regiones 1-6. Termina en la Ascensión (portal violeta).
const ZL=[...ZONES.map((Z,z)=>({r:0,z,L:z,name:Z.name,B:ENEMIES[Z.boss].name,big:ENEMIES[z?`z${z}_brute`:'brute'].name,k:z?'z'+z:0,mk:z?'mz'+z:'m0'})),...REGIONS_DEF.filter(R=>R.id).map(R=>({r:R.id,z:undefined,L:3+R.id,name:R.name,B:ENEMIES[R.boss].name,big:ENEMIES[`r${R.id}_brute`].name,k:R.id,mk:'m'+R.id}))];
for(const Z of ZL){ const r=Z.r, sc=Z.L+1, M=x=>regMat(r,x), nx=Z.L<3?ZONES[Z.L+1].name:REGIONS_DEF[Z.L-2]?.name;
  Q.push({id:Z.mk+'a',main:1,r,z:Z.z,t:`Purga de ${Z.name}: elimina enemigos`,ev:'kill',n:12,xp:60*sc,mats:{[M('a')]:6}},
    {id:Z.mk+'b',main:1,r,z:Z.z,t:`Derrota a ${Z.B}`,ev:'boss',n:1,xp:200*sc,mats:{[M('c')]:3,aleacion:1}},
    {id:Z.mk+'c',main:1,r,z:Z.z,t:`Ascensión: vence a tu reflejo maligno${nx?` y abre ${nx}`:''}`,ev:'asc',n:1,L:Z.L,xp:300*sc,mats:{[M('d')]:2,aleacion:2}},
    {id:'s'+Z.k+'a',r,z:Z.z,t:`Recolector: obtén recursos en ${Z.name}`,ev:'gather',n:6,xp:40*sc,mats:{[M('b')]:5}},
    {id:'s'+Z.k+'b',r,z:Z.z,t:`Caza mayor: abate ${Z.big}`,ev:'kill',k:'brute',n:4,xp:70*sc,mats:{[M('c')]:2}},
    {id:'s'+Z.k+'c',r,z:Z.z,t:`Veterano: completa una actividad en ${Z.name}`,ev:'act',n:1,xp:90*sc,mats:{aleacion:2}},
    {id:'s'+Z.k+'d',r,z:Z.z,t:`Tesorero: abre un cofre en ${Z.name}`,ev:'chest',n:1,xp:30*sc,mats:{[M('a')]:4}}); }
Q.push({id:'sx',r:0,t:'Artesano: fabrica 3 objetos en la Forja',ev:'craft',n:3,xp:120,mats:{aleacion:2}});
export const QUESTS=Q;
export class Quests {
  constructor(g){ this.g=g; }
  get st(){ const s=this.g.player.save; return s.q=s.q||{p:{},done:{}}; }
  open(q){ return !this.st.done[q.id]&&this.g.unlocked(q.r)&&(q.z===undefined||this.g.zoneOK(q.z))&&(!q.main||q.id.endsWith('a')||this.st.done[q.id.slice(0,-1)+'a']); }
  emit(ev,a,b){ const g=this.g, st=this.st; for(const q of Q){ if(q.ev!==ev||!this.open(q))continue; let ok;
      if(ev==='kill'||ev==='boss')ok=a.def_.region===q.r&&!a.def_.doppel&&!a.minion&&(!q.k||a.def_.kind===q.k)&&(q.r||(a.def_.zone||0)===q.z); else if(ev==='craft')ok=true; else if(ev==='asc')ok=a===q.L; else ok=a===q.r&&(q.r||g.sz===q.z);
      if(!ok)continue; st.p[q.id]=(st.p[q.id]||0)+1; if(st.p[q.id]>=q.n){ st.done[q.id]=1; const P=g.player; for(const [id,n] of Object.entries(q.mats||{}))addMat(P,id,n); P.gainXp(q.xp); g.ui.msg('MISIÓN COMPLETADA: '+q.t.split(':')[0].toUpperCase()); g.ui.float(P.pos,'+'+q.xp+' XP · '+Object.entries(q.mats||{}).map(([id,n])=>MATS[id].i+n).join(' '),'xp',3); } g.player.persist(); }
    // 'kill' también cuenta para 'boss'
    if(ev==='kill'&&a.boss)this.emit('boss',a); }
  prog(q){ return Math.min(q.n,this.st.p[q.id]||0); }
  tracker(){ const gr=this.g.region, here0=q=>q.r===gr&&(gr||q.z===this.g.sz), mq=Q.filter(q=>q.main&&this.open(q)), cur=(mq.filter(here0)[0]?mq.filter(here0):mq).slice(0,1), here=Q.filter(q=>!q.main&&here0(q)&&this.open(q)).slice(0,2);
    return [...cur,...here].map(q=>(q.main?'★ ':'• ')+q.t+` (${this.prog(q)}/${q.n})`).join('\n')||'Todas las misiones de la región completadas'; }
}
