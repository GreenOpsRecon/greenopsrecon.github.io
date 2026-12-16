import {RARITY, SLOTS, SLOT_IDS, SETS, SET_COLOR, LEGEND, STATNAME, fmtStat, statsOf, upgCost, dismantleValue, MAX_UPG} from './items.js?v=24';
import {CLASSES} from './classes.js?v=24';
import {mat} from './crafting.js?v=24';
const $=id=>document.getElementById(id);
// Menú de inventario/equipo: cuadrícula de equipo, mochila, ficha con comparación, mejora y desmontaje.
export class InvUI {
  constructor(g){ this.g=g; this.sel=null; const P=()=>g.player;
    $('inv').onclick=e=>{ const t=e.target.closest('[data-act],[data-id]'); if(!t)return; const act=t.dataset.act;
      if(act==='close'){ g.toggleInv(false); return; }
      if(t.dataset.id&&!act){ this.sel=+t.dataset.id; this.render(); return; }
      const it=P().items.find(i=>i.id===this.sel);
      if(act==='equip'&&it)P().equip(it); else if(act==='unequip'&&it)P().unequip(it); else if(act==='upg'&&it)P().upgrade(it); else if(act==='stone'&&it)P().upgradeStone(it);
      else if(act==='dis'&&it){ const v=P().dismantle(it); if(v){ g.ui.float(P().pos,'+'+v+' esencia','xp',2.4); this.sel=null; } }
      else if(act==='bulk'){ const v=P().dismantleBelow(1); if(v)g.ui.float(P().pos,'+'+v+' esencia','xp',2.4); this.sel=null; }
      this.render(); g.ui.update(0); }; }
  statLine(k,v,cmp){ const col=cmp===undefined?'':cmp>0?'#7dffa0':cmp<0?'#ff7080':'#aaa'; return `<div class="st" style="color:${col||'#e8e0f8'}">${STATNAME[k]||k}: <b>${fmtStat(k,v)}</b>${cmp?` <i>${cmp>0?'▲':'▼'}</i>`:''}</div>`; }
  card(it,cur){ const R=RARITY[it.rarity], S=statsOf(it), C=cur&&cur!==it?statsOf(cur):null; const keys=Object.keys(S);
    let h=`<div class="icard" style="border-color:${R.color}"><div class="in" style="color:${R.color}">${SLOTS[it.slot].icon} ${it.name}${it.upg?' +'+it.upg:''}</div><div class="ir" style="color:${R.color}">${R.name} · ${SLOTS[it.slot].name} · Nv.obj ${it.ilvl}${it.cls?' · '+CLASSES[it.cls].name:''}</div>`;
    for(const k of keys)h+=this.statLine(k,S[k],C?(S[k]-(C[k]||0)>1e-9?1:S[k]-(C[k]||0)<-1e-9?-1:0):undefined);
    if(C)for(const k in C)if(!(k in S))h+=this.statLine(k,0,-1).replace('+0','−'+fmtStat(k,C[k]).slice(1));
    if(it.set){ const n=this.g.player.equipped().filter(o=>o.set===it.set).length, SD=SETS[it.set]; h+=`<div class="set" style="color:${SET_COLOR[it.set]}">${SD.name} (${n}/${SD.pieces.length})<br><small>2 piezas: ${Object.entries(SD.b2).map(([k,v])=>STATNAME[k]+' '+fmtStat(k,v)).join(', ')}<br>4 piezas: ${Object.entries(SD.b4).map(([k,v])=>STATNAME[k]+' '+fmtStat(k,v)).join(', ')}</small></div>`; }
    for(const l of it.legend)h+=`<div class="leg">★ ${LEGEND[l].name}<br><small>${LEGEND[l].desc}</small></div>`;
    return h+'</div>'; }
  render(){ const g=this.g,P=g.player; if($('inv').style.display==='none'||!$('inv').style.display)return;
    $('invEss').textContent='✦ Esencia: '+P.ess; $('invCount').textContent=`Mochila ${P.items.filter(i=>i.eq!==P.cid).length}/60`;
    const eq=P.equipped(), by={}; eq.forEach(i=>by[i.slot]=i);
    $('eqGrid').innerHTML=SLOT_IDS.map(s=>{ const it=by[s], c=it?RARITY[it.rarity].color:'#3a2f5a'; return `<div class="eqc ${it&&it.id===this.sel?'sel':''}" ${it?`data-id="${it.id}"`:''} style="border-color:${c}"><span>${SLOTS[s].icon}</span><small style="color:${c}">${it?it.name:SLOTS[s].name}</small></div>`; }).join('');
    const bag=P.items.filter(i=>i.eq!==P.cid).sort((a,b)=>b.rarity-a.rarity||b.ilvl-a.ilvl);
    $('bag').innerHTML=bag.map(it=>{ const R=RARITY[it.rarity], bad=!P.canWield(it); return `<div class="bi ${it.id===this.sel?'sel':''} ${bad?'bad':''}" data-id="${it.id}" style="border-color:${R.color}" title="${it.name}"><span>${SLOTS[it.slot].icon}</span><small>${it.ilvl}${it.upg?'+'+it.upg:''}</small></div>`; }).join('')||'<small style="color:#888">Vacía. Derrota enemigos y jefes para conseguir botín.</small>';
    const it=P.items.find(i=>i.id===this.sel); let d='';
    if(it){ d=this.card(it,it.eq===P.cid?null:by[it.slot]); const equipped=it.eq===P.cid, bad=!P.canWield(it), c=upgCost(it), st=mat(P,'piedra_refuerzo');
      d+=`<div class="btns">${equipped?'<button class="btn sm" data-act="unequip">Desequipar</button>':`<button class="btn sm" data-act="equip" ${bad?'disabled title="Solo para '+CLASSES[it.cls].name+'"':''}>Equipar</button>`}`
        +`<button class="btn sm" data-act="upg" ${it.upg>=MAX_UPG||P.ess<c?'disabled':''}>${it.upg>=MAX_UPG?'Mejora máxima':`Mejorar +${it.upg+1} (${c} ✦)`}</button>`
        +(st&&it.upg<MAX_UPG?`<button class="btn sm" data-act="stone">Mejorar con Piedra (${st})</button>`:'')+`<button class="btn sm" data-act="dis" ${it.eq?'disabled title="Desequípalo primero"':''}>Desmontar (+${dismantleValue(it)} ✦)</button></div>`; }
    else d='<small style="color:#aaa">Selecciona un objeto para ver sus estadísticas y compararlo con el equipado.</small>';
    const S=P.stats; d+=`<div class="sum"><b>${P.cls.icon} ${P.cls.name}</b> · Vida ${S.maxHp} · Ataque ${Math.round(S.atk)} · Armadura ${Math.round(S.armor)} · Crítico ${Math.round(S.crit*100)}%`+(Object.keys(P.sets).length?'<br>'+Object.entries(P.sets).map(([k,n])=>`<span style="color:${SET_COLOR[k]}">${SETS[k].name}: ${n}</span>`).join(' · '):'')+'</div>';
    $('invDetail').innerHTML=d; }
}
