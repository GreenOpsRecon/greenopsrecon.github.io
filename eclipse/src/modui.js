import {MODS, MOD_IDS, SLOTS_PER, RAR_NAME, RAR_COL, modCost, upgradeCost, catOf, loadCost} from './mods.js?v=51';
import {WEAPONS} from './classes.js?v=51';
const $=id=>document.getElementById(id);
const TABS=[['frame','🧬 Warframe'],['primary','🔫 Primaria'],['secondary','🔹 Secundaria'],['melee','⚔ Melé'],['arsenal','🧰 Arsenal']];
// Menú de mods: huecos con capacidad por categoría, colección con mejora (esencia) y arsenal (comprar/equipar armas).
export class ModUI {
  constructor(g){ this.g=g; this.tab='frame'; $('mods').onclick=e=>{ const t=e.target.closest('[data-a]'); if(!t)return; const a=t.dataset.a, v=t.dataset.v, P=g.player;
      if(a==='close')g.toggleMods(false); else if(a==='tab')this.tab=v; else if(a==='eq')P.equipMod(this.tab,v); else if(a==='un')P.unequipMod(this.tab,v); else if(a==='up')P.upgradeMod(v); else if(a==='buy')P.buyWeapon(v); else if(a==='use')P.equipWeapon(v);
      this.render(); }; }
  modCard(id,P,slot){ const m=MODS[id], r=P.save.mods[id], used=P.modUsed().includes(id), inThis=slot&&P.save.load[slot].includes(id), c=modCost(id,r), up=r<m.max?upgradeCost(id,r):0;
    return `<div class="mcard" style="border-color:${RAR_COL[m.rar]}"><div><b>${m.i} ${m.n}</b> <small style="color:${RAR_COL[m.rar]}">${RAR_NAME[m.rar]}</small></div><div class="mr">${'◆'.repeat(r)}${'◇'.repeat(m.max-r)} · capacidad ${c}</div><small>${m.d}</small>
     <div class="btns">${slot?(inThis?`<button class="btn sm" data-a="un" data-v="${id}">Quitar</button>`:(used?'<small>(en otro hueco)</small>':`<button class="btn sm" data-a="eq" data-v="${id}">Equipar</button>`)):''}${r<m.max?`<button class="btn sm" data-a="up" data-v="${id}" ${P.save.ess<up?'disabled':''}>Mejorar · ${up} ✦</button>`:'<small>Rango máx.</small>'}</div></div>`; }
  render(){ const g=this.g, P=g.player, S=P.save, el=$('mods'), tab=this.tab;
    let body='';
    if(tab==='arsenal'){ body=['primary','secondary','melee'].map(sl=>`<h4>${{primary:'Primaria',secondary:'Secundaria',melee:'Cuerpo a cuerpo'}[sl]}</h4><div class="mgrid">`+WEAPONS.filter(w=>w.slot===sl).map(w=>{ const own=S.wown.includes(w.id), eq=S.arm[sl]===w.id;
        const st=w.kind==='gun'?`daño ×${w.mult}${w.pellets?' ×'+w.pellets:''} · ${(1/w.rate).toFixed(1)}/s · cargador ${w.mag}`:`${w.combo.length} golpes · daño ×${w.combo.map(c=>c.mult).join('/')}`;
        return `<div class="mcard" style="border-color:${eq?'#ffd060':'#555'}"><div><b>${w.icon} ${w.name}</b></div><small>${st}</small><div class="btns">${own?(eq?'<small>✔ Equipada</small>':`<button class="btn sm" data-a="use" data-v="${w.id}">Equipar</button>`):`<button class="btn sm" data-a="buy" data-v="${w.id}" ${S.ess<w.price?'disabled':''}>Comprar · ${w.price} ✦</button>`}</div></div>`; }).join('')+'</div>').join(''); }
    else { const cat=catOf(tab), L=S.load[tab], cap=P.modCap(tab), used=loadCost(L,S.mods);
      const slots=Array.from({length:SLOTS_PER},(_,i)=>L[i]?`<div class="mslot full" data-a="un" data-v="${L[i]}">${MODS[L[i]].i}<small>${MODS[L[i]].n}<br>${'◆'.repeat(S.mods[L[i]])}</small></div>`:'<div class="mslot"></div>').join('');
      const own=MOD_IDS.filter(id=>id in S.mods&&MODS[id].cat===cat).sort((a,b)=>MODS[b].rar-MODS[a].rar);
      body=`<div class="mcap">Capacidad: <b style="color:${used>cap?'#ff6070':'#9fe8ff'}">${used}</b> / ${cap}</div><div class="mslots">${slots}</div><h4>Colección (${own.length})</h4><div class="mgrid">${own.map(id=>this.modCard(id,P,tab)).join('')||'<small>Aún no tienes mods de esta categoría. Se obtienen al derrotar enemigos y jefes.</small>'}</div>`; }
    el.innerHTML=`<div class="trbox frame"><div class="trh"><h3>🧩 Mods y arsenal</h3><span>✦ Esencia: ${S.ess}</span><div><button class="btn sm" data-a="close">Cerrar (N)</button></div></div><div class="mtabs">${TABS.map(([t,n])=>`<button class="btn sm ${t===tab?'on':''}" data-a="tab" data-v="${t}">${n}</button>`).join('')}</div>${body}</div>`; }
}
