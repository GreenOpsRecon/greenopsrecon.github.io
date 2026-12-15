import {REGIONS_DEF, DIFF, regMat, bossType} from './regions.js?v=11';
import {ENEMIES, ELEMENTS} from './data.js?v=11';
import {BP, MATS} from './crafting.js?v=11';
import {ACTS, ROT} from './activities.js?v=11';
import {QUESTS} from './quests.js?v=11';
const $=id=>document.getElementById(id), hex=c=>'#'+c.toString(16).padStart(6,'0');
// Mapa del mundo: regiones (viaje), actividades y misiones.
export class WorldUI {
  constructor(g){ this.g=g; this.tab='regions'; this.sel=0; const el=$('world'); el.onclick=e=>{ const b=e.target.closest('[data-a]'); if(!b)return; const a=b.dataset.a, v=b.dataset.v; const P=g.player;
      if(a==='close')g.toggleMap(false); else if(a==='tab'){ this.tab=v; this.render(); } else if(a==='sel'){ this.sel=+v; this.render(); }
      else if(a==='diff'){ P.save.diff=+v; g.dm=DIFF[+v]; P.persist(); this.render(); }
      else if(a==='travel'&&g.unlocked(+v)){ g.toggleMap(false); g.travel(+v); }
      else if(a==='act'&&g.unlocked(this.sel)){ g.toggleMap(false); g.startActivity(v,this.sel); } }; }
  rewards(r){ const R=REGIONS_DEF[r], core=regMat(r,'core'), bps=BP.filter(b=>b.src.boss&&(b.src.region||0)===r||b.src.onlyBoss&&b.src.region===r).map(b=>b.n);
    return `${MATS[core].i} ${MATS[core].n}${r?'':', Esencia Sombría'} · 📜 ${bps.join(', ')||'—'} · ${MATS[regMat(r,'d')].i} ${MATS[regMat(r,'d')].n}`; }
  regions(){ const g=this.g; return REGIONS_DEF.map(R=>{ const ok=g.unlocked(R.id), prev=R.id?REGIONS_DEF[R.id-1]:null, el=ELEMENTS[R.el];
      const names=R.id?['grunt','archer','brute'].map(k=>ENEMIES[`r${R.id}_${k}`].name):['Esbirro del Eclipse','Acechador Sombrío','Coloso de Ceniza'], boss=ENEMIES[bossType(R.id)].name, kills=(g.player.save.bossKills||{})[R.id]||0;
      return `<div class="rg ${ok?'':'lock'} ${g.region===R.id?'cur':''}" style="--c:${hex(R.pal.accent)}"><b>${R.id+1}. ${R.name}</b> <i style="color:${hex(el.color)}">${el.name}</i> <em>Nv ${R.lvl[0]}-${R.lvl[1]}</em><br><small>${R.desc}</small><br>
      <small>Enemigos: ${names.join(', ')} · Jefe: <b>${boss}</b>${kills?` (derrotado ×${kills})`:''}</small><br><small>Recursos: ${[regMat(R.id,'a'),regMat(R.id,'b'),regMat(R.id,'c')].map(m=>MATS[m].i+' '+MATS[m].n).join(', ')}</small><br><small>Recompensas del jefe: ${this.rewards(R.id)}</small><br>
      ${ok?`<button class="btn sm" data-a="travel" data-v="${R.id}">${g.region===R.id?'Reiniciar región':'Viajar'}</button>`:`<small style="color:#ff8a8a">🔒 Derrota a ${ENEMIES[bossType(R.id-1)].name} (${prev.name})</small>`}</div>`; }).join(''); }
  acts(){ const g=this.g, R=REGIONS_DEF[this.sel], ok=g.unlocked(this.sel);
    return `<div class="chips">${REGIONS_DEF.map(r=>`<button class="btn sm ${r.id===this.sel?'on':''}" data-a="sel" data-v="${r.id}">${g.unlocked(r.id)?'':'🔒'}${r.id+1}</button>`).join('')}</div><p><b>${R.name}</b> · Nv ${R.lvl[0]}-${R.lvl[1]}</p>
    <p style="font-size:12px;color:#9a90b8">Rotación de recompensas por ronda: ${ROT.join(' → ')} (se repite con más cantidad)</p>`+Object.entries(ACTS).map(([id,a])=>`<div class="rg"><b>${a.i} ${a.n}</b> <small>${a.d}</small><br>${ok?`<button class="btn sm" data-a="act" data-v="${id}">Iniciar</button>`:'<small style="color:#ff8a8a">🔒 Región bloqueada</small>'}</div>`).join(''); }
  quests(){ const g=this.g, Qs=g.quest; const row=q=>{ const d=Qs.st.done[q.id], on=g.unlocked(q.r); return `<div class="rg ${d?'done':on?'':'lock'}"><b>${q.main?'★':'•'} ${q.t}</b> <small>${d?'✔ completada':on?Qs.prog(q)+'/'+q.n:'🔒'}</small><br><small>Recompensa: ${q.xp} XP · ${Object.entries(q.mats).map(([id,n])=>MATS[id].i+n).join(' ')}</small></div>`; };
    return `<h4>Principales</h4>${QUESTS.filter(q=>q.main).map(row).join('')}<h4>Secundarias</h4>${QUESTS.filter(q=>!q.main).map(row).join('')}`; }
  render(){ const g=this.g, d=g.player.save.diff||0, tabs=[['regions','🗺 Regiones'],['acts','⚔ Actividades'],['quests','📜 Misiones']];
    $('world').innerHTML=`<div class="trbox frame"><div class="trh"><h3>Mapa del mundo</h3><span>Dificultad: ${DIFF.map((x,i)=>`<button class="btn sm ${i===d?'on':''}" data-a="diff" data-v="${i}">${x.n}</button>`).join('')}</span>
      <div>${tabs.map(([t,n])=>`<button class="btn sm ${this.tab===t?'on':''}" data-a="tab" data-v="${t}">${n}</button>`).join('')}<button class="btn sm" data-a="close">Cerrar (M)</button></div></div>
      <small style="color:#9a90b8">Dificultad ${DIFF[d].n}: enemigos ×${DIFF[d].hp} vida · ×${DIFF[d].dmg} daño · +${Math.round(DIFF[d].loot*100)}% botín. Se aplica a los enemigos nuevos.</small><div id="wBody">${this[this.tab]()}</div></div>`; }
}
