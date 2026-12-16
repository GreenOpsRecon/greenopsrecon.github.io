import {REGIONS_DEF, DIFF, regMat, bossType} from './regions.js?v=24';
import {ENEMIES, ELEMENTS} from './data.js?v=24';
import {BP, MATS} from './crafting.js?v=24';
import {ACTS, ROT} from './activities.js?v=24';
import {QUESTS} from './quests.js?v=24';
import {ZONES} from './zones.js?v=24';
const $=id=>document.getElementById(id), hex=c=>'#'+c.toString(16).padStart(6,'0');
// Mapa del mundo: escalera de 7 zonas (= regiones 0-6; la zona 1 son las 4 islas), actividades y misiones.
export class WorldUI {
  constructor(g){ this.g=g; this.tab='regions'; this.sel=0; const el=$('world'); el.onclick=e=>{ const b=e.target.closest('[data-a]'); if(!b)return; const a=b.dataset.a, v=b.dataset.v; const P=g.player;
      if(a==='close')g.toggleMap(false); else if(a==='ship'){ g.toggleMap(false); g.loadHub(); } else if(a==='tab'){ this.tab=v; this.render(); } else if(a==='sel'){ this.sel=+v; this.render(); }
      else if(a==='diff'){ P.save.diff=+v; g.dm=DIFF[+v]; P.persist(); this.render(); }
      else if(a==='travel'&&this.open(+v)){ g.toggleMap(false); g.travel(+v,+(b.dataset.s||0)); }
      else if(a==='act'&&this.open(this.sel)){ g.toggleMap(false); g.startActivity(v,this.sel); } }; }
  open(L){ return this.g.unlocked(L); }
  info(L){ const r=L, R=REGIONS_DEF[r], names=r?['grunt','archer','brute'].map(k=>ENEMIES[`r${r}_${k}`].name):['Esbirro del Eclipse','Acechador Sombrío','Coloso de Ceniza','Náyade Corrupta','Espantapájaros Ardiente','Centinela Nuboso'];
    return {r,R,name:R.name,lvl:R.lvl,el:R.el,desc:R.desc,accent:R.pal.accent,names,boss:ENEMIES[r?bossType(r):'z3_boss'].name,L,cur:this.g.region===r&&this.g.mode!=='hub'}; }
  rewards(r){ const R=REGIONS_DEF[r], core=regMat(r,'core'), bps=BP.filter(b=>b.src.boss&&(b.src.region||0)===r||b.src.onlyBoss&&b.src.region===r).map(b=>b.n);
    return `${MATS[core].i} ${MATS[core].n}${r?'':', Esencia Sombría'} · 📜 ${bps.join(', ')||'—'} · ${MATS[regMat(r,'d')].i} ${MATS[regMat(r,'d')].n}`; }
  regions(){ const g=this.g, hub=g.mode==='hub', a=g.player.save.asc||0; let out=`<p><b>⚡ Rango de Ascensión ${a}/6</b> <small style="color:#9a90b8">Para pasar a la siguiente zona debes derrotar a su jefe y superar la Ascensión: un duelo contra tu reflejo maligno.</small></p>`;
    for(let L=0;L<7;L++){ const I=this.info(L), ok=this.open(L), el=ELEMENTS[I.el], kills=(g.player.save.bossKills||{})[g.bossKey(L)]||0, asc=a>L;
      out+=`<div class="rg ${ok?'':'lock'} ${I.cur?'cur':''}" style="--c:${hex(I.accent)}"><b>${L+1}. ${I.name}</b> <i style="color:${hex(el.color)}">${el.name}</i> <em>Nv ${I.lvl[0]}-${I.lvl[1]}</em><br><small>${I.desc}</small><br>
      <small>Enemigos: ${I.names.join(', ')} · Jefe: <b>${I.boss}</b>${kills?` (derrotado ×${kills})`:''}</small>${L?'':`<br><small>Islas: ${ZONES.map(z=>z.name).join(' → ')} · Mazmorras: ${ZONES.map(z=>z.dungeon).join(', ')}</small>`}<br><small>Ascensión: ${asc?'✔ superada':ok?(kills?'⚡ disponible: busca el portal violeta en la última isla':'🔒 derrota primero al jefe'):'—'}</small><br>
      ${ok?(L?`<button class="btn sm" data-a="travel" data-v="${L}">${I.cur?'Reiniciar zona':hub?'🚀 Desplegar':'Viajar'}</button>`:ZONES.map((z,k)=>`<button class="btn sm ${I.cur&&g.sz===k?'on':''}" data-a="travel" data-v="0" data-s="${k}">${hub?'🚀 ':''}Isla ${k+1}${hub?' · '+z.name:''}</button>`).join(' ')):`<small style="color:#ff8a8a">🔒 Supera la Ascensión ${L} (zona ${L+1})</small>`}</div>`; } return out; }
  acts(){ const g=this.g, I=this.info(this.sel), ok=this.open(this.sel);
    return `<div class="chips">${[0,1,2,3,4,5,6].map(L=>`<button class="btn sm ${L===this.sel?'on':''}" data-a="sel" data-v="${L}">${this.open(L)?'':'🔒'}${L+1}</button>`).join('')}</div><p><b>${I.name}</b> · Nv ${I.lvl[0]}-${I.lvl[1]}</p>
    <p style="font-size:12px;color:#9a90b8">Rotación de recompensas por ronda: ${ROT.join(' → ')} (se repite con más cantidad)</p>`+Object.entries(ACTS).filter(([,a])=>!a.hidden).map(([id,a])=>`<div class="rg"><b>${a.i} ${a.n}</b> <small>${a.d}</small><br>${ok?`<button class="btn sm" data-a="act" data-v="${id}">Iniciar</button>`:'<small style="color:#ff8a8a">🔒 Zona bloqueada</small>'}</div>`).join(''); }
  quests(){ const g=this.g, Qs=g.quest; const row=q=>{ const d=Qs.st.done[q.id], on=g.unlocked(q.r); return `<div class="rg ${d?'done':on?'':'lock'}"><b>${q.main?'★':'•'} ${q.t}</b> <small>${d?'✔ completada':on?Qs.prog(q)+'/'+q.n:'🔒'}</small><br><small>Recompensa: ${q.xp} XP · ${Object.entries(q.mats).map(([id,n])=>MATS[id].i+n).join(' ')}</small></div>`; };
    return `<h4>Principales</h4>${QUESTS.filter(q=>q.main).map(row).join('')}<h4>Secundarias</h4>${QUESTS.filter(q=>!q.main).map(row).join('')}`; }
  render(){ const g=this.g, d=g.player.save.diff||0, hub=g.mode==='hub', tabs=[['regions',hub?'🚀 Zonas de despliegue':'🗺 Regiones'],...(hub?[]:[['acts','⚔ Actividades']]),['quests','📜 Misiones']]; if(hub&&this.tab==='acts')this.tab='regions';
    $('world').innerHTML=`<div class="trbox frame"><div class="trh"><h3>${hub?'Consola de despliegue':'Mapa del mundo'}</h3><span>Dificultad: ${DIFF.map((x,i)=>`<button class="btn sm ${i===d?'on':''}" data-a="diff" data-v="${i}">${x.n}</button>`).join('')}</span>
      <div>${tabs.map(([t,n])=>`<button class="btn sm ${this.tab===t?'on':''}" data-a="tab" data-v="${t}">${n}</button>`).join('')}${hub?'':'<button class="btn sm" data-a="ship">🚀 Volver a la nave</button>'}<button class="btn sm" data-a="close">Cerrar (M)</button></div></div>
      <small style="color:#9a90b8">Dificultad ${DIFF[d].n}: enemigos ×${DIFF[d].hp} vida · ×${DIFF[d].dmg} daño · +${Math.round(DIFF[d].loot*100)}% botín. Se aplica a los enemigos nuevos.</small><div id="wBody">${this[this.tab]()}</div></div>`; }
}
