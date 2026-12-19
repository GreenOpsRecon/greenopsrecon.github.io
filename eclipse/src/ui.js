import {xpFor, MAX_LVL} from './data.js?v=52';
import {InvUI} from './invui.js?v=52';
import {CraftUI} from './craftui.js?v=52';
import {ModUI} from './modui.js?v=52';
import {CLASSES, CLASS_IDS, SPECIAL_IDS} from './classes.js?v=52';
import {ELEMENTS} from './data.js?v=52';
const $=id=>document.getElementById(id);
const hex=c=>'#'+c.toString(16).padStart(6,'0');
export class UI {
  constructor(g){ this.g=g; this.floats=[]; this.slots=[]; this.v=new (g.THREE.Vector3)(); this.bossE=null;
    this.refreshCards();
    $('cards').onclick=e=>{ const d=e.target.closest('.card'); if(d)g.selectClass(d.dataset.id); };
    this.inv=new InvUI(g); this.mods=new ModUI(g); $('modsBtn').onclick=()=>g.toggleMods(); this.craft=new CraftUI(g); $('invBtn').onclick=()=>g.toggleInv(); $('mapBtn').onclick=()=>g.toggleMap(); $('cfgBtn').onclick=()=>g.toggleCfg(); $('menuBtn').onclick=()=>document.body.classList.toggle('mopen'); document.querySelectorAll('#hud .btn.sm').forEach(b=>{ if(b.id!=='menuBtn')b.addEventListener('click',()=>document.body.classList.remove('mopen')); }); $('cfg').onclick=e=>{ const b=e.target.closest('[data-c]'); if(!b)return; const k=b.dataset.c,v=b.dataset.v,C=g.cfg; if(k==='close')return g.toggleCfg(false); if(k==='mute')C.mute=!C.mute; else if(k==='shadows')C.shadows=!C.shadows; else if(k==='anime')C.anime=!C.anime; else C[k]=+v; g.applyCfg(); g.sfx.play('ui'); this.cfgRender(); };
    $('treeBtn').onclick=()=>g.toggleTree(); $('classBtn').onclick=()=>g.showClassSelect(); $('trClose').onclick=()=>g.toggleTree(false);
    $('trReset').onclick=()=>{ g.player.respec(); this.tree(); }; $('trClass').onclick=()=>{ g.toggleTree(false); g.showClassSelect(); };
    $('treeBody').onclick=e=>{ const n=e.target.closest('.node'); if(n&&g.player.buy(n.dataset.id)){ this.tree(); this.treeHint(); } };
  }
  refreshCards(){ const g=this.g, ch=g.player?.save.chars||{}, ids=['necromancer'];
    $('cards').innerHTML=ids.map(id=>{ const c=CLASSES[id]; return `<div class="card" data-id="${id}" style="--c:${hex(c.accent)}"><div class="ci">${c.icon}</div><b>▶ CONTINUAR</b><small>${c.name}</small></div>`; }).join(''); }
  craftHint(){}
  cfgRender(){ const C=this.g.cfg, ch=(k,opts)=>opts.map(([v,n])=>`<button class="btn sm ${C[k]===v?'on':''}" data-c="${k}" data-v="${v}">${n}</button>`).join('');
    $('cfg').innerHTML=`<div class="trbox frame"><div class="trh"><h3>⚙ Ajustes</h3><button class="btn sm" data-c="close">Cerrar</button></div><div class="cfgr"><b>Sonido</b><button class="btn sm ${C.mute?'':'on'}" data-c="mute">${C.mute?'🔇 Silenciado':'🔊 Activado'}</button></div><div class="cfgr"><b>Volumen</b>${ch('vol',[[.2,'20%'],[.4,'40%'],[.6,'60%'],[.8,'80%'],[1,'100%']])}</div><div class="cfgr"><b>Música</b>${ch('mus',[[0,'No'],[.5,'Normal'],[1,'Alta']])}</div><div class="cfgr"><b>Sensibilidad de cámara</b>${ch('sens',[[.5,'Baja'],[1,'Media'],[1.6,'Alta'],[2.4,'Muy alta']])}</div><div class="cfgr"><b>Calidad gráfica</b>${ch('q',[[0,'Baja'],[1,'Media'],[2,'Alta']])}</div><div class="cfgr"><b>Filtro anime</b><button class="btn sm ${C.anime?'on':''}" data-c="anime">${C.anime?'Activado':'Desactivado'}</button></div><div class="cfgr"><b>Sombras</b><button class="btn sm ${C.shadows?'on':''}" data-c="shadows">${C.shadows?'Activadas':'Desactivadas'}</button></div><small style="color:#9a90b8">Los ajustes se guardan en este dispositivo. Baja la calidad y las sombras si el juego va lento en móvil.</small></div>`; }
  rebuild(){ const P=this.g.player, C=P.cls, bar=$('skills'); bar.innerHTML=''; this.slots=[];
    const add=(cls,ic,key,nm)=>{ const d=document.createElement('div'); d.className='slot '+cls; d.innerHTML=`<span class=ic>${ic}</span><i class=cd></i><b>${key}</b><em class=nm>${nm}</em>`; bar.appendChild(d); this.slots.push(d); };
    C.skills.forEach((_,i)=>{ const s=this.g.player.skDef(i); add(i<2?'wsk':'',s.icon,i+1,s.name); }); add('ult',C.ult.icon,'Q',C.ult.name); add('dodge','💨','␣','Esquiva'); this.g.bindSlots?.(); $('cname').textContent=C.icon+' '+C.name; this.treeHint(); }
  invRefresh(){ this.inv.render(); }
  treeHint(){ $('treeBtn').classList.toggle('hint',this.g.player.points()>0); $('treeBtn').textContent='⚙ Habilidades'+(this.g.player.points()>0?' ('+this.g.player.points()+')':''); }
  tree(){ const P=this.g.player, C=P.cls; $('trTitle').textContent=`${C.icon} ${C.name} — Nivel ${P.level}`; $('trPts').textContent='Puntos disponibles: '+P.points();
    const sk=C.skills.concat([C.ult]).map((s,i)=>`<div class="sk"><span>${s.icon}</span><b>${s.name}</b><i style="color:${hex(ELEMENTS[s.el].color)}">${ELEMENTS[s.el].name}</i><small>${s.cost?s.cost+' EN · '+s.cd+'s':'Definitiva'}</small></div>`).join('');
    const node=n=>{ const r=P.prog.nodes[n.id]||0, why=P.can(n); return `<div class="node ${r?'own':''} ${why&&why!=='Máximo'?'lock':''} ${r>=n.max?'max':''}" data-id="${n.id}"><b>${n.name}</b> <em>${r}/${n.max}</em><small>${n.desc}</small><u>${n.cost||1} pt${why?' · '+why:''}</u></div>`; };
    const T=C.tree, grp=(t,f)=>`<h4>${t}</h4><div class="ng">${T.filter(f).map(node).join('')}</div>`;
    $('treeBody').innerHTML=`<div class="sks">${sk}</div>`+grp('Pasivas',n=>['vig','pot','foc'].includes(n.id))+grp('Maestrías de habilidad',n=>/^s\d$/.test(n.id))+grp('Especialización (elige una)',n=>n.id==='A'||n.id==='B')+grp('Cumbre',n=>n.id==='cap'); }
  float(p,text,cls,h=2,crit,color){ const el=document.createElement('div'); el.className='fl '+(cls||''); el.textContent=text; if(color)el.style.color=color; $('floats').appendChild(el);
    this.floats.push({el,x:p.x+(Math.random()-.5)*.8,y:p.y+(h||2)*.9,z:p.z+(Math.random()-.5)*.8,t:0,vy:2.5+(crit?1:0)}); if(this.floats.length>60){const o=this.floats.shift();o.el.remove();} }
  msg(t){ this.g.sfx?.play('msg'); const m=$('msg'); m.textContent=t; m.classList.remove('show'); void m.offsetWidth; m.classList.add('show'); }
  pulse(i){ const s=this.slots[i]; if(!s)return; s.classList.remove('pulse'); void s.offsetWidth; s.classList.add('pulse'); }
  hurt(){ const h=$('hurt'); h.style.opacity=.9; setTimeout(()=>h.style.opacity=0,120); }
  flash(){ const h=$('flash'); h.style.opacity=.85; setTimeout(()=>h.style.opacity=0,220); }
  boss(e){ this.bossE=e; $('boss').style.display='block'; $('bossname').textContent=e.def_.name; }
  death(on){ $('death').style.display=on?'flex':'none'; }
  victory(t){ $('vtext').innerHTML=t; $('victory').style.display='flex'; }
  update(dt){ const g=this.g,P=g.player,cam=g.camera,C=P.cls;
    $('sh').style.width=Math.max(0,(P.shield||0)/P.stats.maxSh*100)+'%'; { const L=P.wlist(), wi=P.wi||0, el=$('wpn'); if(!el._b){ el.innerHTML='<div class="wr">'+L.map((w,i)=>`<div class="ws" data-i="${i}" title="${w.name}"><img src="assets/weapons/ico_${w.id}.png" draggable="false"><b>${i+5}</b><small></small></div>`).join('')+'</div><div class="wn"></div>'; el.onpointerdown=e=>{ const s=e.target.closest('.ws'); if(!s)return; e.stopPropagation(); e.preventDefault(); const i=+s.dataset.i; P.selWeapon(i===(P.wi||0)?(i+1)%4:i); }; el._b=[...el.firstChild.children]; el._n=el.lastChild; }
      el._b.forEach((s,i)=>{ s.classList.toggle('on',i===wi); const w=L[i], t=w.kind==='gun'?(P.reload>0&&i===wi?'↻':((P.ammo||[])[i]??'')+'/'+P.magOf(i)):''; if(s._t!==t){ s._t=t; s.lastChild.textContent=t; } }); const nm=L[wi].icon+' '+L[wi].name; if(el._nm!==nm){ el._nm=nm; el._n.textContent=nm; } }

    $('hp').style.width=Math.max(0,P.hp/P.stats.maxHp*100)+'%'; $('hpt').textContent=Math.ceil(P.hp)+' / '+P.stats.maxHp;
    $('en').style.width=P.en/P.stats.maxEn*100+'%'; $('ent').textContent=Math.floor(P.en);
    $('lvl').textContent=P.level; $('xp').style.width=(P.level>=MAX_LVL?100:P.xp/xpFor(P.level)*100)+'%'; $('ult').style.width=P.ult+'%';
    const cdm=1-Math.min(.5,P.mods.cdr); P.cds.forEach((c,i)=>{ const s=this.slots[i]; if(!s)return; const sd=P.skDef(i); s.querySelector('.cd').style.height=(c/(sd.cd*cdm)*100)+'%'; s.classList.toggle('lack',P.en<sd.cost); });
    const u=this.slots[4]; if(u){ u.classList.toggle('ready',P.ult>=100); u.querySelector('.cd').style.height=(100-P.ult)+'%'; if(this.slots[5])this.slots[5].querySelector('.cd').style.height=Math.max(0,P.dodgeCd/.65*100)+'%'; }
    const e=this.bossE; if(e){ $('bossbar').style.width=Math.max(0,e.hp/e.maxHp*100)+'%'; if(e.dead){ $('boss').style.display='none'; this.bossE=null; } }
    $('obj').textContent=g.quest.tracker();
    for(let i=this.floats.length-1;i>=0;i--){ const f=this.floats[i]; f.t+=dt; f.y+=f.vy*dt; f.vy*=.96; this.v.set(f.x,f.y,f.z).project(cam);
      if(f.t>1.1||this.v.z>1){ f.el.remove(); this.floats.splice(i,1); continue; }
      f.el.style.transform=`translate(${(this.v.x*.5+.5)*innerWidth}px,${(-this.v.y*.5+.5)*innerHeight}px) translate(-50%,-50%)`; f.el.style.opacity=Math.min(1,(1.1-f.t)*2.5); }
  }
}
