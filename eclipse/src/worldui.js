import {REGIONS_DEF, DIFF, regMat, bossType} from './regions.js?v=18';
import {ENEMIES, ELEMENTS} from './data.js?v=18';
import {BP, MATS} from './crafting.js?v=18';
import {ACTS, ROT} from './activities.js?v=18';
import {QUESTS} from './quests.js?v=18';
import {ZONES} from './zones.js?v=18';
const $=id=>document.getElementById(id), hex=c=>'#'+c.toString(16).padStart(6,'0');
// Mapa del mundo: escalera de 10 zonas (sel = peldaño: 0-3 mapas del Reino inicial, 4-9 regiones 1-6), actividades y misiones.
export class WorldUI {
  constructor(g){ this.g=g; this.tab='regions'; this.sel=0; const el=$('world'); el.onclick=e=>{ const b=e.target.closest('[data-a]'); if(!b)return; const a=b.dataset.a, v=b.dataset.v; const P=g.player;
      if(a==='close')g.toggleMap(false); else if(a==='tab'){ this.tab=v; this.render(); } else if(a==='sel'){ this.sel=+v; this.render(); }
      else if(a==='diff'){ P.save.diff=+v; g.dm=DIFF[+v]; P.persist(); this.render(); }
      else if(a==='travel'&&this.open(+v)){ g.toggleMap(false); const r=+v<4?0:+v-3; g.travel(r,r?0:+v); }
      else if(a==='act'&&this.open(this.sel)){ g.toggleMap(false); const L=this.sel, r=L<4?0:L-3; if(!r)g.sz=L; g.startActivity(v,r); } }; }
  open(L){ return L<4?this.g.zoneOK(L):this.g.unlocked(L-3); }
  info(L){ const r=L<4?0:L-3, z=L<4?L:0, R=REGIONS_DEF[r], Z=r?null:ZONES[z], names=r?['grunt','archer','brute'].map(k=>ENEMIES[`r${r}_${k}`].name):z?['grunt','archer','brute'].map(k=>ENEMIES[`z${z}_${k}`].name):['Esbirro del Eclipse','Acechador Sombrío','Coloso de Ceniza'];
    return {r,z,R,name:Z?Z.name:R.name,lvl:Z?Z.lvl:R.lvl,el:Z?Z.el:R.el,desc:Z?Z.desc:R.desc,accent:Z?Z.pal.accent:R.pal.accent,names,boss:ENEMIES[Z?Z.boss:bossType(r)].name,L,cur:this.g.region===r&&(r||this.g.sz===z)}; }
  rewards(r){ const R=REGIONS_DEF[r], core=regMat(r,'core'), bps=BP.filter(b=>b.src.boss&&(b.src.region||0)===r||b.src.onlyBoss&&b.src.region===r).map(b=>b.n);
    return `${MATS[core].i} ${MATS[core].n}${r?'':', Esencia Sombría'} · 📜 ${bps.join(', ')||'—'} · ${MATS[regMat(r,'d')].i} ${MATS[regMat(r,'d')].n}`; }
  regions(){ const g=this.g, a=g.player.save.asc||0; let out=`<p><b>⚡ Rango de Ascensión ${a}/10</b> <small style="color:#9a90b8">Para pasar a la siguiente zona debes derrotar a su jefe y superar la Ascensión: un duelo contra tu reflejo maligno.</small></p>`;
    for(let L=0;L<10;L++){ const I=this.info(L), ok=this.open(L), el=ELEMENTS[I.el], kills=(g.player.save.bossKills||{})[g.bossKey(L)]||0, asc=a>L;
      out+=`<div class="rg ${ok?'':'lock'} ${I.cur?'cur':''}" style="--c:${hex(I.accent)}"><b>${L+1}. ${I.name}</b> <i style="color:${hex(el.color)}">${el.name}</i> <em>Nv ${I.lvl[0]}-${I.lvl[1]}</em><br><small>${I.desc}</small><br>
      <small>Enemigos: ${I.names.join(', ')} · Jefe: <b>${I.boss}</b>${kills?` (derrotado ×${kills})`:''}</small>${I.z!==null&&I.r===0?`<br><small>Mazmorra: ${ZONES[I.z].dungeon}</small>`:''}<br><small>Ascensión: ${asc?'✔ superada':ok?(kills?'⚡ disponible: busca el portal violeta':'🔒 derrota primero al jefe'):'—'}</small><br>
      ${ok?`<button class="btn sm" data-a="travel" data-v="${L}">${I.cur?'Reiniciar zona':'Viajar'}</button>`:`<small style="color:#ff8a8a">🔒 Supera la Ascensión ${L} (zona ${L})</small>`}</div>`; } return out; }
  acts(){ const g=this.g, I=this.info(this.sel), ok=this.open(this.sel);
    return `<div class="chips">${[0,1,2,3,4,5,6,7,8,9].map(L=>`<button class="btn sm ${L===this.sel?'on':''}" data-a="sel" data-v="${L}">${this.open(L)?'':'🔒'}${L+1}</button>`).join('')}</div><p><b>${I.name}</b> · Nv ${I.lvl[0]}-${I.lvl[1]}</p>
    <p style="font-size:12px;color:#9a90b8">Rotación de recompensas por ronda: ${ROT.join(' → ')} (se repite con más cantidad)</p>`+Object.entries(ACTS).filter(([,a])=>!a.hidden).map(([id,a])=>`<div class="rg"><b>${a.i} ${a.n}</b> <small>${a.d}</small><br>${ok?`<button class="btn sm" data-a="act" data-v="${id}">Iniciar</button>`:'<small style="color:#ff8a8a">🔒 Zona bloqueada</small>'}</div>`).join(''); }
  quests(){ const g=this.g, Qs=g.quest; const row=q=>{ const d=Qs.st.done[q.id], on=g.unlocked(q.r)&&(q.z===undefined||g.zoneOK(q.z)); return `<div class="rg ${d?'done':on?'':'lock'}"><b>${q.main?'★':'•'} ${q.t}</b> <small>${d?'✔ completada':on?Qs.prog(q)+'/'+q.n:'🔒'}</small><br><small>Recompensa: ${q.xp} XP · ${Object.entries(q.mats).map(([id,n])=>MATS[id].i+n).join(' ')}</small></div>`; };
    return `<h4>Principales</h4>${QUESTS.filter(q=>q.main).map(row).join('')}<h4>Secundarias</h4>${QUESTS.filter(q=>!q.main).map(row).join('')}`; }
  render(){ const g=this.g, d=g.player.save.diff||0, tabs=[['regions','🗺 Regiones'],['acts','⚔ Actividades'],['quests','📜 Misiones']];
    $('world').innerHTML=`<div class="trbox frame"><div class="trh"><h3>Mapa del mundo</h3><span>Dificultad: ${DIFF.map((x,i)=>`<button class="btn sm ${i===d?'on':''}" data-a="diff" data-v="${i}">${x.n}</button>`).join('')}</span>
      <div>${tabs.map(([t,n])=>`<button class="btn sm ${this.tab===t?'on':''}" data-a="tab" data-v="${t}">${n}</button>`).join('')}<button class="btn sm" data-a="close">Cerrar (M)</button></div></div>
      <small style="color:#9a90b8">Dificultad ${DIFF[d].n}: enemigos ×${DIFF[d].hp} vida · ×${DIFF[d].dmg} daño · +${Math.round(DIFF[d].loot*100)}% botín. Se aplica a los enemigos nuevos.</small><div id="wBody">${this[this.tab]()}</div></div>`; }
}
