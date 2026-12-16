import {BP, BPM, MATS, CATS, REGIONS, srcText, bpLocked, why, startCraft, claim, jobDone, craftLevel, MAX_JOBS, mat} from './crafting.js?v=26';
import {RARITY} from './items.js?v=26';
import {CLASSES} from './classes.js?v=26';
const $=id=>document.getElementById(id), CI={weapon:'⚔',armor:'🛡',accessory:'💍',char:'👤',component:'⚙',upgrade:'🧿',cosmetic:'🎨'};
const fmt=s=>{ s=Math.max(0,Math.ceil(s)); return Math.floor(s/60)+':'+String(s%60).padStart(2,'0'); };
// Menú de la Forja: planos (descubiertos/desconocidos), materiales, cola de fabricación e historial.
export class CraftUI {
  constructor(g){ this.g=g; this.tab='bp'; this.cat='all'; this.sel='vanguardia';
    $('craft').onclick=e=>{ const t=e.target.closest('[data-a]'); if(!t)return; const a=t.dataset.a,v=t.dataset.v,P=g.player;
      if(a==='close'){ g.toggleCraft(false); return; } if(a==='tab')this.tab=v; else if(a==='cat')this.cat=v; else if(a==='sel')this.sel=v;
      else if(a==='make'){ if(startCraft(P,this.sel))g.ui.float(P.pos,'⚒ '+BPM[this.sel].n,'xp',2.4); }
      else if(a==='claim'){ const r=claim(P,+v); if(r){ g.quest.emit('craft'); g.ui.float(P.pos,'✓ '+r.join(', '),'loot',2.6,false,'#ffe9a0'); } }
      else if(a==='cosm'){ const c=P.save.cosm; if(v==='aura')c.aura=!c.aura; else c.cape=c.cape===v?null:v; P.recalc(); P.persist(); }
      this.render(); g.ui.invRefresh?.(); };
    setInterval(()=>{ if(g.menu==='craft')this.render(); },1000); }
  render(){ const g=this.g,P=g.player,S=P.save; if(g.menu!=='craft')return; const cl=craftLevel(S.craftXp), nxt=Math.pow(cl,2)*30, prev=Math.pow(cl-1,2)*30;
    $('crHead').innerHTML=`<h3>⚒ Forja</h3><span>Nivel de fabricación <b style="color:#ffe45a">${cl}</b> <small>(${S.craftXp-prev}/${nxt-prev} XP)</small></span><button class="btn sm" data-a="close">Cerrar (E)</button>`;
    const now=Date.now(); let jobs=''; for(let i=0;i<MAX_JOBS;i++){ const j=S.jobs[i]; if(!j){ jobs+=`<div class="job empty">Ranura libre</div>`; continue; } const b=BPM[j.bp], done=jobDone(j,now), p=Math.min(1,(now-j.start)/(j.end-j.start));
      jobs+=`<div class="job" style="border-color:${RARITY[b.r].color}"><b style="color:${RARITY[b.r].color}">${CI[b.cat]} ${b.n}</b><div class="pb"><i style="width:${p*100}%"></i></div>${done?`<button class="btn sm" data-a="claim" data-v="${i}">Reclamar</button>`:`<small>${fmt((j.end-now)/1000)}</small>`}</div>`; }
    $('crJobs').innerHTML=jobs;
    $('crTabs').innerHTML=[['bp','Planos'],['mat','Materiales'],['log','Historial']].map(([k,n])=>`<button class="chip ${this.tab===k?'on':''}" data-a="tab" data-v="${k}">${n}</button>`).join('');
    let h=''; if(this.tab==='bp')h=this.bpView(); else if(this.tab==='mat')h=this.matView(); else h=this.logView(); $('crBody').innerHTML=h; }
  bpView(){ const P=this.g.player,S=P.save; const chips=`<div class="chips">${[['all','Todos'],...Object.entries(CATS)].map(([k,n])=>`<button class="chip ${this.cat===k?'on':''}" data-a="cat" data-v="${k}">${n}</button>`).join('')}</div>`;
    const list=BP.filter(b=>this.cat==='all'||b.cat===this.cat).sort((a,b)=>(!!S.bp[b.id])-(!!S.bp[a.id])||a.r-b.r);
    const rows=list.map(b=>{ const known=S.bp[b.id], w=known?why(P,b):'', c=RARITY[b.r].color; return `<div class="bpr ${this.sel===b.id?'sel':''} ${known?'':'unk'}" data-a="sel" data-v="${b.id}" style="border-left-color:${c}"><span>${CI[b.cat]}</span><div><b style="color:${known?c:'#888'}">${known?b.n:'???  '+b.n.replace(/./g,(x,i)=>i<3?x:'•')}</b><small>${known?(w?w:'✓ Listo para fabricar'):'Plano sin descubrir'}</small></div></div>`; }).join('');
    const b=BPM[this.sel]; let d='<small>Selecciona un plano.</small>';
    if(b){ const known=S.bp[b.id], c=RARITY[b.r].color;
      if(!known)d=`<div class="icard" style="border-color:#555"><div class="in" style="color:#999">${CI[b.cat]} Plano desconocido</div><div class="ir">${CATS[b.cat]} · ${RARITY[b.r].name}</div><p style="font-size:13px">Aún no has descubierto este plano.</p><div class="leg" style="color:#ffd36a">📍 Cómo conseguirlo:<br><small>${srcText(b)}</small></div></div>`;
      else{ const w=why(P,b);
        d=`<div class="icard" style="border-color:${c}"><div class="in" style="color:${c}">${CI[b.cat]} ${b.n}</div><div class="ir" style="color:${c}">${CATS[b.cat]} · ${RARITY[b.r].name} · ⏱ ${fmt(b.t)} · Nivel fab. ${b.lvl}</div><p style="font-size:12px;color:#ccc;margin:4px 0">${b.desc}</p>`
          +Object.entries(b.mats).map(([k,n])=>{ const M=MATS[k], have=mat(P,k), ok=have>=n; return `<div class="mt" style="color:${ok?'#9dffb0':'#ff8090'}">${M.i} ${M.n}: <b>${have}/${n}</b>${ok?'':`<small>📍 ${M.src}${M.reg>0?' — región '+REGIONS[M.reg]:''}</small>`}</div>`; }).join('')
          +`<div class="leg" style="color:#ffd36a;margin-top:6px">📍 Plano: <small>${srcText(b)}</small></div></div><div class="btns"><button class="btn sm" data-a="make" ${w?'disabled':''}>Fabricar</button>${w?`<small style="color:#ff9090">${w}</small>`:''}`
          +(b.out.kind==='cosm'&&P.save.cosm.owned[b.out.id]?`<button class="btn sm" data-a="cosm" data-v="${b.out.id}">${(b.out.id==='aura'?P.save.cosm.aura:P.save.cosm.cape===b.out.id)?'Quitar':'Aplicar'}</button>`:'')+`</div>`; } }
    return `<div class="crg"><div>${chips}<div class="bpl">${rows}</div></div><div>${d}</div></div>`; }
  matView(){ const P=this.g.player; return '<div class="ng">'+Object.entries(MATS).map(([k,M])=>{ const c=RARITY[M.r].color, n=mat(P,k); return `<div class="node ${n?'own':''}" style="border-color:${n?c:'#3a2f5a'}"><b style="color:${c}">${M.i} ${M.n}</b> <em>${n}</em><small>${RARITY[M.r].name} · ${REGIONS[M.reg]}</small><small>📍 ${M.src}</small></div>`; }).join('')+'</div>'; }
  logView(){ const L=this.g.player.save.log; return L.length?L.map(l=>`<div class="mt"><b style="color:${RARITY[l.r].color}">${l.n}</b> → ${l.res} <small>${new Date(l.t).toLocaleString()}</small></div>`).join(''):'<small style="color:#888">Aún no has fabricado nada.</small>'; }
}
